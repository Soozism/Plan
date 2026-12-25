"""
Base database models for Personal OS.
"""
from __future__ import annotations
import uuid
from django.db import models
from django.conf import settings
from django.utils import timezone
from django.utils.translation import gettext_lazy as _
from pgvector.django import VectorField


class UUIDModel(models.Model):
    """Abstract model with UUID primary key."""
    id = models.UUIDField(primary_key=True, default=uuid.uuid4, editable=False)

    class Meta:
        abstract = True


class TimestampedModel(models.Model):
    """Abstract model with created/updated timestamps."""
    created_at = models.DateTimeField(auto_now_add=True, db_index=True)
    updated_at = models.DateTimeField(auto_now=True)

    class Meta:
        abstract = True


class SoftDeleteModel(models.Model):
    """Abstract model with soft delete support."""
    deleted_at = models.DateTimeField(null=True, blank=True, db_index=True)
    is_deleted = models.BooleanField(default=False, db_index=True)

    class Meta:
        abstract = True

    def delete(self, using=None, keep_parents=False):
        """Soft delete - mark as deleted instead of removing."""
        self.deleted_at = timezone.now()
        self.is_deleted = True
        self.save(update_fields=["deleted_at", "is_deleted", "updated_at"])

    def hard_delete(self):
        """Actually delete from database."""
        super().delete()

    def restore(self):
        """Restore soft-deleted object."""
        self.deleted_at = None
        self.is_deleted = False
        self.save(update_fields=["deleted_at", "is_deleted", "updated_at"])


class OwnedModel(models.Model):
    """Abstract model with owner (user) reference."""
    owner = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name="%(class)s_set",
        db_index=True,
    )

    class Meta:
        abstract = True


class OwnerQuerySet(models.QuerySet):
    """QuerySet for owned, soft-deletable models."""

    def for_owner(self, owner):
        """Rows belonging to ``owner`` that have not been soft-deleted."""
        return self.filter(owner=owner, is_deleted=False)


class BaseModel(UUIDModel, TimestampedModel, SoftDeleteModel, OwnedModel):
    """Base model combining all common fields."""

    objects = OwnerQuerySet.as_manager()

    class Meta:
        abstract = True
        ordering = ["-created_at"]
        indexes = [
            models.Index(fields=["owner", "created_at"]),
            models.Index(fields=["owner", "is_deleted"]),
        ]


class Tag(UUIDModel, TimestampedModel):
    """Tag model for categorizing entities."""
    owner = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name="tags",
    )
    name = models.CharField(max_length=100)
    color = models.CharField(max_length=7, default="#6366f1")
    description = models.TextField(blank=True)

    class Meta:
        unique_together = [["owner", "name"]]
        ordering = ["name"]
        indexes = [
            models.Index(fields=["owner", "name"]),
        ]

    def __str__(self):
        return self.name


class Category(UUIDModel, TimestampedModel):
    """Category model for hierarchical categorization."""
    owner = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name="categories",
    )
    parent = models.ForeignKey(
        "self",
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name="children",
    )
    name = models.CharField(max_length=100)
    description = models.TextField(blank=True)
    color = models.CharField(max_length=7, default="#6366f1")
    icon = models.CharField(max_length=50, blank=True)
    is_active = models.BooleanField(default=True)
    sort_order = models.IntegerField(default=0)

    class Meta:
        unique_together = [["owner", "parent", "name"]]
        ordering = ["sort_order", "name"]
        indexes = [
            models.Index(fields=["owner", "parent", "is_active"]),
        ]
        verbose_name_plural = "Categories"

    def __str__(self):
        return self.name

    def get_ancestors(self):
        ancestors = []
        seen = {self.pk}
        current = self.parent
        # Guard against pre-existing cycles in the data: never loop forever.
        while current and current.pk not in seen:
            seen.add(current.pk)
            ancestors.append(current)
            current = current.parent
        return ancestors

    def get_descendants(self, _seen=None):
        if _seen is None:
            _seen = {self.pk}
        descendants = []
        for child in self.children.all():
            if child.pk in _seen:
                continue
            _seen.add(child.pk)
            descendants.append(child)
            descendants.extend(child.get_descendants(_seen))
        return descendants


class TaggedModel(models.Model):
    """Mixin for taggable models."""
    tags = models.ManyToManyField(Tag, related_name="%(class)s_tags", blank=True)

    class Meta:
        abstract = True


class CategorizedModel(models.Model):
    """Mixin for categorized models."""
    category = models.ForeignKey(
        Category,
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name="%(class)s_category",
    )

    class Meta:
        abstract = True


class Attachment(UUIDModel, TimestampedModel):
    """File attachment model."""
    owner = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name="attachments",
    )
    file = models.FileField(upload_to="attachments/%Y/%m/")
    filename = models.CharField(max_length=255)
    mime_type = models.CharField(max_length=100)
    size = models.PositiveIntegerField()
    checksum = models.CharField(max_length=64, blank=True)
    description = models.TextField(blank=True)

    class Meta:
        ordering = ["-created_at"]
        indexes = [
            models.Index(fields=["owner", "created_at"]),
        ]

    def __str__(self):
        return self.filename


class AuditLog(UUIDModel):
    """Audit log for important operations."""
    actor = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name="audit_logs",
    )
    action = models.CharField(max_length=100, db_index=True)
    entity_type = models.CharField(max_length=100, db_index=True)
    entity_id = models.UUIDField(db_index=True)
    entity_repr = models.CharField(max_length=500, blank=True)
    changes = models.JSONField(default=dict, blank=True)
    metadata = models.JSONField(default=dict, blank=True)
    ip_address = models.GenericIPAddressField(null=True, blank=True)
    user_agent = models.TextField(blank=True)
    request_id = models.UUIDField(null=True, blank=True, db_index=True)
    created_at = models.DateTimeField(auto_now_add=True, db_index=True)

    class Meta:
        ordering = ["-created_at"]
        indexes = [
            models.Index(fields=["entity_type", "entity_id"]),
            models.Index(fields=["actor", "created_at"]),
            models.Index(fields=["action", "created_at"]),
        ]

    def __str__(self):
        return f"{self.action} - {self.entity_type}:{self.entity_id}"


class IdempotencyRecord(UUIDModel, TimestampedModel):
    """Idempotency key storage for duplicate request detection."""
    key = models.CharField(max_length=255, unique=True, db_index=True)
    request_hash = models.CharField(max_length=64)
    response_data = models.JSONField(default=dict, blank=True)
    response_status = models.IntegerField()
    expires_at = models.DateTimeField(db_index=True)

    class Meta:
        ordering = ["-created_at"]
        indexes = [
            models.Index(fields=["expires_at"]),
        ]

    def is_expired(self) -> bool:
        return timezone.now() >= self.expires_at
