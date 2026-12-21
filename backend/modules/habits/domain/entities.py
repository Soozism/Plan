"""Habits domain entities."""
from __future__ import annotations
from dataclasses import dataclass, field
from datetime import date, datetime
from decimal import Decimal
from typing import Self, Optional
from uuid import UUID, uuid4
from shared.domain.entities import Entity, AggregateRoot
from modules.habits.domain.enums import (
    HabitFrequency,
    HabitScheduleType,
    HabitGoalType,
    CompletionStatus,
)
from shared.domain.enums import HabitStatus
from modules.habits.domain.value_objects import (
    HabitSchedule,
    HabitGoal,
    HabitStatistics,
    HabitCompletion,
)


@dataclass
class Habit(AggregateRoot):
    """Habit aggregate root."""

    owner_id: UUID
    title: str
    description: str = ""
    status: HabitStatus = HabitStatus.ACTIVE
    schedule: HabitSchedule = field(default_factory=lambda: HabitSchedule(
        schedule_type=HabitScheduleType.DAILY,
    ))
    goal: Optional[HabitGoal] = None
    statistics: HabitStatistics = field(default_factory=HabitStatistics)
    start_date: date = field(default_factory=date.today)
    end_date: date = None
    archived_at: datetime = None

    @classmethod
    def create(
        cls,
        owner_id: UUID,
        title: str,
        schedule: HabitSchedule,
        description: str = "",
        goal: Optional[HabitGoal] = None,
        start_date: date = None,
        end_date: date = None,
    ) -> Self:
        return cls(
            id=uuid4(),
            owner_id=owner_id,
            title=title,
            description=description,
            schedule=schedule,
            goal=goal,
            start_date=start_date or date.today(),
        )

    def complete(self, completion_date: date = None, notes: str = "") -> HabitCompletion:
        """Mark habit as completed for a date."""
        if completion_date is None:
            completion_date = date.today()

        if completion_date < self.start_date:
            raise ValueError("Cannot complete habit before start date")
        if self.end_date and completion_date > self.end_date:
            raise ValueError("Cannot complete habit after end date")

        completion = HabitCompletion.create_completed(
            habit_id=str(self.id),
            completion_date=completion_date,
            notes=notes,
        )

        # Update statistics
        self._update_statistics_on_completion(completion_date)

        self._record_event("habit_completed", {
            "habit_id": str(self.id),
            "date": str(completion_date),
        })

        return completion

    def skip(self, completion_date: date = None, notes: str = "") -> HabitCompletion:
        """Mark habit as skipped for a date."""
        if completion_date is None:
            completion_date = date.today()

        completion = HabitCompletion.create_skipped(
            habit_id=str(self.id),
            completion_date=completion_date,
            notes=notes,
        )

        self._record_event("habit_skipped", {
            "habit_id": str(self.id),
            "date": str(completion_date),
        })

        return completion

    def _update_statistics_on_completion(self, completion_date: date) -> None:
        """Update habit statistics after completion."""
        stats = self.statistics
        new_total_completions = stats.total_completions + 1

        # Calculate streaks
        # This is simplified - in production you'd query completions
        new_current_streak = stats.current_streak + 1
        new_longest_streak = max(stats.longest_streak, new_current_streak)

        new_stats = HabitStatistics(
            total_completions=new_total_completions,
            total_scheduled=stats.total_scheduled + 1,
            current_streak=new_current_streak,
            longest_streak=new_longest_streak,
            completion_rate=Decimal("0"),  # Will be recalculated
            last_completed=completion_date,
            first_completed=stats.first_completed or completion_date,
        )
        self.statistics = new_stats

        # Check goal achievement
        if self.goal:
            if self.goal.goal_type == "streak" and new_current_streak >= self.goal.target_value:
                pass  # Goal achieved event would be fired

    def activate(self) -> None:
        if self.status == HabitStatus.ARCHIVED:
            raise ValueError("Cannot activate archived habit")
        self.status = HabitStatus.ACTIVE
        self._record_event("habit_activated", {"habit_id": str(self.id)})

    def pause(self) -> None:
        if self.status != HabitStatus.ACTIVE:
            raise ValueError(f"Cannot pause habit with status {self.status}")
        self.status = HabitStatus.PAUSED
        self._record_event("habit_paused", {"habit_id": str(self.id)})

    def archive(self) -> None:
        if self.status == HabitStatus.ARCHIVED:
            return
        self.status = HabitStatus.ARCHIVED
        self.archived_at = datetime.utcnow()
        self._record_event("habit_archived", {"habit_id": str(self.id)})

    def unarchive(self) -> None:
        if self.status != HabitStatus.ARCHIVED:
            raise ValueError("Habit is not archived")
        self.status = HabitStatus.ACTIVE
        self.archived_at = None
        self._record_event("habit_unarchived", {"habit_id": str(self.id)})

    def is_due_today(self, check_date: date = None) -> bool:
        """Check if habit is due on a specific date."""
        if check_date is None:
            check_date = date.today()

        if check_date < self.start_date:
            return False
        if self.end_date and check_date > self.end_date:
            return False
        if self.status != HabitStatus.ACTIVE:
            return False

        # Check schedule
        if self.schedule.schedule_type == HabitScheduleType.DAILY:
            return True
        elif self.schedule.schedule_type == HabitScheduleType.WEEKLY:
            return check_date.weekday() in self.schedule.weekdays
        elif self.schedule.schedule_type == HabitScheduleType.MONTHLY:
            return check_date.day in self.schedule.month_days
        elif self.schedule.schedule_type == HabitScheduleType.CUSTOM_RRULE:
            # Would use RRULE to check
            return True
        return False


@dataclass
class HabitCompletionRecord(Entity):
    """Habit completion record entity."""

    habit_id: UUID
    completion_date: date
    status: CompletionStatus = CompletionStatus.PENDING
    completed_at: datetime = None
    notes: str = ""

    @classmethod
    def create_completed(
        cls,
        habit_id: UUID,
        completion_date: date,
        notes: str = "",
    ) -> Self:
        return cls(
            id=uuid4(),
            habit_id=habit_id,
            completion_date=completion_date,
            status=CompletionStatus.COMPLETED,
            completed_at=datetime.utcnow(),
            notes=notes,
        )

    @classmethod
    def create_skipped(
        cls,
        habit_id: UUID,
        completion_date: date,
        notes: str = "",
    ) -> Self:
        return cls(
            id=uuid4(),
            habit_id=habit_id,
            completion_date=completion_date,
            status=CompletionStatus.SKIPPED,
            notes=notes,
        )

    def mark_completed(self) -> None:
        if self.status != CompletionStatus.PENDING:
            raise ValueError("Record already processed")
        self.status = CompletionStatus.COMPLETED
        self.completed_at = datetime.utcnow()