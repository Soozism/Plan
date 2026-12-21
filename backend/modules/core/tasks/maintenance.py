"""
Core maintenance tasks.
"""
from celery import shared_task
from django.utils import timezone
from datetime import timedelta
from modules.core.audit.models import AuditLog
from shared.database.models import IdempotencyRecord


@shared_task(bind=True, max_retries=3)
def cleanup_old_audit_logs(self, days: int = 365):
    """Clean up old audit logs."""
    cutoff = timezone.now() - timedelta(days=days)
    deleted_count, _ = AuditLog.objects.filter(created_at__lt=cutoff).delete()
    return f"Deleted {deleted_count} audit logs older than {days} days"


@shared_task(bind=True, max_retries=3)
def cleanup_expired_idempotency_keys(self):
    """Clean up expired idempotency keys."""
    deleted_count, _ = IdempotencyRecord.objects.filter(expires_at__lt=timezone.now()).delete()
    return f"Deleted {deleted_count} expired idempotency keys"
