"""Goals domain exceptions."""
from __future__ import annotations
from shared.domain.exceptions import (
    ValidationError,
    NotFoundError,
    ConflictError,
    BusinessRuleError,
)


class GoalNotFoundError(NotFoundError):
    """Goal not found."""

    def __init__(self, goal_id: str | None = None):
        message = f"Goal not found{f': {goal_id}' if goal_id else ''}"
        super().__init__(message)
        self.goal_id = goal_id


class KeyResultNotFoundError(NotFoundError):
    """Key Result not found."""

    def __init__(self, key_result_id: str | None = None):
        message = f"Key Result not found{f': {key_result_id}' if key_result_id else ''}"
        super().__init__(message)
        self.key_result_id = key_result_id


class MilestoneNotFoundError(NotFoundError):
    """Milestone not found."""

    def __init__(self, milestone_id: str | None = None):
        message = f"Milestone not found{f': {milestone_id}' if milestone_id else ''}"
        super().__init__(message)
        self.milestone_id = milestone_id


class GoalStatusTransitionError(BusinessRuleError):
    """Invalid goal status transition."""

    def __init__(self, current_status: str, attempted_action: str):
        message = f"Cannot {attempted_action} goal with status {current_status}"
        super().__init__(message)
        self.current_status = current_status
        self.attempted_action = attempted_action


class KeyResultValueError(ValidationError):
    """Invalid key result value."""

    def __init__(self, message: str, field: str = "value"):
        super().__init__(message, field=field)


class MilestoneOverdueError(BusinessRuleError):
    """Milestone is overdue."""

    def __init__(self, milestone_id: str, due_date: str):
        message = f"Milestone {milestone_id} is overdue (due: {due_date})"
        super().__init__(message)
        self.milestone_id = milestone_id
        self.due_date = due_date


class CircularGoalReferenceError(BusinessRuleError):
    """Circular goal reference detected."""

    def __init__(self, goal_id: str, parent_id: str):
        message = f"Circular goal reference: goal {goal_id} cannot be parent of {parent_id}"
        super().__init__(message)
        self.goal_id = goal_id
        self.parent_id = parent_id