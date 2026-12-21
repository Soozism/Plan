"""Habits domain value objects."""
from __future__ import annotations
from dataclasses import dataclass
from datetime import date, datetime, time
from decimal import Decimal
from typing import Self, Optional
from shared.domain.entities import ValueObject
from modules.habits.domain.enums import HabitFrequency, HabitScheduleType, HabitGoalType, CompletionStatus


@dataclass(frozen=True, slots=True)
class HabitSchedule(ValueObject):
    """Habit schedule value object."""

    schedule_type: HabitScheduleType
    frequency: HabitFrequency = HabitFrequency.DAILY
    interval: int = 1
    # For weekly: list of weekday numbers (0=Monday, 6=Sunday)
    weekdays: list[int] = None
    # For monthly: list of month days (1-31)
    month_days: list[int] = None
    # Custom RRULE string
    rrule: str = ""
    # Time of day to perform habit
    reminder_time: time = None

    def __post_init__(self):
        if self.weekdays is None:
            object.__setattr__(self, "weekdays", [])
        if self.month_days is None:
            object.__setattr__(self, "month_days", [])


@dataclass(frozen=True, slots=True)
class HabitGoal(ValueObject):
    """Habit goal value object."""

    goal_type: HabitGoalType
    target_value: int
    target_date: date = None
    current_streak: int = 0
    longest_streak: int = 0
    total_completions: int = 0

    @property
    def is_achieved(self) -> bool:
        if self.goal_type == HabitGoalType.STREAK:
            return self.current_streak >= self.target_value
        elif self.goal_type == HabitGoalType.TARGET_COUNT:
            return self.total_completions >= self.target_value
        elif self.goal_type == HabitGoalType.CONSISTENCY:
            # This would need total scheduled days to calculate
            return False
        return False


@dataclass(frozen=True, slots=True)
class HabitStatistics(ValueObject):
    """Habit statistics value object."""

    total_completions: int = 0
    total_scheduled: int = 0
    current_streak: int = 0
    longest_streak: int = 0
    completion_rate: Decimal = Decimal("0")
    last_completed: date = None
    first_completed: date = None

    @property
    def consistency_percentage(self) -> Decimal:
        if self.total_scheduled == 0:
            return Decimal("0")
        return (Decimal(str(self.total_completions)) / Decimal(str(self.total_scheduled)) * Decimal("100")).quantize(Decimal("0.01"))


@dataclass(frozen=True, slots=True)
class HabitCompletion(ValueObject):
    """Single habit completion record."""

    habit_id: str
    date: date
    status: CompletionStatus
    completed_at: datetime = None
    notes: str = ""

    @classmethod
    def create_completed(cls, habit_id: str, completion_date: date, notes: str = "") -> Self:
        return cls(
            habit_id=habit_id,
            date=completion_date,
            status=CompletionStatus.COMPLETED,
            completed_at=datetime.utcnow(),
            notes=notes,
        )

    @classmethod
    def create_skipped(cls, habit_id: str, completion_date: date, notes: str = "") -> Self:
        return cls(
            habit_id=habit_id,
            date=completion_date,
            status=CompletionStatus.SKIPPED,
            notes=notes,
        )