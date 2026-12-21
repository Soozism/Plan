"""
Pagination utilities for Personal OS.
"""
from __future__ import annotations
from dataclasses import dataclass
from typing import Generic, TypeVar, Sequence
from django.db.models import QuerySet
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
    total_pages = (total + params.page_size - 1) // params.page_size
    return {
        "items": items,
        "total": total,
        "page": params.page,
        "page_size": params.page_size,
        "total_pages": total_pages,
        "has_next": params.page < total_pages,
        "has_previous": params.page > 1,
    }
