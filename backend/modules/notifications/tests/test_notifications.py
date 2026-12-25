"""Notifications API tests (BR-06)."""
from datetime import timedelta

import pytest
from django.contrib.auth import get_user_model
from django.utils import timezone

from modules.notifications.application.services import notify
from modules.notifications.infrastructure.models import Notification
from modules.planner.infrastructure.models import Task

UserModel = get_user_model()
BASE = "/api/v1/notifications/"


@pytest.mark.django_db
class TestNotifications:
    def test_list_unread_filter_and_count(self, authenticated_client, user):
        first, _ = notify(user, title="One")
        # Quiet-hours deferral (23:00-08:00) must not make this test
        # depend on the wall-clock time it runs at.
        first.deliver_after = None
        first.save(update_fields=["deliver_after"])
        second, _ = notify(user, title="Two")
        second.read_at = timezone.now()
        second.save()

        body = authenticated_client.get(BASE).json()
        assert body["total"] == 2
        unread = authenticated_client.get(BASE, {"unread": "true"}).json()
        assert unread["total"] == 1
        assert unread["items"][0]["is_read"] is False

        count = authenticated_client.get(f"{BASE}unread_count/").json()
        # Phase 4 (61): unread_count also reports deliverable/deferred.
        assert count == {"unread_count": 1, "deliverable_count": 1,
                         "deferred_count": 0}

    def test_mark_read_and_read_all(self, authenticated_client, user):
        first, _ = notify(user, title="One")
        notify(user, title="Two")

        response = authenticated_client.post(f"{BASE}{first.id}/read/")
        assert response.status_code == 200
        assert response.json()["is_read"] is True
        assert response.json()["read_at"] is not None

        # Idempotent.
        again = authenticated_client.post(f"{BASE}{first.id}/read/")
        assert again.json()["read_at"] == response.json()["read_at"]

        read_all = authenticated_client.post(f"{BASE}read-all/")
        assert read_all.json() == {"updated": 1, "unread_count": 0}
        assert authenticated_client.get(
            f"{BASE}unread_count/"
        ).json()["unread_count"] == 0

    def test_due_and_overdue_tasks_generate_once(
        self, authenticated_client, user
    ):
        now = timezone.now()
        Task.objects.create(
            owner=user, title="Overdue thing", status="todo",
            due_date=now - timedelta(days=1),
        )
        Task.objects.create(
            owner=user, title="Due soon", status="todo",
            due_date=now + timedelta(hours=2),
        )
        Task.objects.create(
            owner=user, title="Far future", status="todo",
            due_date=now + timedelta(days=30),
        )
        Task.objects.create(
            owner=user, title="Done overdue", status="done",
            due_date=now - timedelta(days=1),
        )

        body = authenticated_client.get(BASE).json()
        kinds = sorted(item["kind"] for item in body["items"])
        assert kinds == ["task_due", "task_overdue"]

        # Second list must not duplicate (dedupe keys).
        again = authenticated_client.get(BASE).json()
        assert again["total"] == 2
        assert Notification.objects.filter(owner=user).count() == 2

    def test_owner_isolation(self, authenticated_client, db):
        other = UserModel.objects.create_user(
            email="other@example.com", password="other-pass-123"
        )
        foreign, _ = notify(other, title="Theirs")
        assert authenticated_client.get(BASE).json()["total"] == 0
        assert authenticated_client.post(
            f"{BASE}{foreign.id}/read/"
        ).status_code == 404

    def test_delete(self, authenticated_client, user):
        notification, _ = notify(user, title="Bye")
        assert authenticated_client.delete(
            f"{BASE}{notification.id}/"
        ).status_code == 204
        assert authenticated_client.get(BASE).json()["total"] == 0

    def test_invalid_unread_param(self, authenticated_client):
        response = authenticated_client.get(BASE, {"unread": "maybe"})
        assert response.status_code == 400
        assert "error" in response.json()
