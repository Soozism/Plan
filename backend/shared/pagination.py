"""
Pagination utilities for Personal OS.
"""
from __future__ import annotations
from dataclasses import dataclass
from typing import Generic, TypeVar, Sequence
from django.db.models import QuerySet
from rest_framework.exceptions import ValidationError
from rest_framework.pagination import PageNumberPagination
from rest_framework.request import Request
from rest_framework.response import Response

T = TypeVar("T")


@dataclass
class PaginationParams:
    """Pagination parameters."""
    page: int = 1
    page_size: int = 20
    max_page_size: int = 100

    def __post_init__(self):
        self.page = max(1, self.page)
        self.page_size = min(max(1, self.page_size), self.max_page_size)

    @property
    def offset(self) -> int:
        return (self.page - 1) * self.page_size

    @property
    def limit(self) -> int:
        return self.page_size


class StandardResultsSetPagination(PageNumberPagination):
    """Standard pagination for API responses."""
    page_size = 20
    page_size_query_param = "page_size"
    max_page_size = 100
    page_query_param = "page"

    def get_paginated_response(self, data: Sequence[T]) -> Response:
        return Response({
            "items": data,
            "total": self.page.paginator.count,
            "page": self.page.number,
            "page_size": self.get_page_size(self.request),
            "total_pages": self.page.paginator.num_pages,
            "has_next": self.page.has_next(),
            "has_previous": self.page.has_previous(),
        })


def paginate_queryset(
    queryset: QuerySet[T],
    params: PaginationParams,
) -> tuple[Sequence[T], int]:
    """Paginate a queryset and return items and total count."""
    total = queryset.count()
    items = list(queryset[params.offset:params.offset + params.limit])
    return items, total


def build_paginated_response(
    items: Sequence[T],
    total: int,
    params: PaginationParams,
) -> dict:
    """Build paginated response dictionary."""
    total_pages = max(1, (total + params.page_size - 1) // params.page_size)
    return {
        "items": items,
        "total": total,
        "page": params.page,
        "page_size": params.page_size,
        "total_pages": total_pages,
        "has_next": params.page < total_pages,
        "has_previous": params.page > 1,
    }


def parse_pagination_params(query_params, default_page_size: int = 20) -> PaginationParams:
    """Parse ``page``/``page_size`` query params.

    Non-integer values are a client error (400), not a 500 from ``int()``.
    Out-of-range values are clamped by :class:`PaginationParams`.
    """
    raw_page = query_params.get("page", 1)
    raw_page_size = query_params.get("page_size", default_page_size)
    try:
        page = int(raw_page)
    except (TypeError, ValueError):
        raise ValidationError({"page": ["A valid integer is required."]})
    try:
        page_size = int(raw_page_size)
    except (TypeError, ValueError):
        raise ValidationError({"page_size": ["A valid integer is required."]})
    return PaginationParams(page=page, page_size=page_size)


def parse_ordering(query_params, allowed_fields, default=None, aliases=None):
    """Validate the ``ordering`` query param against an allowlist.

    Accepts comma-separated terms (DRF convention) and repeated params.
    ``aliases`` maps API field names to model field names (e.g.
    ``{"title": "name"}``). Unknown fields are a client error (400),
    not a ``FieldError`` 500 from ``order_by``.
    """
    aliases = aliases or {}
    if hasattr(query_params, "getlist"):
        raw_values = query_params.getlist("ordering")
    else:
        raw = query_params.get("ordering")
        raw_values = [raw] if raw else []
    terms = []
    for raw in raw_values:
        if not raw:
            continue
        for term in str(raw).split(","):
            term = term.strip()
            if not term:
                continue
            descending = term.startswith("-")
            field = term[1:] if descending else term
            field = aliases.get(field, field)
            if field not in allowed_fields:
                raise ValidationError(
                    {"ordering": [f"Invalid ordering field: {term}"]}
                )
            terms.append(("-" if descending else "") + field)
    return terms or list(default or [])
