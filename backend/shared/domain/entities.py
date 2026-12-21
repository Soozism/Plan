"""
Base domain entities for Personal OS.
"""
from __future__ import annotations
import uuid
from abc import ABC, abstractmethod
from dataclasses import dataclass, field
from datetime import datetime
from typing import Any, Generic, TypeVar
from django.utils import timezone


T = TypeVar("T", bound="Entity")


class DomainEvent:
    """Base domain event."""

    def __init__(
        self,
        event_id: uuid.UUID | None = None,
        occurred_at: datetime | None = None,
        event_type: str = "",
    ):
        self.event_id = event_id or uuid.uuid4()
        self.occurred_at = occurred_at or timezone.now()
        self.event_type = event_type or self.__class__.__name__


class ValueObject(ABC):
    """Base value object - immutable, compared by value."""
    def __eq__(self, other: object) -> bool:
        if not isinstance(other, self.__class__):
            return False
        return self.__dict__ == other.__dict__

    def __hash__(self) -> int:
        return hash(tuple(sorted(self.__dict__.items())))


class Entity(ABC):
    """Base entity with identity."""

    def __init__(self, id: uuid.UUID | None = None):
        self._id = id or uuid.uuid4()
        self._domain_events: list[DomainEvent] = []
        self.created_at: datetime = timezone.now()
        self.updated_at: datetime = timezone.now()

    @property
    def id(self) -> uuid.UUID:
        return self._id

    @property
    def domain_events(self) -> list[DomainEvent]:
        return self._domain_events.copy()

    def add_domain_event(self, event: DomainEvent) -> None:
        self._domain_events.append(event)

    def clear_domain_events(self) -> None:
        self._domain_events.clear()

    def __eq__(self, other: object) -> bool:
        if not isinstance(other, Entity):
            return False
        return self.id == other.id

    def __hash__(self) -> int:
        return hash(self.id)

    def __repr__(self) -> str:
        return f"{self.__class__.__name__}(id={self.id})"


class AggregateRoot(Entity):
    """Aggregate root - consistency boundary."""

    def __init__(self, id: uuid.UUID | None = None):
        super().__init__(id)
        self._version = 0

    @property
    def version(self) -> int:
        return self._version

    def increment_version(self) -> None:
        self._version += 1

    def apply_event(self, event: DomainEvent) -> None:
        """Apply event for event sourcing (optional)."""
        self.add_domain_event(event)
        self.increment_version()
