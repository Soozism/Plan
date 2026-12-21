"""
Custom model managers for Personal OS.
"""
from django.db import models
from django.utils import timezone


class SoftDeleteManager(models.Manager):
    """Manager that excludes soft-deleted objects by default."""

    def get_queryset(self):
        return super().get_queryset().filter(is_deleted=False)

    def all_with_deleted(self):
        """Include soft-deleted objects."""
        return super().get_queryset()

    def deleted_only(self):
        """Only soft-deleted objects."""
        return super().get_queryset().filter(is_deleted=True)


class OwnedManager(models.Manager):
    """Manager that filters by owner."""

    def for_owner(self, owner):
        return self.get_queryset().filter(owner=owner)

    def for_owner_or_none(self, owner):
        if owner is None:
            return self.none()
        return self.for_owner(owner)


class OwnedSoftDeleteManager(SoftDeleteManager, OwnedManager):
    """Manager combining soft delete and owner filtering."""

    def for_owner(self, owner):
        return super().get_queryset().filter(owner=owner, is_deleted=False)


class TimestampedManager(models.Manager):
    """Manager with timestamp helpers."""

    def created_after(self, dt):
        return self.get_queryset().filter(created_at__gt=dt)

    def created_before(self, dt):
        return self.get_queryset().filter(created_at__lt=dt)

    def updated_after(self, dt):
        return self.get_queryset().filter(updated_at__gt=dt)


class BaseManager(OwnedSoftDeleteManager, TimestampedManager):
    """Base manager combining all features."""

    pass
