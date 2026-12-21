"""
Transactional outbox pattern for reliable event publishing.
"""
from __future__ import annotations
import json
import uuid
from dataclasses import dataclass, asdict
from datetime import datetime, timedelta
from typing import Any
from django.db import models, transaction
from django.conf import settings
from django.utils import timezone
from shared.domain.entities import DomainEvent
from shared.database.models import BaseModel


class OutboxEvent(BaseModel):
    """Outbox event model for transactional event publishing."""
    id = models.UUIDField(primary_key=True, default=uuid.uuid4, editable=False)
    event_type = models.CharField(max_length=200, db_index=True)
    event_data = models.JSONField()
    aggregate_type = models.CharField(max_length=100, blank=True)
    aggregate_id = models.UUIDField(db_index=True, null=True, blank=True)
    correlation_id = models.UUIDField(db_index=True, null=True, blank=True)
    causation_id = models.UUIDField(null=True, blank=True)
    status = models.CharField(
        max_length=20,
        choices=[
            ("pending", "Pending"),
            ("published", "Published"),
            ("failed", "Failed"),
        ],
        default="pending",
        db_index=True,
    )
    retry_count = models.IntegerField(default=0)
    max_retries = models.IntegerField(default=5)
    last_error = models.TextField(blank=True)
    published_at = models.DateTimeField(null=True, blank=True)
    created_at = models.DateTimeField(auto_now_add=True, db_index=True)

    class Meta:
        ordering = ["created_at"]
        indexes = [
            models.Index(fields=["status", "created_at"]),
            models.Index(fields=["aggregate_type", "aggregate_id"]),
        ]

    def __str__(self):
        return f"{self.event_type} ({self.status})"

    def mark_published(self) -> None:
        self.status = "published"
        self.published_at = timezone.now()
        self.save(update_fields=["status", "published_at", "updated_at"])

    def mark_failed(self, error: str) -> None:
        self.retry_count += 1
        self.last_error = error
        if self.retry_count >= self.max_retries:
            self.status = "failed"
        self.save(update_fields=["retry_count", "last_error", "status", "updated_at"])

    def to_domain_event(self) -> DomainEvent:
        """Convert outbox event back to domain event."""
        # This is a simplified version - in practice you'd have a registry
        event_class = DOMAIN_EVENT_REGISTRY.get(self.event_type)
        if event_class:
            return event_class(**self.event_data)
        return DomainEvent(**self.event_data)


# Registry for domain event classes
DOMAIN_EVENT_REGISTRY: dict[str, type[DomainEvent]] = {}


def register_domain_event(event_class: type[DomainEvent]) -> None:
    """Register a domain event class for outbox deserialization."""
    DOMAIN_EVENT_REGISTRY[event_class.__name__] = event_class


def serialize_event(event: DomainEvent) -> dict:
    """Serialize domain event to JSON-serializable dict."""
    data = {}
    for field_name in event.__dataclass_fields__:
        value = getattr(event, field_name)
        if isinstance(value, uuid.UUID):
            data[field_name] = str(value)
        elif isinstance(value, datetime):
            data[field_name] = value.isoformat()
        else:
            data[field_name] = value
    return data


class OutboxProcessor:
    """Process outbox events and publish them."""

    def __init__(self, batch_size: int = 100):
        self.batch_size = batch_size

    def process_pending(self) -> int:
        """Process pending outbox events."""
        from shared.events.bus import event_bus

        pending = OutboxEvent.objects.filter(
            status="pending",
            retry_count__lt=models.F("max_retries"),
        ).order_by("created_at")[:self.batch_size]

        processed = 0
        for outbox_event in pending:
            try:
                domain_event = outbox_event.to_domain_event()
                event_bus.publish(domain_event)
                outbox_event.mark_published()
                processed += 1
            except Exception as e:
                outbox_event.mark_failed(str(e))
                # Log error but continue processing

        return processed

    def retry_failed(self, max_age_hours: int = 24) -> int:
        """Retry failed events that are not too old."""
        cutoff = timezone.now() - timedelta(hours=max_age_hours)
        failed = OutboxEvent.objects.filter(
            status="failed",
            created_at__gte=cutoff,
            retry_count__lt=models.F("max_retries"),
        )

        retried = 0
        for event in failed:
            event.status = "pending"
            event.save(update_fields=["status", "updated_at"])
            retried += 1

        return retried


def save_event_to_outbox(
    event: DomainEvent,
    aggregate_type: str = "",
    aggregate_id: uuid.UUID | None = None,
    correlation_id: uuid.UUID | None = None,
    causation_id: uuid.UUID | None = None,
    max_retries: int = 5,
) -> OutboxEvent:
    """Save a domain event to the outbox within the current transaction."""
    outbox_event = OutboxEvent(
        event_type=type(event).__name__,
        event_data=serialize_event(event),
        aggregate_type=aggregate_type,
        aggregate_id=aggregate_id,
        correlation_id=correlation_id,
        causation_id=causation_id,
        max_retries=max_retries,
    )
    outbox_event.save()
    return outbox_event


def publish_domain_events(entity) -> None:
    """Publish all domain events from an entity to the outbox."""
    events = entity.domain_events
    if not events:
        return

    for event in events:
        save_event_to_outbox(
            event,
            aggregate_type=entity.__class__.__name__,
            aggregate_id=entity.id,
        )
    entity.clear_domain_events()
