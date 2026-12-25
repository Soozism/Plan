"""Tests for goals module."""
import pytest
from datetime import date, timedelta
from decimal import Decimal
from django.utils import timezone
from modules.goals.infrastructure.models import Goal, KeyResult, Milestone
from modules.goals.domain.enums import GoalType, KeyResultType, MilestoneStatus
from modules.goals.application.services import (
    GoalService,
    KeyResultService,
    MilestoneService,
)
from modules.goals.application.commands import *
from modules.goals.application.queries import *
from modules.goals.domain.exceptions import (
    GoalNotFoundError,
    KeyResultNotFoundError,
    MilestoneNotFoundError,
    GoalStatusTransitionError,
    CircularGoalReferenceError,
)


@pytest.fixture
def user(db):
    from django.contrib.auth import get_user_model
    return get_user_model().objects.create_user(
        email="test@example.com",
        password="testpass123",
    )


class TestGoalModel:
    """Test Goal model."""

    def test_create_goal(self, user):
        goal = Goal.objects.create(
            owner=user,
            title="Test Goal",
            description="Test description",
            goal_type=GoalType.LONG_TERM.value,
            target_date=date.today() + timedelta(days=30),
        )
        assert goal.id is not None
        assert goal.title == "Test Goal"
        assert goal.status == "not_started"
        assert goal.goal_type == GoalType.LONG_TERM.value

    def test_goal_start(self, user):
        goal = Goal.objects.create(owner=user, title="Test Goal")
        goal.start()
        goal.refresh_from_db()
        assert goal.status == "in_progress"
        assert goal.start_date is not None

    def test_goal_complete(self, user):
        goal = Goal.objects.create(owner=user, title="Test Goal")
        goal.start()
        goal.complete()
        goal.refresh_from_db()
        assert goal.status == "completed"
        assert goal.completed_at is not None

    def test_goal_pause(self, user):
        goal = Goal.objects.create(owner=user, title="Test Goal")
        goal.start()
        goal.pause()
        goal.refresh_from_db()
        assert goal.status == "on_hold"

    def test_goal_cancel(self, user):
        goal = Goal.objects.create(owner=user, title="Test Goal")
        goal.start()
        goal.cancel()
        goal.refresh_from_db()
        assert goal.status == "cancelled"

    def test_goal_calculate_progress(self, user):
        goal = Goal.objects.create(owner=user, title="Test Goal")
        KeyResult.objects.create(
            owner=user, goal=goal, title="KR1",
            key_result_type=KeyResultType.NUMBER.value,
            initial_value=Decimal("0"), current_value=Decimal("100"), target_value=Decimal("100"),
        )
        KeyResult.objects.create(
            owner=user, goal=goal, title="KR2",
            key_result_type=KeyResultType.NUMBER.value,
            initial_value=Decimal("0"), current_value=Decimal("50"), target_value=Decimal("100"),
        )
        progress = goal.calculate_progress()
        assert progress["total"] == 2
        assert progress["completed"] == 1
        assert progress["percentage"] == Decimal("75.00")  # partial credit


class TestKeyResultModel:
    """Test KeyResult model."""

    def test_create_key_result(self, user):
        goal = Goal.objects.create(owner=user, title="Test Goal")
        kr = KeyResult.objects.create(
            owner=user, goal=goal, title="Test KR",
            key_result_type=KeyResultType.NUMBER.value,
            initial_value=Decimal("0"), target_value=Decimal("100"),
        )
        assert kr.id is not None
        assert kr.key_result_type == KeyResultType.NUMBER.value
        assert kr.current_value == Decimal("0")

    def test_key_result_calculate_progress(self, user):
        goal = Goal.objects.create(owner=user, title="Test Goal")
        kr = KeyResult.objects.create(
            owner=user, goal=goal, title="Test KR",
            key_result_type=KeyResultType.NUMBER.value,
            initial_value=Decimal("0"), target_value=Decimal("100"),
        )
        kr.current_value = Decimal("50")
        kr.save()
        progress = kr.calculate_progress()
        assert progress["percentage"] == Decimal("50.00")
        assert progress["achieved"] is False

    def test_key_result_boolean(self, user):
        goal = Goal.objects.create(owner=user, title="Test Goal")
        kr = KeyResult.objects.create(
            owner=user, goal=goal, title="Test KR",
            key_result_type=KeyResultType.BOOLEAN.value,
            initial_value=Decimal("0"), target_value=Decimal("1"),
        )
        progress = kr.calculate_progress()
        assert progress["achieved"] is False

        kr.current_value = Decimal("1")
        kr.save()
        progress = kr.calculate_progress()
        assert progress["achieved"] is True


class TestMilestoneModel:
    """Test Milestone model."""

    def test_create_milestone(self, user):
        goal = Goal.objects.create(owner=user, title="Test Goal")
        milestone = Milestone.objects.create(
            owner=user, goal=goal, title="Test Milestone",
            due_date=date.today() + timedelta(days=7),
        )
        assert milestone.id is not None
        assert milestone.status == "pending"

    def test_milestone_complete(self, user):
        goal = Goal.objects.create(owner=user, title="Test Goal")
        milestone = Milestone.objects.create(owner=user, goal=goal, title="Test Milestone")
        milestone.complete()
        milestone.refresh_from_db()
        assert milestone.status == "completed"
        assert milestone.completed_at is not None

    def test_milestone_is_overdue(self, user):
        goal = Goal.objects.create(owner=user, title="Test Goal")
        milestone = Milestone.objects.create(
            owner=user, goal=goal, title="Overdue Milestone",
            due_date=date.today() - timedelta(days=1),
        )
        assert milestone.is_overdue is True

        milestone.due_date = date.today() + timedelta(days=1)
        milestone.save()
        assert milestone.is_overdue is False

    def test_milestone_update_status(self, user):
        goal = Goal.objects.create(owner=user, title="Test Goal")
        milestone = Milestone.objects.create(
            owner=user, goal=goal, title="Overdue Milestone",
            due_date=date.today() - timedelta(days=1),
        )
        milestone.update_status()
        milestone.refresh_from_db()
        assert milestone.status == "overdue"


class TestGoalService:
    """Test GoalService."""

    def test_create_goal(self, user):
        service = GoalService()
        command = CreateGoalCommand(
            owner_id=user.id,
            title="Test Goal",
            goal_type=GoalType.LONG_TERM,
            target_date=date.today() + timedelta(days=30),
        )
        goal = service.create_goal(command)
        assert goal.title == "Test Goal"
        assert goal.goal_type == GoalType.LONG_TERM

    def test_create_goal_with_parent(self, user):
        service = GoalService()
        parent = Goal.objects.create(owner=user, title="Parent Goal")
        command = CreateGoalCommand(
            owner_id=user.id,
            title="Child Goal",
            parent_goal_id=parent.id,
        )
        goal = service.create_goal(command)
        assert goal.parent_goal_id == parent.id

    def test_create_goal_circular_reference(self, user):
        service = GoalService()
        goal1 = Goal.objects.create(owner=user, title="Goal 1")
        goal2 = Goal.objects.create(owner=user, title="Goal 2", parent_goal=goal1)

        command = UpdateGoalCommand(
            goal_id=goal1.id,
            owner_id=user.id,
            parent_goal_id=goal2.id,
        )
        with pytest.raises(CircularGoalReferenceError):
            service.update_goal(command)

    def test_start_goal(self, user):
        service = GoalService()
        goal = Goal.objects.create(owner=user, title="Test Goal")
        command = StartGoalCommand(goal_id=goal.id, owner_id=user.id)
        started = service.start_goal(command)
        assert started.status == "in_progress"

    def test_complete_goal(self, user):
        service = GoalService()
        goal = Goal.objects.create(owner=user, title="Test Goal")
        goal.start()
        goal.save()

        command = CompleteGoalCommand(goal_id=goal.id, owner_id=user.id)
        completed = service.complete_goal(command)
        assert completed.status == "completed"

    def test_pause_goal(self, user):
        service = GoalService()
        goal = Goal.objects.create(owner=user, title="Test Goal")
        goal.start()
        goal.save()

        command = PauseGoalCommand(goal_id=goal.id, owner_id=user.id)
        paused = service.pause_goal(command)
        assert paused.status == "on_hold"

    def test_cancel_goal(self, user):
        service = GoalService()
        goal = Goal.objects.create(owner=user, title="Test Goal")
        goal.start()
        goal.save()

        command = CancelGoalCommand(goal_id=goal.id, owner_id=user.id)
        cancelled = service.cancel_goal(command)
        assert cancelled.status == "cancelled"

    def test_invalid_status_transitions(self, user):
        service = GoalService()
        goal = Goal.objects.create(owner=user, title="Test Goal")

        # Can't pause not started goal
        command = PauseGoalCommand(goal_id=goal.id, owner_id=user.id)
        with pytest.raises(GoalStatusTransitionError):
            service.pause_goal(command)

        # Can't complete not started goal
        command = CompleteGoalCommand(goal_id=goal.id, owner_id=user.id)
        with pytest.raises(GoalStatusTransitionError):
            service.complete_goal(command)

    def test_list_goals(self, user):
        service = GoalService()
        Goal.objects.create(owner=user, title="Goal 1")
        Goal.objects.create(owner=user, title="Goal 2")

        query = ListGoalsQuery(owner_id=user.id)
        response = service.list_goals(query)
        assert response.total == 2


class TestKeyResultService:
    """Test KeyResultService."""

    def test_create_key_result(self, user):
        service = KeyResultService()
        goal = Goal.objects.create(owner=user, title="Test Goal")
        command = CreateKeyResultCommand(
            owner_id=user.id,
            goal_id=goal.id,
            title="Test KR",
            key_result_type=KeyResultType.NUMBER,
            target_value=Decimal("100"),
        )
        kr = service.create_key_result(command)
        assert kr.title == "Test KR"
        assert kr.target_value == Decimal("100")

    def test_update_key_result_progress(self, user):
        service = KeyResultService()
        goal = Goal.objects.create(owner=user, title="Test Goal")
        kr = KeyResult.objects.create(
            owner=user, goal=goal, title="Test KR",
            key_result_type=KeyResultType.NUMBER.value,
            initial_value=Decimal("0"), target_value=Decimal("100"),
        )

        command = UpdateKeyResultProgressCommand(
            key_result_id=kr.id,
            owner_id=user.id,
            current_value=Decimal("50"),
        )
        updated = service.update_progress(command)
        assert updated.current_value == Decimal("50")

    def test_list_key_results(self, user):
        service = KeyResultService()
        goal = Goal.objects.create(owner=user, title="Test Goal")
        KeyResult.objects.create(
            owner=user, goal=goal, title="KR1",
            key_result_type=KeyResultType.NUMBER.value,
            initial_value=Decimal("0"), target_value=Decimal("100"),
        )
        KeyResult.objects.create(
            owner=user, goal=goal, title="KR2",
            key_result_type=KeyResultType.PERCENTAGE.value,
            initial_value=Decimal("0"), target_value=Decimal("100"),
        )

        query = ListKeyResultsQuery(owner_id=user.id, goal_id=goal.id)
        response = service.list_key_results(query)
        assert response.total == 2


class TestMilestoneService:
    """Test MilestoneService."""

    def test_create_milestone(self, user):
        service = MilestoneService()
        goal = Goal.objects.create(owner=user, title="Test Goal")
        command = CreateMilestoneCommand(
            owner_id=user.id,
            goal_id=goal.id,
            title="Test Milestone",
            due_date=date.today() + timedelta(days=7),
        )
        milestone = service.create_milestone(command)
        assert milestone.title == "Test Milestone"
        assert milestone.due_date == date.today() + timedelta(days=7)

    def test_complete_milestone(self, user):
        service = MilestoneService()
        goal = Goal.objects.create(owner=user, title="Test Goal")
        milestone = Milestone.objects.create(owner=user, goal=goal, title="Test Milestone")

        command = CompleteMilestoneCommand(milestone_id=milestone.id, owner_id=user.id)
        completed = service.complete_milestone(command)
        assert completed.status == "completed"

    def test_list_milestones(self, user):
        service = MilestoneService()
        goal = Goal.objects.create(owner=user, title="Test Goal")
        Milestone.objects.create(owner=user, goal=goal, title="Milestone 1")
        Milestone.objects.create(owner=user, goal=goal, title="Milestone 2")

        query = ListMilestonesQuery(owner_id=user.id, goal_id=goal.id)
        response = service.list_milestones(query)
        assert response.total == 2

    def test_upcoming_milestones(self, user):
        service = MilestoneService()
        goal = Goal.objects.create(owner=user, title="Test Goal")
        Milestone.objects.create(
            owner=user, goal=goal, title="Upcoming",
            due_date=date.today() + timedelta(days=5),
        )
        Milestone.objects.create(
            owner=user, goal=goal, title="Later",
            due_date=date.today() + timedelta(days=30),
        )

        query = ListMilestonesQuery(owner_id=user.id, goal_id=goal.id, upcoming_days=7)
        response = service.list_milestones(query)
        assert response.total == 1
        assert response.items[0].title == "Upcoming"


@pytest.mark.django_db
class TestGoalsApiRegression:
    """Regressions: canonical URLs and goal_id on KR/milestone creation."""

    def test_canonical_paths_resolve(self):
        from django.urls import Resolver404, resolve

        assert resolve("/api/v1/goals/goals/").url_name == "goal-list"
        assert resolve("/api/v1/goals/key-results/").url_name == "key-result-list"
        with pytest.raises(Resolver404):
            resolve("/api/v1/goals/api/v1/goals/goals/")

    def test_create_key_result_and_milestone_with_goal_id(self, user):
        from rest_framework.test import APIClient

        goal = Goal.objects.create(owner=user, title="API Goal")
        client = APIClient()
        client.force_authenticate(user=user)

        kr_response = client.post(
            "/api/v1/goals/key-results/",
            {
                "goal_id": str(goal.id),
                "title": "Ship it",
                "key_result_type": "number",
                "target_value": "10",
            },
            format="json",
        )
        assert kr_response.status_code == 201, kr_response.content
        assert KeyResult.objects.filter(goal=goal, title="Ship it").exists()

        ms_response = client.post(
            "/api/v1/goals/milestones/",
            {"goal_id": str(goal.id), "title": "First milestone"},
            format="json",
        )
        assert ms_response.status_code == 201, ms_response.content
        assert Milestone.objects.filter(goal=goal, title="First milestone").exists()

    def test_create_key_result_without_goal_id_is_400(self, user):
        from rest_framework.test import APIClient

        client = APIClient()
        client.force_authenticate(user=user)
        response = client.post(
            "/api/v1/goals/key-results/",
            {"title": "Orphan", "key_result_type": "number", "target_value": "1"},
            format="json",
        )
        assert response.status_code == 400

    def test_goal_summary_returns_progress_key_results_milestones(self, user):
        # Regression: summary crashed because progress is a GoalProgressDTO
        # but the serializer declared it as DictField (and GoalService had
        # no _kr_to_dto/_milestone_to_dto for the aggregated rows).
        from rest_framework.test import APIClient

        goal = Goal.objects.create(owner=user, title="Summary Goal")
        KeyResult.objects.create(
            owner=user, goal=goal, title="KR done",
            key_result_type=KeyResultType.NUMBER.value,
            initial_value=Decimal("0"), current_value=Decimal("100"),
            target_value=Decimal("100"),
        )
        KeyResult.objects.create(
            owner=user, goal=goal, title="KR open",
            key_result_type=KeyResultType.NUMBER.value,
            initial_value=Decimal("0"), current_value=Decimal("50"),
            target_value=Decimal("100"),
        )
        Milestone.objects.create(owner=user, goal=goal, title="First milestone")
        client = APIClient()
        client.force_authenticate(user=user)

        response = client.get(f"/api/v1/goals/goals/{goal.id}/summary/")

        assert response.status_code == 200, response.content
        assert response.data["goal"]["id"] == str(goal.id)
        assert response.data["goal"]["goal_type"] == GoalType.LONG_TERM.value
        assert len(response.data["key_results"]) == 2
        assert {kr["key_result_type"] for kr in response.data["key_results"]} == {"number"}
        assert len(response.data["milestones"]) == 1
        assert response.data["milestones"][0]["status"] == "pending"
        progress = response.data["progress"]
        assert progress["completed"] == 1
        assert progress["total"] == 2
        assert Decimal(str(progress["percentage"])) == Decimal("75.00")
        assert progress["is_complete"] is False


# ---------------------------------------------------------------------------
# Slice B regression tests (2026-12-23)
# ---------------------------------------------------------------------------


def _api_client(user):
    from rest_framework.test import APIClient

    client = APIClient()
    client.force_authenticate(user=user)
    return client


@pytest.mark.django_db
class TestGoalsApiRegressions:
    def test_milestones_upcoming_days_and_overdue(self, user):
        """upcoming_days string crashed timedelta; overdue filter was empty."""
        client = _api_client(user)
        response = client.post(
            "/api/v1/goals/goals/",
            {"title": "G", "goal_type": "long_term"},
            format="json",
        )
        assert response.status_code == 201, response.content
        goal_id = response.data["id"]
        past = (timezone.now().date() - timedelta(days=3)).isoformat()
        response = client.post(
            "/api/v1/goals/milestones/",
            {"goal_id": goal_id, "title": "Late", "due_date": past},
            format="json",
        )
        assert response.status_code == 201, response.content

        response = client.get("/api/v1/goals/milestones/?upcoming_days=7")
        assert response.status_code == 200, response.content

        response = client.get("/api/v1/goals/milestones/?status=overdue")
        assert response.status_code == 200, response.content
        assert response.data["total"] == 1

        response = client.get("/api/v1/goals/milestones/?upcoming_days=abc")
        assert response.status_code == 400, response.content

    def test_parent_goal_must_exist(self, user):
        import uuid

        client = _api_client(user)
        response = client.post(
            "/api/v1/goals/goals/",
            {
                "title": "Child",
                "goal_type": "short_term",
                "parent_goal_id": str(uuid.uuid4()),
            },
            format="json",
        )
        assert response.status_code in (400, 404), response.content

    def test_cascade_delete_soft_deletes_children(self, user):
        client = _api_client(user)
        response = client.post(
            "/api/v1/goals/goals/",
            {"title": "G", "goal_type": "long_term"},
            format="json",
        )
        goal_id = response.data["id"]
        response = client.post(
            "/api/v1/goals/key-results/",
            {
                "goal_id": goal_id,
                "title": "KR",
                "key_result_type": "number",
                "target_value": "10",
            },
            format="json",
        )
        assert response.status_code == 201, response.content
        kr_id = response.data["id"]

        response = client.delete(f"/api/v1/goals/goals/{goal_id}/?cascade=true")
        assert response.status_code == 204, response.content
        # Soft-deleted, not hard-deleted.
        kr = KeyResult.objects.get(id=kr_id)
        assert kr.is_deleted is True

    def test_pagination_and_ordering_params(self, user):
        client = _api_client(user)
        for title in ("Alpha", "Beta"):
            response = client.post(
                "/api/v1/goals/goals/",
                {"title": title, "goal_type": "long_term"},
                format="json",
            )
            assert response.status_code == 201, response.content

        response = client.get("/api/v1/goals/goals/?page=1&page_size=1")
        assert response.status_code == 200, response.content
        assert response.data["total"] == 2
        assert len(response.data["items"]) == 1

        response = client.get("/api/v1/goals/goals/?ordering=-title")
        assert response.status_code == 200, response.content
        assert response.data["items"][0]["title"] == "Beta"

        response = client.get("/api/v1/goals/goals/?ordering=bogus")
        assert response.status_code == 400, response.content
