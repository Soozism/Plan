"""
Application services base classes.
"""
from __future__ import annotations
from abc import ABC
from typing import Generic, TypeVar
from django.db import transaction
from shared.domain.exceptions import DomainError
from django.utils import timezone

T = TypeVar("T")


class ApplicationService(ABC, Generic[T]):
    """Base application service with common functionality."""

    def __init__(self):
        self._domain_events: list = []

    def _record_event(self, event_type: str, payload: dict) -> None:
        """Record a domain event for publishing."""
        event = {
            "type": event_type,
            "payload": payload,
            "timestamp": timezone.now().isoformat(),
        }
        self._domain_events.append(event)

    def collect_domain_events(self, entity) -> list:
        """Collect and clear domain events from an entity."""
        events = entity.domain_events
        entity.clear_domain_events()
        return events

    def publish_domain_events(self, entity) -> None:
        """Publish domain events from an entity."""
        events = getattr(entity, 'domain_events', [])
        if callable(events):
            events = events()
        for event in events:
            from shared.events import event_bus
            event_bus.publish(event)

    @transaction.atomic
    def execute_in_transaction(self, func, *args, **kwargs):
        """Execute a function within a database transaction."""
        return func(*args, **kwargs)

    def handle_domain_error(self, error: DomainError) -> None:
        """Handle domain errors - can be overridden."""
        raise error


class ReadOnlyService(ApplicationService[T]):
    """Service for read-only operations."""

    @transaction.atomic
    def execute_read_only(self, func, *args, **kwargs):
        """Execute read-only operation."""
        with transaction.atomic():
            transaction.set_rollback(True)
            return func(*args, **kwargs)
