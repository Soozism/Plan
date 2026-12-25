"""Object storage boundary shared by attachments and voice.

Production/dev with MinIO: the default Django storage is
``S3Boto3Storage`` pointed at ``AWS_S3_ENDPOINT_URL`` (MINIO_ENDPOINT)
and bucket ``AWS_STORAGE_BUCKET_NAME`` (MINIO_BUCKET, default
``personal-os``). That bucket was never created on the MinIO server, so
:func:`save_file` ensures it exists before the first upload.

Local fallback (tests, or dev without MinIO): used when the default
storage backend is not S3, when endpoint/credentials are empty, or when
``ATTACHMENTS_STORAGE_BACKEND=local``. Force S3 with ``=s3``; ``auto``
(the default) picks S3 only when it is actually configured. To run dev
without MinIO set ``MINIO_ENDPOINT=`` (empty) or the backend to local.

Each stored file records which backend holds it (``s3``/``local``) so
downloads/deletes keep working if configuration later changes.
"""
from __future__ import annotations

import os
import uuid

from django.conf import settings
from django.core.files.base import ContentFile
from django.core.files.storage import FileSystemStorage, default_storage


class StorageUnavailable(Exception):
    """Configured object storage could not be reached/used."""


def _backend_setting() -> str:
    return str(getattr(settings, "ATTACHMENTS_STORAGE_BACKEND", "auto")).lower()


def s3_configured() -> bool:
    if _backend_setting() == "local":
        return False
    endpoint = getattr(settings, "AWS_S3_ENDPOINT_URL", "") or ""
    bucket = getattr(settings, "AWS_STORAGE_BUCKET_NAME", "") or ""
    access_key = getattr(settings, "AWS_ACCESS_KEY_ID", "") or ""
    if not (bucket and access_key):
        return False
    if _backend_setting() == "s3":
        return True
    # auto: S3 only when the default storage really is S3 and an
    # endpoint is set (empty MINIO_ENDPOINT = explicitly not configured).
    backend_path = (
        settings.STORAGES.get("default", {}).get("BACKEND", "")
        if hasattr(settings, "STORAGES")
        else ""
    )
    return "s3" in backend_path.lower() and bool(endpoint)


def _local_storage() -> FileSystemStorage:
    return FileSystemStorage(location=settings.MEDIA_ROOT)


def ensure_bucket_exists() -> None:
    """Create the configured bucket if missing (idempotent)."""
    import boto3
    from botocore.exceptions import BotoCoreError, ClientError

    bucket = settings.AWS_STORAGE_BUCKET_NAME
    client = boto3.client(
        "s3",
        endpoint_url=getattr(settings, "AWS_S3_ENDPOINT_URL", None) or None,
        aws_access_key_id=getattr(settings, "AWS_ACCESS_KEY_ID", None),
        aws_secret_access_key=getattr(settings, "AWS_SECRET_ACCESS_KEY", None),
        region_name=getattr(settings, "AWS_S3_REGION_NAME", "us-east-1"),
        use_ssl=getattr(settings, "AWS_S3_USE_SSL", False),
        verify=getattr(settings, "AWS_S3_VERIFY", True),
    )
    try:
        client.head_bucket(Bucket=bucket)
    except ClientError as exc:
        code = str(exc.response.get("Error", {}).get("Code", ""))
        if code not in ("404", "NoSuchBucket", "NotFound"):
            raise StorageUnavailable(
                f"Object storage bucket check failed ({code})."
            ) from exc
        try:
            client.create_bucket(Bucket=bucket)
        except (ClientError, BotoCoreError) as create_exc:
            raise StorageUnavailable(
                "Object storage bucket could not be created."
            ) from create_exc
    except BotoCoreError as exc:
        raise StorageUnavailable("Object storage is unreachable.") from exc


def _safe_name(filename: str) -> str:
    base = os.path.basename(filename or "file")
    return base.replace("/", "_").replace("\\", "_") or "file"


def save_file(owner_id, filename: str, fileobj, *, prefix: str = "attachments"):
    """Store ``fileobj``; return ``(storage_key, backend)``."""
    key = f"{prefix}/{owner_id}/{uuid.uuid4().hex}-{_safe_name(filename)}"
    if s3_configured():
        ensure_bucket_exists()
        try:
            saved = default_storage.save(key, fileobj)
        except Exception as exc:  # boto errors surface as many types
            raise StorageUnavailable(
                "Upload to object storage failed."
            ) from exc
        return saved, "s3"
    # Local fallback: read into memory only if needed by storage API;
    # FileSystemStorage accepts file-like objects directly.
    if hasattr(fileobj, "seek"):
        try:
            fileobj.seek(0)
        except (OSError, ValueError):
            pass
    saved = _local_storage().save(key, fileobj)
    return saved, "local"


def open_file(storage_key: str, backend: str):
    if backend == "s3":
        return default_storage.open(storage_key, "rb")
    return _local_storage().open(storage_key, "rb")


def delete_file(storage_key: str, backend: str) -> None:
    try:
        if backend == "s3":
            default_storage.delete(storage_key)
        else:
            _local_storage().delete(storage_key)
    except Exception:
        # Row deletion must not be blocked by a missing object; the
        # object (if any) becomes an orphan for later cleanup.
        pass


def save_bytes(owner_id, filename: str, data: bytes, *, prefix: str):
    return save_file(owner_id, filename, ContentFile(data), prefix=prefix)
