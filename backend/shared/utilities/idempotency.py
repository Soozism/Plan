"""
Idempotency utilities for Personal OS.
"""
import hashlib
import json
from datetime import timedelta
from django.utils import timezone
from django.conf import settings
from shared.database.models import IdempotencyRecord


def compute_request_hash(data: dict) -> str:
    """Compute hash of request data for idempotency."""
    # Sort keys for consistent hashing
    serialized = json.dumps(data, sort_keys=True, default=str)
    return hashlib.sha256(serialized.encode()).hexdigest()


def check_idempotency(key: str, request_hash: str) -> tuple[bool, dict | None, int | None]:
    """
    Check if idempotency key exists and matches.
    Returns: (exists, response_data, response_status)
    """
    try:
        record = IdempotencyRecord.objects.get(key=key)
        if record.is_expired():
            record.delete()
            return False, None, None
        if record.request_hash != request_hash:
            # Key exists but different request - conflict
            return True, None, 409  # Conflict
        return True, record.response_data, record.response_status
    except IdempotencyRecord.DoesNotExist:
        return False, None, None


def save_idempotency_result(
    key: str,
    request_hash: str,
    response_data: dict,
    response_status: int,
    ttl_hours: int = 24,
) -> IdempotencyRecord:
    """Save idempotency result."""
    expires_at = timezone.now() + timedelta(hours=ttl_hours)
    record, created = IdempotencyRecord.objects.update_or_create(
        key=key,
        defaults={
            "request_hash": request_hash,
            "response_data": response_data,
            "response_status": response_status,
            "expires_at": expires_at,
        }
    )
    return record


def generate_idempotency_key(prefix: str = "", user_id: str | None = None) -> str:
    """Generate a unique idempotency key."""
    import uuid
    parts = [prefix] if prefix else []
    if user_id:
        parts.append(str(user_id))
    parts.append(str(uuid.uuid4()))
    return "-".join(parts)
