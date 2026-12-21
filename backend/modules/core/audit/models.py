"""
Audit log models.
"""
import uuid
from django.db import models
from django.conf import settings
from shared.database.models import UUIDModel, TimestampedModel


class AuditLog(UUIDModel, TimestampedModel):
    """Audit log for important operations."""
    actor = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name="core_audit_logs",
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
        db_table = "core_audit_logs"
        ordering = ["-created_at"]
        indexes = [
            models.Index(fields=["entity_type", "entity_id"]),
            models.Index(fields=["actor", "created_at"]),
            models.Index(fields=["action", "created_at"]),
        ]

    def __str__(self):
        return f"{self.action} - {self.entity_type}:{self.entity_id}"


class AuditLogManager:
    """Manager for creating audit logs."""

    @staticmethod
    def log(
        action: str,
        entity_type: str,
        entity_id: uuid.UUID,
        entity_repr: str = "",
        changes: dict | None = None,
        metadata: dict | None = None,
        actor=None,
        request=None,
    ) -> AuditLog:
        """Create an audit log entry."""
        ip_address = None
        user_agent = ""
        request_id = None

        if request:
            ip_address = request.META.get("REMOTE_ADDR")
            user_agent = request.META.get("HTTP_USER_AGENT", "")
            request_id = getattr(request, "request_id", None)

        return AuditLog.objects.create(
            actor=actor,
            action=action,
            entity_type=entity_type,
            entity_id=entity_id,
            entity_repr=entity_repr,
            changes=changes or {},
            metadata=metadata or {},
            ip_address=ip_address,
            user_agent=user_agent,
            request_id=request_id,
        )
