"""AI conversations/messages/approvals tests (BR-08)."""
from datetime import timedelta

import pytest
from django.contrib.auth import get_user_model
from django.utils import timezone

from modules.ai.application import services
from modules.ai.infrastructure.models import Approval, Conversation
from modules.notifications.infrastructure.models import Notification
from modules.planner.infrastructure.models import Task

UserModel = get_user_model()
BASE = "/api/v1/ai/"


@pytest.mark.django_db
class TestConversations:
    def test_create_post_message_local_reply(self, authenticated_client, user):
        Task.objects.create(
            owner=user, title="Late thing", status="todo",
            due_date=timezone.now() - timedelta(days=1),
        )
        created = authenticated_client.post(
            f"{BASE}conversations/", {}, format="json"
        )
        assert created.status_code == 201
        conversation_id = created.json()["id"]

        response = authenticated_client.post(
            f"{BASE}conversations/{conversation_id}/messages/",
            {"content": "What is overdue?"}, format="json",
        )
        assert response.status_code == 201
        body = response.json()
        assert body["user_message"]["role"] == "user"
        assistant = body["assistant_message"]
        assert assistant["role"] == "assistant"
        assert assistant["provider"] == "local"
        assert "Late thing" in assistant["content"]
        assert assistant["data"]["overdue"][0]["title"] == "Late thing"

        messages = authenticated_client.get(
            f"{BASE}conversations/{conversation_id}/messages/"
        ).json()
        assert messages["total"] == 2
        assert messages["items"][0]["role"] == "user"

        listing = authenticated_client.get(f"{BASE}conversations/").json()
        assert listing["total"] == 1
        assert listing["items"][0]["message_count"] == 2
        # Title auto-derived from first message.
        assert listing["items"][0]["title"] == "What is overdue?"

    def test_today_and_persian_reply(self, authenticated_client, user):
        conversation = Conversation.objects.create(owner=user)
        response = authenticated_client.post(
            f"{BASE}conversations/{conversation.id}/messages/",
            {"content": "امروز چه کارهایی دارم؟"}, format="json",
        )
        assert response.status_code == 201
        content = response.json()["assistant_message"]["content"]
        assert "امروز" in content

    def test_empty_message_rejected(self, authenticated_client, user):
        conversation = Conversation.objects.create(owner=user)
        response = authenticated_client.post(
            f"{BASE}conversations/{conversation.id}/messages/",
            {"content": "  "}, format="json",
        )
        assert response.status_code == 400

    def test_owner_isolation(self, authenticated_client, db):
        other = UserModel.objects.create_user(
            email="other@example.com", password="other-pass-123"
        )
        foreign = Conversation.objects.create(owner=other, title="Theirs")
        assert authenticated_client.get(
            f"{BASE}conversations/"
        ).json()["total"] == 0
        assert authenticated_client.get(
            f"{BASE}conversations/{foreign.id}/messages/"
        ).status_code == 404
        assert authenticated_client.post(
            f"{BASE}conversations/{foreign.id}/messages/",
            {"content": "hi"}, format="json",
        ).status_code == 404


@pytest.mark.django_db
class TestApprovals:
    def test_approve_reject_transitions(self, authenticated_client, user):
        first = services.create_approval(
            user, action_type="create_task", title="Create task X",
            payload={"title": "X"},
        )
        second = services.create_approval(
            user, action_type="send_email", title="Send email"
        )
        # Approval creation also notifies.
        assert Notification.objects.filter(
            owner=user, kind="ai_approval"
        ).count() == 2

        listing = authenticated_client.get(
            f"{BASE}approvals/", {"status": "pending"}
        ).json()
        assert listing["total"] == 2

        approved = authenticated_client.post(
            f"{BASE}approvals/{first.id}/approve/"
        )
        assert approved.status_code == 200
        assert approved.json()["status"] == "approved"
        assert approved.json()["decided_at"] is not None

        # Deciding twice is a conflict-style 400.
        again = authenticated_client.post(f"{BASE}approvals/{first.id}/reject/")
        assert again.status_code == 400

        rejected = authenticated_client.post(
            f"{BASE}approvals/{second.id}/reject/"
        )
        assert rejected.json()["status"] == "rejected"

    def test_expired_approval(self, authenticated_client, user):
        approval = Approval.objects.create(
            owner=user, action_type="x", title="Old",
            expires_at=timezone.now() - timedelta(hours=1),
        )
        response = authenticated_client.post(
            f"{BASE}approvals/{approval.id}/approve/"
        )
        assert response.status_code == 400
        approval.refresh_from_db()
        assert approval.status == "expired"

    def test_owner_isolation(self, authenticated_client, db):
        other = UserModel.objects.create_user(
            email="other@example.com", password="other-pass-123"
        )
        foreign = services.create_approval(
            other, action_type="x", title="Theirs"
        )
        assert authenticated_client.get(
            f"{BASE}approvals/"
        ).json()["total"] == 0
        assert authenticated_client.post(
            f"{BASE}approvals/{foreign.id}/approve/"
        ).status_code == 404
