"""Voice transcription + intent tests (BR-09)."""
from datetime import timedelta

import pytest
from django.contrib.auth import get_user_model
from django.core.files.uploadedfile import SimpleUploadedFile
from django.utils import timezone

from modules.voice.application.intents import parse_intent
from modules.voice.infrastructure.models import Transcription

UserModel = get_user_model()
BASE = "/api/v1/voice/"


@pytest.mark.django_db
class TestTranscriptions:
    def test_upload_pending_without_provider(self, authenticated_client, user):
        response = authenticated_client.post(
            f"{BASE}transcriptions/",
            {
                "file": SimpleUploadedFile(
                    "note.webm", b"fake-audio", content_type="audio/webm"
                ),
                "language": "fa",
                "duration_seconds": "12",
            },
            format="multipart",
        )
        assert response.status_code == 201
        body = response.json()
        assert body["status"] == "pending"
        assert body["text"] == ""
        assert "No speech-to-text provider" in body["status_reason"]
        assert body["duration_seconds"] == 12
        assert body["language"] == "fa"

        detail = authenticated_client.get(
            f"{BASE}transcriptions/{body['id']}/"
        )
        assert detail.status_code == 200
        listing = authenticated_client.get(
            f"{BASE}transcriptions/", {"status": "pending"}
        ).json()
        assert listing["total"] == 1

        assert authenticated_client.delete(
            f"{BASE}transcriptions/{body['id']}/"
        ).status_code == 204
        assert authenticated_client.get(
            f"{BASE}transcriptions/"
        ).json()["total"] == 0

    def test_non_audio_rejected(self, authenticated_client):
        response = authenticated_client.post(
            f"{BASE}transcriptions/",
            {"file": SimpleUploadedFile(
                "doc.pdf", b"%PDF", content_type="application/pdf"
            )},
            format="multipart",
        )
        assert response.status_code == 400

    def test_owner_isolation(self, authenticated_client, db):
        other = UserModel.objects.create_user(
            email="other@example.com", password="other-pass-123"
        )
        foreign = Transcription.objects.create(
            owner=other, filename="theirs.webm", size=1,
            storage_key="voice/x/theirs.webm", storage_backend="local",
        )
        assert authenticated_client.get(
            f"{BASE}transcriptions/"
        ).json()["total"] == 0
        assert authenticated_client.get(
            f"{BASE}transcriptions/{foreign.id}/"
        ).status_code == 404


class TestInterpret:
    def test_create_task_english_tomorrow(self, authenticated_client):
        response = authenticated_client.post(
            f"{BASE}commands/interpret/",
            {"text": "Create task buy milk tomorrow"}, format="json",
        )
        body = response.json()
        assert body["intent"] == "create_task"
        assert body["entities"]["title"] == "buy milk"
        expected = (timezone.localdate() + timedelta(days=1)).isoformat()
        assert body["entities"]["due_date"] == expected

    def test_reminder_persian(self, authenticated_client):
        body = authenticated_client.post(
            f"{BASE}commands/interpret/",
            {"text": "یادم بنداز فردا به علی زنگ بزنم"}, format="json",
        ).json()
        assert body["intent"] == "create_reminder"
        assert body["language"] == "fa"
        assert "علی" in body["entities"]["title"]
        assert "due_date" in body["entities"]

    def test_note_english(self):
        result = parse_intent("Take a note: idea for the app")
        assert result["intent"] == "create_note"
        assert result["entities"]["content"] == "idea for the app"

    def test_task_persian_priority(self):
        result = parse_intent("تسک بساز گزارش رو بفرست فوری")
        assert result["intent"] == "create_task"
        assert result["entities"]["priority"] == "urgent"
        assert "فوری" not in result["entities"]["title"]

    def test_unknown(self):
        result = parse_intent("what is the weather like")
        assert result["intent"] == "unknown"
        assert result["confidence"] == 0.0

    def test_empty_text_rejected(self, authenticated_client):
        response = authenticated_client.post(
            f"{BASE}commands/interpret/", {"text": ""}, format="json"
        )
        assert response.status_code == 400
