"""
Planner domain exceptions.
"""
from shared.domain.exceptions import (
    DomainError, ValidationError, NotFoundError, ConflictError,
    BusinessRuleError, CircularDependencyError, InvalidTransitionError,
    RecurrenceError
)

# Re-export shared exceptions
__all__ = [
    "DomainError", "ValidationError", "NotFoundError", "ConflictError",
    "BusinessRuleError", "CircularDependencyError", "InvalidTransitionError",
    "RecurrenceError", "TimeConflictError", "TimerAlreadyRunningError",
]


class TimeConflictError(BusinessRuleError):
    """Time conflict detected."""
    code = "TIME_CONFLICT"
    message = "Time slot conflicts with existing event"


class TimerAlreadyRunningError(BusinessRuleError):
    """Timer is already running for this owner."""
    code = "TIMER_ALREADY_RUNNING"
    message = "A timer is already running"
