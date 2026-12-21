"""Domain layer - base entities, value objects, enums, exceptions."""
from shared.domain.entities import Entity, AggregateRoot
from shared.domain.value_objects import ValueObject, Money, Currency, Timezone, Email, PhoneNumber
from shared.domain.enums import (
    Status, Priority, TaskStatus, ProjectStatus, TransactionType,
    AccountType, GoalStatus, HabitStatus, NotificationType,
    RecurrenceFrequency, DependencyType, EventType, AvailabilityType
)
from shared.domain.exceptions import (
    DomainError, ValidationError, NotFoundError, ConflictError,
    PermissionError, BusinessRuleError, ConcurrencyError
)

__all__ = [
    "Entity", "AggregateRoot",
    "ValueObject", "Money", "Currency", "Timezone", "Email", "PhoneNumber",
    "Status", "Priority", "TaskStatus", "ProjectStatus", "TransactionType",
    "AccountType", "GoalStatus", "HabitStatus", "NotificationType",
    "RecurrenceFrequency", "DependencyType", "EventType", "AvailabilityType",
    "DomainError", "ValidationError", "NotFoundError", "ConflictError",
    "PermissionError", "BusinessRuleError", "ConcurrencyError",
]
