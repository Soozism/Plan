"""
Base repository pattern for Personal OS.
"""
from __future__ import annotations
import uuid
from abc import ABC, abstractmethod
from typing import Generic, TypeVar, Sequence
from django.core.exceptions import ValidationError as DjangoValidationError
from django.db import models
from django.db.models import QuerySet, Q
from shared.database.models import BaseModel
from shared.domain.exceptions import NotFoundError
from shared.pagination import PaginationParams, paginate_queryset, build_paginated_response

T = TypeVar("T", bound=BaseModel)


class BaseRepository(ABC, Generic[T]):
    """Base repository with common CRUD operations."""

    model: type[T]

    def get_queryset(self, include_deleted: bool = False) -> QuerySet[T]:
        """Get base queryset."""
        if include_deleted:
            # Try to use all_objects manager, fallback to objects
            manager = getattr(self.model, 'all_objects', self.model.objects)
            return manager.all()
        # Filter out soft-deleted items by default
        return self.model.objects.filter(is_deleted=False)

    def for_owner(self, owner, include_deleted: bool = False) -> QuerySet[T]:
        """Filter queryset by owner."""
        qs = self.get_queryset(include_deleted)
        return qs.filter(owner=owner)

    def get_by_id(self, id: str | uuid.UUID, owner=None, include_deleted: bool = False) -> T:
        """Get entity by ID with ownership check."""
        qs = self.get_queryset(include_deleted)
        if owner:
            qs = qs.filter(owner=owner)
        try:
            return qs.get(id=id)
        except (self.model.DoesNotExist, DjangoValidationError, ValueError):
            # A malformed UUID is "not found", not a 500.
            raise NotFoundError(f"{self.model.__name__} not found", entity_id=str(id))

    def get_by_id_or_none(self, id: str | uuid.UUID, owner=None, include_deleted: bool = False) -> T | None:
        """Get entity by ID or return None."""
        qs = self.get_queryset(include_deleted)
        if owner:
            qs = qs.filter(owner=owner)
        try:
            return qs.filter(id=id).first()
        except (DjangoValidationError, ValueError):
            return None

    def exists(self, id: str | uuid.UUID, owner=None) -> bool:
        """Check if entity exists."""
        qs = self.get_queryset()
        if owner:
            qs = qs.filter(owner=owner)
        try:
            return qs.filter(id=id).exists()
        except (DjangoValidationError, ValueError):
            return False

    def create(self, entity=None, **kwargs) -> T:
        """Create new entity from kwargs or entity object."""
        if entity is not None and not kwargs:
            # Convert entity to dict if it's a model instance
            if hasattr(entity, '_meta'):
                # Already a model instance - just save it
                entity.save()
                return entity
            # For domain entities, extract attributes
            data = {}
            for field in self.model._meta.fields:
                field_name = field.name
                # Handle owner_id -> owner conversion
                if field_name == "owner" and hasattr(entity, "owner_id"):
                    from django.contrib.auth import get_user_model
                    User = get_user_model()
                    data[field_name] = User.objects.get(id=entity.owner_id)
                # Handle FK fields: model has 'field' (FK), domain entity has 'field_id'
                elif field.is_relation and field.many_to_one and hasattr(entity, f"{field_name}_id"):
                    fk_value = getattr(entity, f"{field_name}_id")
                    if fk_value:
                        # Fetch the related object
                        related_model = field.related_model
                        data[field_name] = related_model.objects.get(id=fk_value)
                # Handle Timezone value object -> string conversion
                elif hasattr(entity, field_name):
                    value = getattr(entity, field_name)
                    # Convert Enum to value for CharField (check before Timezone)
                    if hasattr(value, 'value') and isinstance(field, models.CharField):
                        data[field_name] = value.value
                    # Convert Timezone object to string for CharField
                    elif hasattr(value, 'name') and isinstance(field, models.CharField):
                        data[field_name] = value.name
                    else:
                        data[field_name] = value
            return self.model.objects.create(**data)
        return self.model.objects.create(**kwargs)

    def bulk_create(self, entities: list[T], batch_size: int = 100) -> list[T]:
        """Bulk create entities."""
        return self.model.objects.bulk_create(entities, batch_size=batch_size)

    def update(self, entity: T, **kwargs) -> T:
        """Update entity fields."""
        for key, value in kwargs.items():
            setattr(entity, key, value)
        entity.save()
        return entity

    def delete(self, entity: T, hard: bool = False) -> None:
        """Delete entity (soft by default)."""
        if hard:
            entity.hard_delete()
        else:
            entity.delete()

    def list(
        self,
        owner,
        params: PaginationParams | None = None,
        filters: dict | None = None,
        ordering: list[str] | None = None,
        search: str | None = None,
        search_fields: list[str] | None = None,
    ) -> tuple[Sequence[T], int]:
        """List entities with pagination, filtering, and search."""
        qs = self.for_owner(owner)

        # Apply filters
        if filters:
            qs = qs.filter(**filters)

        # Apply search
        if search and search_fields:
            q_objects = Q()
            for field in search_fields:
                q_objects |= Q(**{f"{field}__icontains": search})
            qs = qs.filter(q_objects)

        # Apply ordering
        if ordering:
            qs = qs.order_by(*ordering)

        # Paginate
        if params:
            items, total = paginate_queryset(qs, params)
            return items, total

        return list(qs), qs.count()

    def paginate(self, queryset: QuerySet[T], params: PaginationParams) -> tuple[Sequence[T], int]:
        """Paginate an already-built queryset.

        Services build their own filtered/ordered queryset and call
        ``repo.paginate(qs, params)``; this is the shared implementation
        (people/projects list endpoints 500'd without it).
        """
        return paginate_queryset(queryset, params)

    def paginated_list(
        self,
        owner,
        params: PaginationParams | None = None,
        filters: dict | None = None,
        ordering: list[str] | None = None,
        search: str | None = None,
        search_fields: list[str] | None = None,
    ) -> dict:
        """List entities with paginated response format."""
        if params is None:
            params = PaginationParams()
        items, total = self.list(owner, params, filters, ordering, search, search_fields)
        return build_paginated_response(items, total, params)

    def count(self, owner, filters: dict | None = None) -> int:
        """Count entities for owner."""
        qs = self.for_owner(owner)
        if filters:
            qs = qs.filter(**filters)
        return qs.count()

    def filter_by_tags(self, owner, tag_ids: list[uuid.UUID]) -> QuerySet[T]:
        """Filter entities by tags."""
        return self.for_owner(owner).filter(tags__id__in=tag_ids).distinct()

    def filter_by_category(self, owner, category_id: uuid.UUID) -> QuerySet[T]:
        """Filter entities by category."""
        return self.for_owner(owner).filter(category_id=category_id)
