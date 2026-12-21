"""Habits domain package."""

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

from modules.habits.domain.entities import (
    Habit,
    HabitCompletionRecord,
)

from modules.habits.domain.exceptions import (
    HabitNotFoundError,
    HabitCompletionNotFoundError,
    HabitStatusError,
    HabitScheduleError,
    HabitCompletionError,
    HabitGoalError,
    DuplicateCompletionError,
    HabitNotDueError,
)

__all__ = [
    # Enums
    "HabitStatus",
    "HabitFrequency",
    "HabitScheduleType",
    "HabitGoalType",
    "CompletionStatus",
    # Value Objects
    "HabitSchedule",
    "HabitGoal",
    "HabitStatistics",
    "HabitCompletion",
    # Entities
    "Habit",
    "HabitCompletionRecord",
    # Exceptions
    "HabitNotFoundError",
    "HabitCompletionNotFoundError",
    "HabitStatusError",
    "HabitScheduleError",
    "HabitCompletionError",
    "HabitGoalError",
    "DuplicateCompletionError",
    "HabitNotDueError",
]