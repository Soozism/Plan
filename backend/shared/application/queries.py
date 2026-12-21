"""
Query pattern for read operations.
"""
from __future__ import annotations
from abc import ABC, abstractmethod
from typing import Generic, TypeVar
import uuid
from datetime import datetime
from django.utils import timezone

T = TypeVar("T")
R = TypeVar("R")


class Query(Generic[T]):
    """Base query with metadata."""

    def __init__(
        self,
        query_id: uuid.UUID | None = None,
        issued_at: datetime | None = None,
        actor_id: uuid.UUID | None = None,
    ):
        self.query_id = query_id or uuid.uuid4()
        self.issued_at = issued_at or timezone.now()
        self.actor_id = actor_id


class QueryHandler(ABC, Generic[T, R]):
    """Base query handler."""

    @abstractmethod
    def handle(self, query: T) -> R:
        """Execute the query."""
        pass


class QueryBus:
    """Simple query bus for dispatching queries to handlers."""

    def __init__(self):
        self._handlers: dict[type, QueryHandler] = {}

    def register(self, query_type: type[T], handler: QueryHandler[T, R]) -> None:
        self._handlers[query_type] = handler

    def dispatch(self, query: T) -> R:
        handler = self._handlers.get(type(query))
        if not handler:
            raise ValueError(f"No handler registered for {type(query).__name__}")
        return handler.handle(query)


# Global query bus instance
query_bus = QueryBus()
