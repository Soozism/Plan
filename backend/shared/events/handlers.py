"""
Event handler decorators and base classes.
"""
from __future__ import annotations
from abc import ABC, abstractmethod
from functools import wraps
from typing import Callable, Any
from shared.domain.entities import DomainEvent
from shared.events.bus import event_bus, EventHandler


class EventHandler(ABC):
    """Base event handler class."""

    @abstractmethod
    def handle(self, event: DomainEvent) -> None:
        """Handle the event."""
        pass


def event_handler(
    event_types: list[type[DomainEvent]] | None = None,
    filter_func: Callable[[DomainEvent], bool] | None = None,
):
    """Decorator to register a function as an event handler."""
    def decorator(func: Callable[[DomainEvent], Any]) -> Callable[[DomainEvent], Any]:
        @wraps(func)
        def wrapper(event: DomainEvent) -> Any:
            return func(event)
        event_bus.subscribe(wrapper, event_types, filter_func)
        return wrapper
    return decorator


class CompositeEventHandler(EventHandler):
    """Handler that delegates to multiple handlers."""

    def __init__(self, handlers: list[EventHandler]):
        self.handlers = handlers

    def handle(self, event: DomainEvent) -> None:
        for handler in self.handlers:
            handler.handle(event)


def register_handlers(*handlers: EventHandler) -> None:
    """Register multiple handler instances."""
    for handler in handlers:
        event_bus.subscribe(handler.handle)
