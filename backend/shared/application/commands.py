"""
Command pattern for write operations.
"""
from __future__ import annotations
from abc import ABC, abstractmethod
from typing import Generic, TypeVar
import uuid
from datetime import datetime
from django.utils import timezone

T = TypeVar("T")
R = TypeVar("R")


class Command(Generic[T]):
    """Base command with metadata."""

    def __init__(
        self,
        command_id: uuid.UUID | None = None,
        issued_at: datetime | None = None,
        idempotency_key: str | None = None,
        actor_id: uuid.UUID | None = None,
        correlation_id: uuid.UUID | None = None,
    ):
        self.command_id = command_id or uuid.uuid4()
        self.issued_at = issued_at or timezone.now()
        self.idempotency_key = idempotency_key or str(self.command_id)
        self.actor_id = actor_id
        self.correlation_id = correlation_id


class CommandHandler(ABC, Generic[T, R]):
    """Base command handler."""

    @abstractmethod
    def handle(self, command: T) -> R:
        """Execute the command."""
        pass


class CommandBus:
    """Simple command bus for dispatching commands to handlers."""

    def __init__(self):
        self._handlers: dict[type, CommandHandler] = {}

    def register(self, command_type: type[T], handler: CommandHandler[T, R]) -> None:
        self._handlers[command_type] = handler

    def dispatch(self, command: T) -> R:
        handler = self._handlers.get(type(command))
        if not handler:
            raise ValueError(f"No handler registered for {type(command).__name__}")
        return handler.handle(command)


# Global command bus instance
command_bus = CommandBus()
