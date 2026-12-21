"""Habits domain exceptions."""
from __future__ import annotations
from shared.domain.exceptions import (
    ValidationError,
    NotFoundError,
    ConflictError,
    BusinessRuleError,
)


class HabitNotFoundError(NotFoundError):
    """Habit not found."""

    def __init__(self, habit_id: str | None = None):
        message = f"Habit not found{f': {habit_id}' if habit_id else ''}"
        super().__init__(message)
        self.habit_id = habit_id


class HabitCompletionNotFoundError(NotFoundError):
    """Habit completion record not found."""

    def __init__(self, completion_id: str | None = None):
        message = f"Habit completion not found{f': {completion_id}' if completion_id else ''}"
        super().__init__(message)
        self.completion_id = completion_id


class HabitStatusError(BusinessRuleError):
    """Invalid habit status transition."""

    def __init__(self, current_status: str, attempted_action: str):
        message = f"Cannot {attempted_action} habit with status {current_status}"
        super().__init__(message)
        self.current_status = current_status
        self.attempted_action = attempted_action


class HabitScheduleError(ValidationError):
    """Invalid habit schedule configuration."""

    def __init__(self, message: str):
        super().__init__(message, field="schedule")


class HabitCompletionError(BusinessRuleError):
    """Habit completion error."""

    def __init__(self, message: str, habit_id: str | None = None):
        super().__init__(message)
        self.habit_id = habit_id


class HabitGoalError(BusinessRuleError):
    """Habit goal error."""

    def __init__(self, message: str, goal_type: str | None = None):
        super().__init__(message)
        self.goal_type = goal_type


class DuplicateCompletionError(ConflictError):
    """Duplicate completion for the same date."""

    def __init__(self, habit_id: str, date: str):
        message = f"Habit {habit_id} already has a completion for {date}"
        super().__init__(message)
        self.habit_id = habit_id
        self.date = date


class HabitNotDueError(BusinessRuleError):
    """Habit is not due on the specified date."""

    def __init__(self, habit_id: str, date: str):
        message = f"Habit {habit_id} is not due on {date}"
        super().__init__(message)
        self.habit_id = habit_id
        self.date = date