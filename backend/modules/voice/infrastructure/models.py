"""Voice infrastructure models (BR-09)."""
from django.db import models

from shared.database.models import BaseModel


class Transcription(BaseModel):
    """An uploaded audio file and its transcription state.

    Pipeline boundary: upload stores the audio and creates this row.
    With no STT provider configured (``VOICE_STT_PROVIDER`` unset /
    ``none``) the row stays ``pending`` with ``status_reason``
    explaining why; a provider integration later flips it to
    ``processing`` -> ``completed`` (``text`` filled) or ``failed``.
    """

    class Status(models.TextChoices):
        PENDING = "pending", "Pending"
        PROCESSING = "processing", "Processing"
        COMPLETED = "completed", "Completed"
        FAILED = "failed", "Failed"

    filename = models.CharField(max_length=255)
    content_type = models.CharField(max_length=150, blank=True)
    size = models.PositiveBigIntegerField(default=0)
    duration_seconds = models.PositiveIntegerField(null=True, blank=True)
    language = models.CharField(max_length=10, blank=True)
    storage_key = models.CharField(max_length=600)
    storage_backend = models.CharField(
        max_length=10,
        choices=[("s3", "S3/MinIO"), ("local", "Local filesystem")],
        default="local",
    )
    status = models.CharField(
        max_length=20, choices=Status.choices,
        default=Status.PENDING, db_index=True,
    )
    status_reason = models.TextField(blank=True)
    text = models.TextField(blank=True)
    provider = models.CharField(max_length=50, blank=True)
    # Phase 5 (64): the entity this transcription created, linked both
    # by FK and by a relations.Link (transcription -mentions-> entity)
    # so backlinks/graph see it. ``interpreted`` keeps the parsed
    # intent that produced it.
    created_note = models.ForeignKey(
        "notes.Note", on_delete=models.SET_NULL, null=True, blank=True,
        related_name="voice_transcriptions")
    created_task = models.ForeignKey(
        "planner.Task", on_delete=models.SET_NULL, null=True, blank=True,
        related_name="voice_transcriptions")
    interpreted = models.JSONField(default=dict, blank=True)
    linked_at = models.DateTimeField(null=True, blank=True)

    class Meta:
        db_table = "voice_transcriptions"
        ordering = ["-created_at"]
        indexes = [models.Index(fields=["owner", "status", "created_at"])]

    def __str__(self):
        return f"{self.filename} ({self.status})"
