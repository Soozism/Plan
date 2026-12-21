"""Goals domain enums."""
from __future__ import annotations
from enum import Enum


class GoalType(Enum):
    """Goal type classification."""

    LONG_TERM = "long_term"
    SHORT_TERM = "short_term"
    OBJECTIVE = "objective"

    @property
    def label(self) -> str:
        labels = {
            "long_term": "Long-term Goal",
            "short_term": "Short-term Goal",
            "objective": "Objective",
        }
        return labels.get(self.value, self.value.replace("_", " ").title())

    @classmethod
    def choices(cls):
        return [(e.value, e.label) for e in cls]


class KeyResultType(Enum):
    """Key Result measurement types."""

    NUMBER = "number"
    PERCENTAGE = "percentage"
    BOOLEAN = "boolean"
    CURRENCY = "currency"
    DURATION = "duration"

    @property
    def label(self) -> str:
        return self.value.title()

    @classmethod
    def choices(cls):
        return [(e.value, e.label) for e in cls]


class MilestoneStatus(str, Enum):
    """Milestone status."""

    PENDING = "pending"
    IN_PROGRESS = "in_progress"
    COMPLETED = "completed"
    OVERDUE = "overdue"

    @property
    def label(self) -> str:
        return self.value.replace("_", " ").title()

    @classmethod
    def choices(cls):
        return [(e.value, e.label) for e in cls]