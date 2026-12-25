"""Habits application services."""
from __future__ import annotations
from datetime import date, datetime, time, timedelta
from decimal import Decimal
from typing import Optional, List
import uuid
from django.db import transaction as db_transaction
from django.utils import timezone
from shared.application.services import ApplicationService
from shared.domain.exceptions import ValidationError, NotFoundError, ConflictError
from shared.domain.enums import HabitStatus
from modules.habits.domain.enums import (
    HabitFrequency,
    HabitScheduleType,
    HabitGoalType,
    CompletionStatus,
)
from modules.habits.domain.exceptions import (
    HabitNotFoundError,
    HabitCompletionNotFoundError,
    HabitStatusError,
    HabitScheduleError,
    HabitCompletionError,
    DuplicateCompletionError,
    HabitNotDueError,
)
from modules.habits.infrastructure.repositories import (
    HabitRepository,
    HabitCompletionRepository,
)
from modules.habits.application.commands import *
from modules.habits.application.queries import *
from modules.habits.application.dtos import *


def _to_enum(enum_cls, value):
    """Tolerate legacy rows storing ``str(enum_member)`` instead of value."""
    if isinstance(value, enum_cls):
        return value
    if isinstance(value, str) and "." in value:
        member = value.rsplit(".", 1)[-1]
        if member in enum_cls.__members__:
            return enum_cls[member]
    return enum_cls(value)


class HabitService(ApplicationService):
    """Habit service."""

    def __init__(self):
        super().__init__()
        self.habit_repo = HabitRepository()
        self.completion_repo = HabitCompletionRepository()

    def create_habit(self, command: CreateHabitCommand) -> HabitDTO:
        from modules.habits.infrastructure.models import Habit

        # Validate schedule
        self._validate_schedule(command)

        schedule = HabitScheduleDTO(
            schedule_type=command.schedule_type,
            frequency=command.frequency,
            interval=command.interval,
            weekdays=command.weekdays or [],
            month_days=command.month_days or [],
            rrule=command.rrule,
            reminder_time=command.reminder_time,
        )

        goal = None
        if command.goal_type:
            goal = HabitGoalDTO(
                goal_type=command.goal_type,
                target_value=command.goal_target_value or 0,
                target_date=command.goal_target_date,
            )

        from django.contrib.auth import get_user_model
        from modules.relations.application.phase2 import enforce_habit_cap
        owner = get_user_model().objects.get(id=command.owner_id)
        waitlisted = bool(getattr(command, "waitlisted", False)) or \
            enforce_habit_cap(owner)
        if getattr(command, "goal_id", None):
            from modules.goals.infrastructure.models import Goal
            if not Goal.objects.filter(
                    id=command.goal_id, owner_id=command.owner_id,
                    is_deleted=False).exists():
                raise NotFoundError("Goal not found")
        with db_transaction.atomic():
            habit = Habit.objects.create(
                owner_id=command.owner_id,
                title=command.title,
                description=command.description,
                kind=getattr(command, "kind", "build") or "build",
                cue=getattr(command, "cue", "") or "",
                routine_stack=getattr(command, "routine_stack", "") or "",
                routine_order=getattr(command, "routine_order", 0) or 0,
                xp_per_completion=getattr(
                    command, "xp_per_completion", 10) or 10,
                goal_id=getattr(command, "goal_id", None),
                rest_weekdays=getattr(command, "rest_weekdays", None) or [],
                waitlisted=waitlisted,
                status=(HabitStatus.PAUSED.value if waitlisted
                        else HabitStatus.ACTIVE.value),
                schedule_type=command.schedule_type.value,
                frequency=command.frequency.value,
                interval=command.interval,
                weekdays=command.weekdays or [],
                month_days=command.month_days or [],
                rrule=command.rrule,
                reminder_time=command.reminder_time,
                goal_type=command.goal_type.value if command.goal_type else "",
                goal_target_value=command.goal_target_value,
                goal_target_date=command.goal_target_date,
                start_date=command.start_date or date.today(),
                end_date=command.end_date,
            )
            self._apply_assignments(command, habit, fields_set={
                name for name in ("area_id", "category_id", "tag_ids")
                if getattr(command, name) is not None})

        self._record_event("habit_created", {"habit_id": str(habit.id), "title": habit.title})
        return self._habit_to_dto(habit)

    def update_habit(self, command: UpdateHabitCommand) -> HabitDTO:
        habit = self.habit_repo.get_by_id(command.habit_id, command.owner_id)
        if not habit:
            raise HabitNotFoundError(str(command.habit_id))

        if command.title is not None:
            habit.title = command.title
        if command.description is not None:
            habit.description = command.description
        if command.status is not None:
            habit.status = command.status.value
        if command.schedule_type is not None:
            habit.schedule_type = command.schedule_type.value
        if command.frequency is not None:
            habit.frequency = command.frequency.value
        if command.interval is not None:
            habit.interval = command.interval
        if command.weekdays is not None:
            habit.weekdays = command.weekdays
        if command.month_days is not None:
            habit.month_days = command.month_days
        if command.rrule is not None:
            habit.rrule = command.rrule
        if command.reminder_time is not None:
            habit.reminder_time = command.reminder_time
        if command.goal_type is not None:
            habit.goal_type = command.goal_type.value
        if command.goal_target_value is not None:
            habit.goal_target_value = command.goal_target_value
        if command.goal_target_date is not None:
            habit.goal_target_date = command.goal_target_date
        if command.start_date is not None:
            habit.start_date = command.start_date
        if command.end_date is not None:
            habit.end_date = command.end_date
        for _field in ("kind", "cue", "routine_stack", "routine_order",
                       "xp_per_completion", "rest_weekdays", "waitlisted"):
            if getattr(command, _field, None) is not None:
                setattr(habit, _field, getattr(command, _field))
        if getattr(command, "goal_id", None) is not None or \
                "goal_id" in (getattr(command, "fields_set", set()) or set()):
            habit.goal_id = command.goal_id
        if command.status is not None and \
                command.status.value == HabitStatus.ACTIVE.value:
            from django.contrib.auth import get_user_model
            from modules.relations.application.phase2 import enforce_habit_cap
            owner = get_user_model().objects.get(id=command.owner_id)
            if enforce_habit_cap(owner, habit):
                habit.waitlisted = True
                habit.status = HabitStatus.PAUSED.value
            else:
                habit.waitlisted = False

        # Validate the merged schedule (update previously skipped this,
        # so e.g. weekly without weekdays was accepted).
        schedule_type = _to_enum(HabitScheduleType, habit.schedule_type)
        if schedule_type == HabitScheduleType.WEEKLY and not habit.weekdays:
            raise HabitScheduleError("Weekly habits must have at least one weekday")
        if schedule_type == HabitScheduleType.MONTHLY and not habit.month_days:
            raise HabitScheduleError("Monthly habits must have at least one month day")

        habit.save()
        self._apply_assignments(
            command, habit,
            fields_set=getattr(command, "fields_set", set()) or set())
        self._record_event("habit_updated", {"habit_id": str(habit.id)})
        return self._habit_to_dto(habit)

    def complete_habit(self, command: CompleteHabitCommand) -> HabitCompletionDTO:
        habit = self.habit_repo.get_by_id(command.habit_id, command.owner_id)
        if not habit:
            raise HabitNotFoundError(str(command.habit_id))

        if habit.status != HabitStatus.ACTIVE.value:
            raise HabitStatusError(habit.status, "complete")

        if not habit.is_due_today(command.completion_date):
            raise HabitNotDueError(str(habit.id), str(command.completion_date))

        # Check for duplicate completion
        existing = self.completion_repo.get_for_date(habit.id, command.completion_date, command.owner_id)
        if existing:
            if existing.status == CompletionStatus.COMPLETED.value:
                raise DuplicateCompletionError(str(habit.id), str(command.completion_date))
            # Update existing
            existing.status = CompletionStatus.COMPLETED.value
            existing.completed_at = timezone.now()
            existing.notes = command.notes
            existing.is_freeze = False
            existing.is_rest = False
            existing.save(update_fields=["status", "completed_at", "notes",
                                         "is_freeze", "is_rest", "updated_at"])
            completion = existing
        else:
            # Create new completion record
            completion = self.completion_repo.model.objects.create(
                owner_id=command.owner_id,
                habit=habit,
                completion_date=command.completion_date,
                status=CompletionStatus.COMPLETED.value,
                completed_at=timezone.now(),
                notes=command.notes,
            )

        # Update habit statistics
        self._update_habit_statistics(habit)

        self._record_event("habit_completed", {"habit_id": str(habit.id), "date": str(command.completion_date)})
        return self._completion_to_dto(completion)

    def skip_habit(self, command: SkipHabitCommand) -> HabitCompletionDTO:
        habit = self.habit_repo.get_by_id(command.habit_id, command.owner_id)
        if not habit:
            raise HabitNotFoundError(str(command.habit_id))

        if habit.status != HabitStatus.ACTIVE.value:
            raise HabitStatusError(habit.status, "skip")

        if not habit.is_due_today(command.completion_date):
            raise HabitNotDueError(str(habit.id), str(command.completion_date))

        existing = self.completion_repo.get_for_date(habit.id, command.completion_date, command.owner_id)
        if existing:
            if existing.status == CompletionStatus.SKIPPED.value:
                raise DuplicateCompletionError(str(habit.id), str(command.completion_date))
            existing.status = CompletionStatus.SKIPPED.value
            existing.notes = command.notes
            existing.save(update_fields=["status", "notes", "updated_at"])
            completion = existing
        else:
            completion = self.completion_repo.model.objects.create(
                owner_id=command.owner_id,
                habit=habit,
                completion_date=command.completion_date,
                status=CompletionStatus.SKIPPED.value,
                notes=command.notes,
            )

        self._record_event("habit_skipped", {"habit_id": str(habit.id), "date": str(command.completion_date)})
        return self._completion_to_dto(completion)

    def activate_habit(self, command: ActivateHabitCommand) -> HabitDTO:
        habit = self.habit_repo.get_by_id(command.habit_id, command.owner_id)
        if not habit:
            raise HabitNotFoundError(str(command.habit_id))

        from django.contrib.auth import get_user_model
        from modules.relations.application.phase2 import enforce_habit_cap
        owner = get_user_model().objects.get(id=command.owner_id)
        if enforce_habit_cap(owner, habit):
            habit.waitlisted = True
            habit.save(update_fields=["waitlisted", "updated_at"])
            raise HabitStatusError(habit.status, "activate (cap reached, waitlisted)")
        habit.waitlisted = False
        habit.activate()
        self._record_event("habit_activated", {"habit_id": str(habit.id)})
        return self._habit_to_dto(habit)

    def pause_habit(self, command: PauseHabitCommand) -> HabitDTO:
        habit = self.habit_repo.get_by_id(command.habit_id, command.owner_id)
        if not habit:
            raise HabitNotFoundError(str(command.habit_id))

        habit.pause()
        self._record_event("habit_paused", {"habit_id": str(habit.id)})
        return self._habit_to_dto(habit)

    def archive_habit(self, command: ArchiveHabitCommand) -> HabitDTO:
        habit = self.habit_repo.get_by_id(command.habit_id, command.owner_id)
        if not habit:
            raise HabitNotFoundError(str(command.habit_id))

        habit.archive()
        self._record_event("habit_archived", {"habit_id": str(habit.id)})
        return self._habit_to_dto(habit)

    def unarchive_habit(self, command: UnarchiveHabitCommand) -> HabitDTO:
        habit = self.habit_repo.get_by_id(command.habit_id, command.owner_id)
        if not habit:
            raise HabitNotFoundError(str(command.habit_id))

        habit.unarchive()
        self._record_event("habit_unarchived", {"habit_id": str(habit.id)})
        return self._habit_to_dto(habit)

    def delete_habit(self, command: DeleteHabitCommand) -> None:
        habit = self.habit_repo.get_by_id(command.habit_id, command.owner_id)
        if not habit:
            raise HabitNotFoundError(str(command.habit_id))

        if command.cascade:
            for record in habit.completion_records.filter(is_deleted=False):
                record.delete()
        habit.delete()
        self._record_event("habit_deleted", {"habit_id": str(command.habit_id)})

    def get_habit(self, query: GetHabitQuery) -> HabitDTO:
        habit = self.habit_repo.get_by_id(query.habit_id, query.owner_id)
        if not habit:
            raise HabitNotFoundError(str(query.habit_id))
        return self._habit_to_dto(habit)

    def list_habits(self, query: ListHabitsQuery) -> HabitListResponse:
        filters = {}
        if query.status:
            filters["status"] = query.status
        if query.schedule_type:
            filters["schedule_type"] = query.schedule_type
        if query.start_date:
            filters["start_date__gte"] = query.start_date
        if query.end_date:
            filters["end_date__lte"] = query.end_date
        if getattr(query, "area_id", None):
            filters["area_id"] = query.area_id

        items, total = self.habit_repo.list(query.owner_id, filters=filters)
        return HabitListResponse(
            items=[self._habit_to_dto(h) for h in items],
            total=total,
            page=1,
            page_size=total,
            total_pages=1,
        )

    def get_due_habits(self, query: GetDueHabitsQuery) -> List[HabitSummaryDTO]:
        habits = self.habit_repo.get_due_habits(query.owner_id, query.date)
        summaries = []
        completed_today = 0

        for habit in habits:
            summary = self._habit_to_summary_dto(habit, query.date)
            if summary.today_completion and summary.today_completion.status == CompletionStatus.COMPLETED:
                completed_today += 1
            summaries.append(summary)

        total_due = len(summaries)
        completion_rate = Decimal("0")
        if total_due > 0:
            completion_rate = (Decimal(str(completed_today)) / Decimal(str(total_due)) * Decimal("100")).quantize(Decimal("0.01"))

        return HabitSummaryListResponse(
            owner_id=query.owner_id,
            date=query.date,
            due_habits=summaries,
            completed_today=completed_today,
            total_due=total_due,
            completion_rate=completion_rate,
        )

    def get_habits_summary(self, query: GetHabitsSummaryQuery) -> HabitsSummaryDTO:
        """Aggregate summary across all of the owner's habits.

        Owner isolation comes from ``habit_repo.for_owner`` (non-deleted
        habits of this owner only); every count below is derived from
        that habit set, so another user's habits/records never leak in.
        An owner with no habits gets an all-zeros summary, not an error.
        """
        summary_date = query.date or date.today()
        habits = list(self.habit_repo.for_owner(query.owner_id))
        habit_ids = [h.id for h in habits]

        status_counts = {status.value: 0 for status in HabitStatus}
        for habit in habits:
            if habit.status in status_counts:
                status_counts[habit.status] += 1

        due_habits = [h for h in habits if h.is_due_today(summary_date)]
        due_ids = [h.id for h in due_habits]

        records = self.completion_repo.model.objects.filter(
            owner_id=query.owner_id,
            habit_id__in=habit_ids,
        )
        total_completions = records.filter(
            status=CompletionStatus.COMPLETED.value,
        ).count()
        completed_today = records.filter(
            habit_id__in=due_ids,
            completion_date=summary_date,
            status=CompletionStatus.COMPLETED.value,
        ).count()
        skipped_today = records.filter(
            habit_id__in=due_ids,
            completion_date=summary_date,
            status=CompletionStatus.SKIPPED.value,
        ).count()

        total_scheduled = sum(self._scheduled_days(h) for h in habits)

        max_current_streak = 0
        longest_streak = 0
        for habit in habits:
            streak_info = self.completion_repo.get_streak_info(habit.id, query.owner_id)
            max_current_streak = max(max_current_streak, streak_info.get("current_streak", 0))
            longest_streak = max(longest_streak, streak_info.get("longest_streak", 0))

        return HabitsSummaryDTO(
            owner_id=query.owner_id,
            date=summary_date,
            total_habits=len(habits),
            active_habits=status_counts[HabitStatus.ACTIVE.value],
            paused_habits=status_counts[HabitStatus.PAUSED.value],
            completed_habits=status_counts[HabitStatus.COMPLETED.value],
            archived_habits=status_counts[HabitStatus.ARCHIVED.value],
            due_today=len(due_habits),
            completed_today=completed_today,
            skipped_today=skipped_today,
            today_completion_rate=self._percentage(completed_today, len(due_habits)),
            total_completions=total_completions,
            total_scheduled=total_scheduled,
            completion_rate=self._percentage(total_completions, total_scheduled),
            max_current_streak=max_current_streak,
            longest_streak=longest_streak,
        )

    def get_habit_statistics(self, query: GetHabitStatisticsQuery) -> HabitStatisticsDTO:
        habit = self.habit_repo.get_by_id(query.habit_id, query.owner_id)
        if not habit:
            raise HabitNotFoundError(str(query.habit_id))

        # Compute statistics from database (more reliable than denormalized fields)
        streak_info = self.completion_repo.get_streak_info(habit.id, query.owner_id)

        # Count total completions
        completions = self.completion_repo.model.objects.filter(
            habit=habit,
            status=CompletionStatus.COMPLETED.value,
        ).count()

        total_scheduled = self._scheduled_days(habit)
        completion_rate = self._percentage(completions, total_scheduled)

        # Get first and last completed dates
        completed_records = self.completion_repo.model.objects.filter(
            habit=habit,
            status=CompletionStatus.COMPLETED.value,
        ).order_by("completion_date")
        
        first_completed = completed_records.first().completion_date if completed_records.exists() else None
        last_completed = completed_records.last().completion_date if completed_records.exists() else None

        return HabitStatisticsDTO(
            total_completions=completions,
            total_scheduled=total_scheduled,
            current_streak=streak_info.get("current_streak", 0),
            longest_streak=streak_info.get("longest_streak", 0),
            completion_rate=completion_rate,
            last_completed=last_completed,
            first_completed=first_completed,
        )

    def get_habit_completions(self, query: GetHabitCompletionsQuery) -> HabitCompletionListResponse:
        items = self.completion_repo.get_for_date_range(
            query.habit_id,
            query.start_date or date.today() - timedelta(days=30),
            query.end_date or date.today(),
            query.owner_id,
        )
        return HabitCompletionListResponse(
            items=[self._completion_to_dto(c) for c in items],
            total=len(items),
            page=1,
            page_size=len(items),
            total_pages=1,
        )

    def get_habit_streaks(self, query: GetHabitStreaksQuery) -> List[HabitStreakDTO]:
        habits = self.habit_repo.get_habits_with_streaks(query.owner_id)
        if query.min_streak:
            habits = [h for h in habits if h.current_streak >= query.min_streak]

        return [
            HabitStreakDTO(
                habit_id=h.id,
                habit_title=h.title,
                current_streak=h.current_streak,
                longest_streak=h.longest_streak,
                last_completed=h.last_completed,
            )
            for h in habits
        ]

    def update_statistics(self, command: UpdateHabitStatisticsCommand) -> HabitStatisticsDTO:
        habit = self.habit_repo.get_by_id(command.habit_id, command.owner_id)
        if not habit:
            raise HabitNotFoundError(str(command.habit_id))

        self._update_habit_statistics(habit)
        return self.get_habit_statistics(GetHabitStatisticsQuery(habit_id=habit.id, owner_id=habit.owner_id))

    @staticmethod
    def _percentage(part: int, whole: int) -> Decimal:
        if whole <= 0:
            return Decimal("0")
        return (Decimal(str(part)) / Decimal(str(whole)) * Decimal("100")).quantize(Decimal("0.01"))

    @staticmethod
    def _scheduled_days(habit, until: Optional[date] = None) -> int:
        """Scheduled days from the habit's start to ``until`` (today).

        Same calculation per-habit statistics always used, extracted so
        the aggregate summary sums exactly the per-habit values. A habit
        starting in the future has 0 scheduled days (previously the raw
        day count could go negative for daily habits).
        """
        until = until or date.today()
        end = habit.end_date if habit.end_date and habit.end_date < until else until
        total_days = (end - habit.start_date).days + 1
        if total_days <= 0:
            return 0

        if habit.schedule_type == HabitScheduleType.WEEKLY.value:
            weekdays = habit.weekdays or []
            return sum(1 for i in range(total_days)
                       if (habit.start_date + timedelta(days=i)).weekday() in weekdays)
        if habit.schedule_type == HabitScheduleType.MONTHLY.value:
            month_days = habit.month_days or []
            return sum(1 for i in range(total_days)
                       if (habit.start_date + timedelta(days=i)).day in month_days)
        return total_days

    def _validate_schedule(self, command: CreateHabitCommand) -> None:
        if command.schedule_type == HabitScheduleType.WEEKLY and not command.weekdays:
            raise HabitScheduleError("Weekly habits must have at least one weekday")
        if command.schedule_type == HabitScheduleType.MONTHLY and not command.month_days:
            raise HabitScheduleError("Monthly habits must have at least one month day")

    def _update_habit_statistics(self, habit) -> None:
        streak_info = self.completion_repo.get_streak_info(habit.id, habit.owner_id)

        # Count total completions
        completions = self.completion_repo.model.objects.filter(
            habit=habit,
            status=CompletionStatus.COMPLETED.value,
        ).count()

        total_scheduled = self._scheduled_days(habit)
        completion_rate = self._percentage(completions, total_scheduled)

        habit.total_completions = completions
        habit.total_scheduled = total_scheduled
        habit.current_streak = streak_info.get("current_streak", 0)
        habit.longest_streak = streak_info.get("longest_streak", 0)
        habit.completion_rate = completion_rate
        habit.save(update_fields=[
            "total_completions", "total_scheduled", "current_streak",
            "longest_streak", "completion_rate", "updated_at",
        ])

    def _apply_assignments(self, command, habit, fields_set):
        from django.contrib.auth import get_user_model
        from modules.relations.application.assignments import apply_assignments
        owner = get_user_model().objects.get(id=command.owner_id)
        apply_assignments(owner, habit, {
            "area_id": command.area_id,
            "category_id": command.category_id,
            "tag_ids": command.tag_ids,
        }, fields_set=fields_set)

    def _rollup(self, habit):
        try:
            from django.contrib.auth import get_user_model
            from modules.relations.application.rollups import habit_rollup
            owner = get_user_model().objects.get(id=habit.owner_id)
            return habit_rollup(owner, habit)
        except Exception:
            return {}

    def _habit_to_dto(self, habit) -> HabitDTO:
        schedule = HabitScheduleDTO(
            schedule_type=_to_enum(HabitScheduleType, habit.schedule_type),
            frequency=_to_enum(HabitFrequency, habit.frequency),
            interval=habit.interval,
            weekdays=habit.weekdays or [],
            month_days=habit.month_days or [],
            rrule=habit.rrule,
            reminder_time=habit.reminder_time,
        )

        goal = None
        if habit.goal_type:
            goal = HabitGoalDTO(
                goal_type=_to_enum(HabitGoalType, habit.goal_type),
                target_value=habit.goal_target_value or 0,
                target_date=habit.goal_target_date,
                current_streak=habit.current_streak,
                longest_streak=habit.longest_streak,
                total_completions=habit.total_completions,
            )

        statistics = HabitStatisticsDTO(
            total_completions=habit.total_completions,
            total_scheduled=habit.total_scheduled,
            current_streak=habit.current_streak,
            longest_streak=habit.longest_streak,
            completion_rate=habit.completion_rate,
            last_completed=habit.last_completed,
            first_completed=habit.first_completed,
        )

        return HabitDTO(
            id=habit.id,
            owner_id=habit.owner_id,
            title=habit.title,
            description=habit.description,
            status=_to_enum(HabitStatus, habit.status),
            schedule=schedule,
            goal=goal,
            statistics=statistics,
            start_date=habit.start_date,
            end_date=habit.end_date,
            area_id=getattr(habit, "area_id", None),
            area_name=(habit.area.name if getattr(habit, "area_id", None)
                       else None),
            area_color=(habit.area.color if getattr(habit, "area_id", None)
                        else None),
            category_id=getattr(habit, "category_id", None),
            tag_ids=[t.id for t in habit.tags.all()],
            rollup=self._rollup(habit),
            **self._phase2_fields(habit),
            archived_at=habit.archived_at,
            created_at=habit.created_at,
            updated_at=habit.updated_at,
        )

    def _phase2_fields(self, habit):
        try:
            from django.contrib.auth import get_user_model
            from modules.relations.application.phase2 import habit_payload_extra
            owner = get_user_model().objects.get(id=habit.owner_id)
            extra = habit_payload_extra(owner, habit)
            return {k: extra[k] for k in (
                "kind", "cue", "routine_stack", "routine_order",
                "waitlisted", "rest_weekdays", "strength",
                "strength_score", "xp", "xp_per_completion", "goal_id")}
        except Exception:
            return {}

    def _habit_to_summary_dto(self, habit, check_date: date) -> HabitSummaryDTO:
        is_due = habit.is_due_today(check_date)
        today_completion = None

        if is_due:
            completion = self.completion_repo.get_for_date(habit.id, check_date, habit.owner_id)
            if completion:
                today_completion = self._completion_to_dto(completion)

        streak_info = self.completion_repo.get_streak_info(habit.id, habit.owner_id)

        return HabitSummaryDTO(
            habit=self._habit_to_dto(habit),
            is_due_today=is_due,
            today_completion=today_completion,
            streak_info=streak_info,
        )

    def _completion_to_dto(self, completion) -> HabitCompletionDTO:
        return HabitCompletionDTO(
            id=completion.id,
            habit_id=completion.habit_id,
            completion_date=completion.completion_date,
            status=_to_enum(CompletionStatus, completion.status),
            completed_at=completion.completed_at,
            notes=completion.notes,
            is_freeze=getattr(completion, "is_freeze", False),
            is_rest=getattr(completion, "is_rest", False),
            created_at=completion.created_at,
            updated_at=completion.updated_at,
        )