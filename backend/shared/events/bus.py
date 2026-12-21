"""
Event bus for domain events.
"""
from __future__ import annotations
from abc import ABC, abstractmethod
from collections import defaultdict
from dataclasses import dataclass, field
from typing import Callable, Any
import uuid
import logging
from shared.domain.entities import DomainEvent

logger = logging.getLogger(__name__)

EventHandler = Callable[[DomainEvent], Any]


@dataclass
class EventSubscription:
    """Event subscription with handler and filter."""
    handler: EventHandler
    event_types: list[type[DomainEvent]] | None = None  # None = all events
    filter_func: Callable[[DomainEvent], bool] | None = None


class EventBus:
    """In-memory event bus with subscription support."""

    def __init__(self):
        self._subscriptions: list[EventSubscription] = []
        self._type_subscriptions: dict[type, list[EventSubscription]] = defaultdict(list)

    def subscribe(
        self,
        handler: EventHandler,
        event_types: list[type[DomainEvent]] | None = None,
        filter_func: Callable[[DomainEvent], bool] | None = None,
    ) -> None:
        """Subscribe to events."""
        subscription = EventSubscription(handler, event_types, filter_func)
        self._subscriptions.append(subscription)
        if event_types:
            for event_type in event_types:
                self._type_subscriptions[event_type].append(subscription)
        else:
            # Subscribe to all events - use a special key
            self._type_subscriptions[DomainEvent].append(subscription)

    def unsubscribe(self, handler: EventHandler) -> None:
        """Unsubscribe handler."""
        self._subscriptions = [s for s in self._subscriptions if s.handler != handler]
        for subs in self._type_subscriptions.values():
            subs[:] = [s for s in subs if s.handler != handler]

    def publish(self, event: DomainEvent) -> None:
        """Publish event to all matching subscribers."""
        # Get subscribers for this event type
        subscribers = self._type_subscriptions.get(type(event), [])
        # Also get subscribers for all events
        subscribers.extend(self._type_subscriptions.get(DomainEvent, []))

        for subscription in subscribers:
            try:
                # Apply filter if provided
                if subscription.filter_func and not subscription.filter_func(event):
                    continue
                subscription.handler(event)
            except Exception as e:
                logger.exception(f"Error in event handler {subscription.handler}: {e}")
                # Don't fail the publish - log and continue

    def publish_batch(self, events: list[DomainEvent]) -> None:
        """Publish multiple events."""
        for event in events:
            self.publish(event)


# Global event bus instance
event_bus = EventBus()
