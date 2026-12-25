"""Global search tests (BR-04)."""
import pytest
from django.contrib.auth import get_user_model

from modules.goals.infrastructure.models import Goal
from modules.habits.infrastructure.models import Habit
from modules.notes.infrastructure.models import Note
from modules.people.infrastructure.models import Contact
from modules.planner.infrastructure.models import Task
from modules.projects.infrastructure.models import Project

UserModel = get_user_model()
BASE = "/api/v1/search/"


@pytest.fixture
def seeded(user):
    Task.objects.create(owner=user, title="Buy milk", status="todo")
    Project.objects.create(owner=user, name="Milk app")
    Contact.objects.create(
        owner=user, first_name="Milky", last_name="Way",
        email="milky@example.com",
    )
    Note.objects.create(owner=user, title="Groceries", content="milk, eggs")
    Goal.objects.create(owner=user, title="Drink more milk")
    Habit.objects.create(owner=user, title="Milk before bed")
    return user


@pytest.mark.django_db
class TestSearch:
    def test_grouped_results(self, authenticated_client, seeded):
        body = authenticated_client.get(BASE, {"q": "milk"}).json()
        assert body["query"] == "milk"
        assert body["total"] == 6
        groups = {g["type"]: g for g in body["groups"]}
        # Phase 2 (65): finance/event/attachment/interaction + more.
        assert {
            "task", "project", "contact", "note", "goal", "habit",
            "transaction", "event", "attachment", "interaction",
        } <= set(groups)
        for entity_type in ("task", "project", "contact", "note",
                            "goal", "habit"):
            group = groups[entity_type]
            assert group["total"] == 1
            item = group["items"][0]
            assert item["type"] == entity_type
            assert item["title"]
            assert item["url"].startswith("/")
            assert "subtitle" in item

    def test_types_filter(self, authenticated_client, seeded):
        body = authenticated_client.get(
            BASE, {"q": "milk", "types": "task,note"}
        ).json()
        assert [g["type"] for g in body["groups"]] == ["task", "note"]
        assert body["total"] == 2

    def test_unknown_type_is_400(self, authenticated_client, seeded):
        response = authenticated_client.get(
            BASE, {"q": "milk", "types": "task,spaceship"}
        )
        assert response.status_code == 400
        assert "error" in response.json()

    def test_empty_query_returns_empty_groups(self, authenticated_client, seeded):
        body = authenticated_client.get(BASE).json()
        assert body["total"] == 0
        assert all(g["items"] == [] for g in body["groups"])

    def test_owner_isolation(self, authenticated_client, db):
        other = UserModel.objects.create_user(
            email="other@example.com", password="other-pass-123"
        )
        Task.objects.create(owner=other, title="Buy milk", status="todo")
        body = authenticated_client.get(BASE, {"q": "milk"}).json()
        assert body["total"] == 0

    def test_pagination_per_group(self, authenticated_client, user):
        for i in range(5):
            Task.objects.create(owner=user, title=f"milk {i}", status="todo")
        body = authenticated_client.get(
            BASE, {"q": "milk", "types": "task", "page_size": 2}
        ).json()
        group = body["groups"][0]
        assert group["total"] == 5
        assert len(group["items"]) == 2
