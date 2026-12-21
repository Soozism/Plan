"""
Data Transfer Objects for Personal OS.
"""
from __future__ import annotations
from dataclasses import dataclass, field
from typing import Generic, TypeVar, Any
from datetime import datetime
import uuid
from pydantic import BaseModel, ConfigDict, Field
from shared.domain.value_objects import Money, Currency

T = TypeVar("T")


class BaseDTO(BaseModel):
    """Base DTO with common configuration."""
    model_config = ConfigDict(
        from_attributes=True,
        populate_by_name=True,
        use_enum_values=True,
        arbitrary_types_allowed=True,
        json_encoders={
            uuid.UUID: str,
            datetime: lambda v: v.isoformat(),
            Money: lambda v: {"amount": str(v.amount), "currency": v.currency.code},
            Currency: lambda v: v.code,
        }
    )


@dataclass
class PaginatedResponse(Generic[T]):
    """Paginated response wrapper."""
    items: list[T]
    total: int
    page: int
    page_size: int
    total_pages: int

    @property
    def has_next(self) -> bool:
        return self.page < self.total_pages

    @property
    def has_previous(self) -> bool:
        return self.page > 1

    def to_dict(self) -> dict[str, Any]:
        return {
            "items": [item.model_dump() if hasattr(item, "model_dump") else item for item in self.items],
            "total": self.total,
            "page": self.page,
            "page_size": self.page_size,
            "total_pages": self.total_pages,
            "has_next": self.has_next,
            "has_previous": self.has_previous,
        }


class IdempotencyRequest(BaseModel):
    """Request with idempotency key."""
    idempotency_key: str | None = Field(default=None, description="Idempotency key for duplicate detection")


class ErrorResponse(BaseModel):
    """Standard error response."""
    error: dict[str, Any]

    @classmethod
    def from_exception(cls, exc: Exception, request_id: str | None = None) -> "ErrorResponse":
        from shared.domain.exceptions import DomainError
        if isinstance(exc, DomainError):
            error_data = exc.to_dict()
        else:
            error_data = {
                "code": "INTERNAL_ERROR",
                "message": str(exc),
                "details": {},
            }
        if request_id:
            error_data["request_id"] = request_id
        return cls(error=error_data)
