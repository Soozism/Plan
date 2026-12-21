"""Shared utilities for Personal OS."""
default_app_config = "shared.apps.SharedConfig"

# Lazy imports
def __getattr__(name):
    if name in ("Entity", "AggregateRoot"):
        from shared.domain.entities import Entity, AggregateRoot
        globals().update({"Entity": Entity, "AggregateRoot": AggregateRoot})
        return globals()[name]
    if name in ("ValueObject", "Money", "Currency", "Timezone", "Email", "PhoneNumber"):
        from shared.domain.value_objects import ValueObject, Money, Currency, Timezone, Email, PhoneNumber
        globals().update({"ValueObject": ValueObject, "Money": Money, "Currency": Currency, "Timezone": Timezone, "Email": Email, "PhoneNumber": PhoneNumber})
        return globals()[name]
    if name in ("Status", "Priority", "TaskStatus", "ProjectStatus", "TransactionType",
                "AccountType", "GoalStatus", "HabitStatus", "NotificationType",
                "RecurrenceFrequency", "DependencyType", "EventType", "AvailabilityType"):
        from shared.domain.enums import (
            Status, Priority, TaskStatus, ProjectStatus, TransactionType,
            AccountType, GoalStatus, HabitStatus, NotificationType,
            RecurrenceFrequency, DependencyType, EventType, AvailabilityType
        )
        globals().update({
            "Status": Status, "Priority": Priority, "TaskStatus": TaskStatus,
            "ProjectStatus": ProjectStatus, "TransactionType": TransactionType,
            "AccountType": AccountType, "GoalStatus": GoalStatus,
            "HabitStatus": HabitStatus, "NotificationType": NotificationType,
            "RecurrenceFrequency": RecurrenceFrequency, "DependencyType": DependencyType,
            "EventType": EventType, "AvailabilityType": AvailabilityType,
        })
        return globals()[name]
    if name in ("DomainError", "ValidationError", "NotFoundError", "ConflictError",
                "PermissionError", "BusinessRuleError", "ConcurrencyError"):
        from shared.domain.exceptions import (
            DomainError, ValidationError, NotFoundError, ConflictError,
            PermissionError, BusinessRuleError, ConcurrencyError
        )
        globals().update({
            "DomainError": DomainError, "ValidationError": ValidationError,
            "NotFoundError": NotFoundError, "ConflictError": ConflictError,
            "PermissionError": PermissionError, "BusinessRuleError": BusinessRuleError,
            "ConcurrencyError": ConcurrencyError,
        })
        return globals()[name]
    raise AttributeError(f"module 'shared' has no attribute '{name}'")
