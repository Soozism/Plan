"""
Planner domain enums.
"""
from enum import Enum
from shared.domain.enums import (
    TaskStatus, Priority, DependencyType, EventType, RecurrenceFrequency,
    AvailabilityType
)

# Re-export shared enums
__all__ = [
    "TaskStatus", "Priority", "DependencyType", "EventType", 
    "RecurrenceFrequency", "AvailabilityType",
]

# Planner-specific enums
class TaskPriority(str, Enum):
    LOW = "low"
    MEDIUM = "medium"
    HIGH = "high"
    URGENT = "urgent"


class RecurrenceFrequency(str, Enum):
    DAILY = "daily"
    WEEKLY = "weekly"
    MONTHLY = "monthly"
    YEARLY = "yearly"
    CUSTOM = "custom"


class DependencyType(str, Enum):
    FINISH_TO_START = "finish_to_start"
    START_TO_START = "start_to_start"
    FINISH_TO_FINISH = "finish_to_finish"
    START_TO_FINISH = "start_to_finish"


class EventType(str, Enum):
    PERSONAL = "personal"
    MEETING = "meeting"
    APPOINTMENT = "appointment"
    REMINDER = "reminder"
    TASK_BLOCK = "task_block"
    HABIT = "habit"
    OTHER = "other"
