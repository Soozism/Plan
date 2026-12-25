"""Attachment upload/delete service (validation + storage boundary)."""
from __future__ import annotations

import hashlib

from django.conf import settings
from rest_framework.exceptions import ValidationError

from modules.attachments.infrastructure.models import Attachment
from shared import storage


def _max_size_bytes() -> int:
    personal_os = getattr(settings, "PERSONAL_OS", {}) or {}
    return int(personal_os.get("MAX_FILE_SIZE_MB", 50)) * 1024 * 1024


def _allowed_types() -> list:
    personal_os = getattr(settings, "PERSONAL_OS", {}) or {}
    return list(personal_os.get("ALLOWED_FILE_TYPES", []) or [])


def create_attachment(owner, uploaded_file, *, entity_type="",
                      entity_id=None, description="") -> Attachment:
    if uploaded_file is None:
        raise ValidationError({"file": ["A file is required."]})
    if uploaded_file.size > _max_size_bytes():
        raise ValidationError(
            {"file": [f"File exceeds the {_max_size_bytes() // (1024 * 1024)} MB limit."]}
        )
    content_type = getattr(uploaded_file, "content_type", "") or ""
    allowed = _allowed_types()
    if allowed and content_type and content_type not in allowed:
        raise ValidationError(
            {"file": [f"File type {content_type} is not allowed."]}
        )

    digest = hashlib.sha256()
    for chunk in uploaded_file.chunks():
        digest.update(chunk)
    uploaded_file.seek(0)

    storage_key, backend = storage.save_file(
        owner.id, uploaded_file.name, uploaded_file, prefix="attachments"
    )
    return Attachment.objects.create(
        owner=owner,
        filename=uploaded_file.name,
        content_type=content_type,
        size=uploaded_file.size,
        checksum_sha256=digest.hexdigest(),
        storage_key=storage_key,
        storage_backend=backend,
        entity_type=entity_type or "",
        entity_id=entity_id or None,
        description=description or "",
    )


def delete_attachment(attachment: Attachment) -> None:
    storage.delete_file(attachment.storage_key, attachment.storage_backend)
    attachment.delete()  # soft delete row
