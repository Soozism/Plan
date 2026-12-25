"""Habits infrastructure models."""
import uuid
from datetime import date, time
from decimal import Decimal
from django.db import models
from django.conf import settings
from django.utils import timezone
from shared.database.models import BaseModel
from shared.domain.enums import HabitStatus
from modules.habits.domain.enums import (
    HabitFrequency,
    HabitScheduleType,
    HabitGoalType,
    CompletionStatus,
)

HABIT_STATUS_CHOICES = [(s.value, s.value.title()) for s in HabitStatus]


class Habit(BaseModel):
    """Habit model."""

    owner = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name="habits",
    )
    title = models.CharField(max_length=500)
    description = models.TextField(blank=True)
    # Phase 2 (43/44): build/break/maintain, cue + routine stack,
    # waitlist when the active cap is hit, XP feeding a linked goal.
    kind = models.CharField(max_length=20, default="build", choices=[
        ("build", "Build"), ("break", "Break"), ("maintain", "Maintain")])
    cue = models.CharField(max_length=300, blank=True)
    routine_stack = models.CharField(max_length=40, blank=True, choices=[
        ("morning", "Morning"), ("evening", "Evening"),
        ("work_start", "Work start"), ("work_end", "Work end"),
        ("custom", "Custom")])
    routine_order = models.IntegerField(default=0)
    waitlisted = models.BooleanField(default=False, db_index=True)
    xp_per_completion = models.IntegerField(default=10)
    goal = models.ForeignKey(
        "goals.Goal", on_delete=models.SET_NULL, null=True, blank=True,
        related_name="habits")
    rest_weekdays = models.JSONField(default=list)  # Python weekday()s
    # Phase 4 (45): shrink suggestion dismissed until this date.
    shrink_dismissed_until = models.DateField(null=True, blank=True)
    status = models.CharField(
        max_length=20,
        choices=HABIT_STATUS_CHOICES,
        default=HabitStatus.ACTIVE.value,
    )
    # Schedule fields
    schedule_type = models.CharField(
        max_length=20,
        choices=HabitScheduleType.choices(),
        default=HabitScheduleType.DAILY.value,
    )
    frequency = models.CharField(
        max_length=20,
        choices=HabitFrequency.choices(),
        default=HabitFrequency.DAILY.value,
    )
    interval = models.IntegerField(default=1)
    weekdays = models.JSONField(default=list)  # List of weekday numbers (0-6)
    month_days = models.JSONField(default=list)  # List of month days (1-31)
    rrule = models.CharField(max_length=500, blank=True)
    reminder_time = models.TimeField(null=True, blank=True)
    # Goal fields
    goal_type = models.CharField(
        max_length=20,
        choices=HabitGoalType.choices(),
        blank=True,
    )
    goal_target_value = models.IntegerField(null=True, blank=True)
    goal_target_date = models.DateField(null=True, blank=True)
    # Statistics fields (denormalized for performance)
    total_completions = models.IntegerField(default=0)
    total_scheduled = models.IntegerField(default=0)
    current_streak = models.IntegerField(default=0)
    longest_streak = models.IntegerField(default=0)
    completion_rate = models.DecimalField(max_digits=5, decimal_places=2, default=Decimal("0"))
    last_completed = models.DateField(null=True, blank=True)
    first_completed = models.DateField(null=True, blank=True)
    # Dates
    start_date = models.DateField(default=date.today)
    end_date = models.DateField(null=True, blank=True)
    archived_at = models.DateTimeField(null=True, blank=True)
    area = models.ForeignKey(
        "core.Area", on_delete=models.SET_NULL, null=True, blank=True,
        related_name="habits",
    )
    category = models.ForeignKey(
        "core.Category", on_delete=models.SET_NULL, null=True, blank=True,
        related_name="habits",
    )
    legacy_category = models.ForeignKey(
        "database.Category", on_delete=models.SET_NULL, null=True, blank=True,
        related_name="habits_legacy",
    )
    tags = models.ManyToManyField(
        "core.Tag", related_name="habits", blank=True,
    )
    legacy_tags = models.ManyToManyField(
        "database.Tag", related_name="habits_legacy", blank=True,
    )

    class Meta:
        db_table = "habits_habits"
        ordering = ["-created_at"]
        indexes = [
            models.Index(fields=["owner", "status"]),
            models.Index(fields=["owner", "schedule_type"]),
            models.Index(fields=["owner", "start_date"]),
            models.Index(fields=["owner", "end_date"]),
        ]

    def __str__(self):
        return self.title

    def activate(self) -> None:
        if self.status == HabitStatus.ARCHIVED.value:
            raise ValueError("Cannot activate archived habit")
        self.status = HabitStatus.ACTIVE.value
        self.save(update_fields=["status", "updated_at"])

    def pause(self) -> None:
        if self.status != HabitStatus.ACTIVE.value:
            raise ValueError(f"Cannot pause habit with status {self.status}")
        self.status = HabitStatus.PAUSED.value
        self.save(update_fields=["status", "updated_at"])

    def archive(self) -> None:
        if self.status == HabitStatus.ARCHIVED.value:
            return
        self.status = HabitStatus.ARCHIVED.value
        self.archived_at = timezone.now()
        self.save(update_fields=["status", "archived_at", "updated_at"])

    def unarchive(self) -> None:
        if self.status != HabitStatus.ARCHIVED.value:
            raise ValueError("Habit is not archived")
        self.status = HabitStatus.ACTIVE.value
        self.archived_at = None
        self.save(update_fields=["status", "archived_at", "updated_at"])

    def is_due_today(self, check_date: date = None) -> bool:
        """Check if habit is due on a specific date."""
        if check_date is None:
            check_date = date.today()

        if check_date < self.start_date:
            return False
        if self.end_date and check_date > self.end_date:
            return False
        if self.status != HabitStatus.ACTIVE.value:
            return False

        # Check schedule
        if self.schedule_type == HabitScheduleType.DAILY.value:
            return True
        elif self.schedule_type == HabitScheduleType.WEEKLY.value:
            return check_date.weekday() in (self.weekdays or [])
        elif self.schedule_type == HabitScheduleType.MONTHLY.value:
            return check_date.day in (self.month_days or [])
        elif self.schedule_type == HabitScheduleType.CUSTOM_RRULE.value:
            return True
        return False


class HabitCompletionRecord(BaseModel):
    """Habit completion record model."""

    owner = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name="habit_completions",
    )
    habit = models.ForeignKey(
        Habit,
        on_delete=models.CASCADE,
        related_name="completion_records",
    )
    completion_date = models.DateField(db_index=True)
    status = models.CharField(
        max_length=20,
        choices=CompletionStatus.choices(),
        default=CompletionStatus.PENDING.value,
    )
    completed_at = models.DateTimeField(null=True, blank=True)
    notes = models.TextField(blank=True)
    # Phase 2 (21): freeze/rest days do not break streak or strength.
    is_freeze = models.BooleanField(default=False)
    is_rest = models.BooleanField(default=False)

    class Meta:
        db_table = "habits_completion_records"
        unique_together = [["habit", "completion_date"]]
        ordering = ["-completion_date"]
        indexes = [
            models.Index(fields=["owner", "habit", "completion_date"]),
            models.Index(fields=["owner", "completion_date"]),
            models.Index(fields=["habit", "status"]),
        ]

    def __str__(self):
        return f"{self.habit.title} - {self.completion_date} ({self.status})"

    def mark_completed(self) -> None:
        if self.status != CompletionStatus.PENDING.value:
            raise ValueError("Record already processed")
        self.status = CompletionStatus.COMPLETED.value
        self.completed_at = timezone.now()
        self.save(update_fields=["status", "completed_at", "updated_at"])

    def mark_skipped(self) -> None:
        if self.status != CompletionStatus.PENDING.value:
            raise ValueError("Record already processed")
        self.status = CompletionStatus.SKIPPED.value
        self.save(update_fields=["status", "updated_at"])