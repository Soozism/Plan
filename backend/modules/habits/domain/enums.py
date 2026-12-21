"""Habits domain enums."""
from __future__ import annotations
from enum import Enum


class HabitFrequency(Enum):
    """Habit frequency types."""

    DAILY = "daily"
    WEEKLY = "weekly"
    MONTHLY = "monthly"
    CUSTOM = "custom"

    @property
    def label(self) -> str:
        return self.value.title()

    @classmethod
    def choices(cls):
        return [(e.value, e.label) for e in cls]


class HabitScheduleType(Enum):
    """Habit schedule types."""

    DAILY = "daily"
    WEEKLY = "weekly"
    MONTHLY = "monthly"
    CUSTOM_RRULE = "custom_rrule"

    @property
    def label(self) -> str:
        labels = {
            "daily": "Daily",
            "weekly": "Weekly",
            "monthly": "Monthly",
            "custom_rrule": "Custom (RRULE)",
        }
        return labels.get(self.value, self.value.replace("_", " ").title())

    @classmethod
    def choices(cls):
        return [(e.value, e.label) for e in cls]


class HabitGoalType(Enum):
    """Habit goal types."""

    STREAK = "streak"  # Maintain a streak
    TARGET_COUNT = "target_count"  # Complete X times
    CONSISTENCY = "consistency"  # Complete X% of scheduled days

    @property
    def label(self) -> str:
        labels = {
            "streak": "Streak Goal",
            "target_count": "Target Count",
            "consistency": "Consistency Goal",
        }
        return labels.get(self.value, self.value.replace("_", " ").title())

    @classmethod
    def choices(cls):
        return [(e.value, e.label) for e in cls]


class CompletionStatus(Enum):
    """Habit completion status for a specific date."""

    PENDING = "pending"
    COMPLETED = "completed"
    SKIPPED = "skipped"
    FAILED = "failed"

    @property
    def label(self) -> str:
        return self.value.title()

    @classmethod
    def choices(cls):
        return [(e.value, e.label) for e in cls]