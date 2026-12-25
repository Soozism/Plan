"""Attachments API tests (local storage fallback in test settings)."""
import uuid

import pytest
from django.contrib.auth import get_user_model
from django.core.files.uploadedfile import SimpleUploadedFile

from modules.attachments.infrastructure.models import Attachment
from shared import storage

UserModel = get_user_model()
BASE = "/api/v1/attachments/"


def _upload(client, name="hello.txt", content=b"hello world",
            content_type="text/plain", **extra):
    return client.post(
        BASE,
        {"file": SimpleUploadedFile(name, content, content_type=content_type),
         **extra},
        format="multipart",
    )


@pytest.mark.django_db
class TestAttachments:
    def test_upload_list_download_delete(self, authenticated_client, user):
        # Phase-1 entity validation: a known entity_type destination
        # must exist and be owned, so attach to a real task.
        from modules.planner.infrastructure.models import Task

        entity_id = Task.objects.create(owner=user, title="Attach here").id
        response = _upload(
            authenticated_client, entity_type="task",
            entity_id=str(entity_id), description="a file",
        )
        assert response.status_code == 201
        body = response.json()
        assert body["filename"] == "hello.txt"
        assert body["size"] == len(b"hello world")
        assert body["entity_type"] == "task"
        assert body["entity_id"] == str(entity_id)
        assert len(body["checksum_sha256"]) == 64
        assert body["download_url"].endswith("/download/")

        attachment = Attachment.objects.get(id=body["id"])
        assert attachment.storage_backend == "local"

        listing = authenticated_client.get(
            BASE, {"entity_type": "task", "entity_id": str(entity_id)}
        ).json()
        assert listing["total"] == 1

        download = authenticated_client.get(f"{BASE}{body['id']}/download/")
        assert download.status_code == 200
        assert b"".join(download.streaming_content) == b"hello world"

        assert authenticated_client.delete(
            f"{BASE}{body['id']}/"
        ).status_code == 204
        assert authenticated_client.get(BASE).json()["total"] == 0

    def test_disallowed_type_rejected(self, authenticated_client):
        response = _upload(
            authenticated_client, name="evil.exe",
            content_type="application/x-msdownload",
        )
        assert response.status_code == 400
        assert "error" in response.json()

    def test_missing_file_rejected(self, authenticated_client):
        response = authenticated_client.post(BASE, {}, format="multipart")
        assert response.status_code == 400

    def test_owner_isolation(self, authenticated_client, db):
        other = UserModel.objects.create_user(
            email="other@example.com", password="other-pass-123"
        )
        foreign = Attachment.objects.create(
            owner=other, filename="theirs.txt", size=1,
            storage_key="attachments/x/theirs.txt",
            storage_backend="local",
        )
        assert authenticated_client.get(BASE).json()["total"] == 0
        assert authenticated_client.get(
            f"{BASE}{foreign.id}/download/"
        ).status_code == 404
        assert authenticated_client.delete(
            f"{BASE}{foreign.id}/"
        ).status_code == 404


class TestStorageBoundary:
    def test_local_fallback_when_not_s3(self, settings):
        # Test settings use FileSystemStorage -> not S3 configured.
        assert storage.s3_configured() is False

    def test_s3_selected_when_configured(self, settings):
        settings.ATTACHMENTS_STORAGE_BACKEND = "auto"
        settings.STORAGES = {
            "default": {"BACKEND": "storages.backends.s3boto3.S3Boto3Storage"},
            "staticfiles": {
                "BACKEND": "django.contrib.staticfiles.storage.StaticFilesStorage"
            },
        }
        settings.AWS_S3_ENDPOINT_URL = "http://localhost:9000"
        settings.AWS_STORAGE_BUCKET_NAME = "personal-os"
        settings.AWS_ACCESS_KEY_ID = "minioadmin"
        assert storage.s3_configured() is True

    def test_empty_endpoint_means_local(self, settings):
        settings.ATTACHMENTS_STORAGE_BACKEND = "auto"
        settings.STORAGES = {
            "default": {"BACKEND": "storages.backends.s3boto3.S3Boto3Storage"},
        }
        settings.AWS_S3_ENDPOINT_URL = ""
        settings.AWS_STORAGE_BUCKET_NAME = "personal-os"
        settings.AWS_ACCESS_KEY_ID = "minioadmin"
        assert storage.s3_configured() is False

    def test_ensure_bucket_creates_when_missing(self, settings, monkeypatch):
        settings.AWS_STORAGE_BUCKET_NAME = "personal-os"
        settings.AWS_S3_ENDPOINT_URL = "http://localhost:9000"
        calls = []

        class FakeClient:
            def head_bucket(self, Bucket):
                from botocore.exceptions import ClientError

                raise ClientError(
                    {"Error": {"Code": "404"}}, "HeadBucket"
                )

            def create_bucket(self, Bucket):
                calls.append(Bucket)

        monkeypatch.setattr(
            "boto3.client", lambda *a, **kw: FakeClient()
        )
        storage.ensure_bucket_exists()
        assert calls == ["personal-os"]
