"""Attachments infrastructure models."""
from django.db import models

from shared.database.models import BaseModel


class Attachment(BaseModel):
    """An uploaded file owned by a user, optionally linked to an entity.

    The entity reference is intentionally loose (``entity_type`` +
    ``entity_id``) so any module (task, note, project, contact, ...)
    can attach files without a schema change per module. Ownership of
    the referenced entity is the caller's concern; the attachment
    itself is always owner-scoped.
    """

    filename = models.CharField(max_length=255)
    content_type = models.CharField(max_length=150, blank=True)
    size = models.PositiveBigIntegerField(default=0)
    checksum_sha256 = models.CharField(max_length=64, blank=True)
    storage_key = models.CharField(max_length=600)
    storage_backend = models.CharField(
        max_length=10,
        choices=[("s3", "S3/MinIO"), ("local", "Local filesystem")],
        default="local",
    )
    entity_type = models.CharField(max_length=50, blank=True, db_index=True)
    entity_id = models.UUIDField(null=True, blank=True, db_index=True)
    description = models.TextField(blank=True)

    class Meta:
        db_table = "attachments_attachments"
        ordering = ["-created_at"]
        indexes = [
            models.Index(fields=["owner", "entity_type", "entity_id"]),
            models.Index(fields=["owner", "created_at"]),
        ]

    def __str__(self):
        return self.filename
