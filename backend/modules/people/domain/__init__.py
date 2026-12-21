"""People domain package."""
from modules.people.domain.entities import Contact, ContactGroup, ContactEvent, AvailabilityRule, Interaction
from modules.people.domain.enums import RelationshipType, AvailabilityType, ContactEventType, InteractionType
from modules.people.domain.exceptions import (
    ContactNotFoundError,
    ContactGroupNotFoundError,
    AvailabilityConflictError,
    ContactEventNotFoundError,
    InteractionNotFoundError,
)

__all__ = [
    "Contact",
    "ContactGroup",
    "ContactEvent",
    "AvailabilityRule",
    "Interaction",
    "RelationshipType",
    "AvailabilityType",
    "ContactEventType",
    "InteractionType",
    "ContactNotFoundError",
    "ContactGroupNotFoundError",
    "AvailabilityConflictError",
    "ContactEventNotFoundError",
    "InteractionNotFoundError",
]