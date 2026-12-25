"""Analytics dashboard/insights tests (BR-07, BR-10)."""
from datetime import timedelta
from decimal import Decimal

import pytest
from django.contrib.auth import get_user_model
from django.utils import timezone

from modules.finance.infrastructure.models import FinancialAccount, Transaction
from modules.goals.infrastructure.models import Goal, KeyResult
from modules.habits.infrastructure.models import Habit, HabitCompletionRecord
from modules.planner.infrastructure.models import CalendarEvent, Task, TimeBlock
from modules.projects.infrastructure.models import Project

UserModel = get_user_model()
BASE = "/api/v1/analytics/"


@pytest.fixture
def seeded(user):
    now = timezone.now()
    today = timezone.localdate()
    project = Project.objects.create(
        owner=user, name="Apollo", status="in_progress"
    )
    Task.objects.create(
        owner=user, title="Due today", status="todo",
        due_date=now + timedelta(hours=1), project=project,
    )
    Task.objects.create(
        owner=user, title="Overdue", status="todo",
        due_date=now - timedelta(days=2),
    )
    done = Task.objects.create(
        owner=user, title="Done", status="done", completed_at=now
    )
    CalendarEvent.objects.create(
        owner=user, title="Standup",
        start=now, end=now + timedelta(minutes=30),
    )
    task_for_block = Task.objects.create(
        owner=user, title="Blocked", status="todo", project=project
    )
    TimeBlock.objects.create(
        owner=user, task=task_for_block,
        start=now, end=now + timedelta(hours=2),
    )
    goal = Goal.objects.create(
        owner=user, title="Ship it", status="in_progress"
    )
    KeyResult.objects.create(
        owner=user, goal=goal, title="KR1",
        current_value=Decimal("1"), target_value=Decimal("1"),
        key_result_type="boolean",
    )
    habit = Habit.objects.create(
        owner=user, title="Read", status="active", current_streak=5,
        longest_streak=9,
    )
    HabitCompletionRecord.objects.create(
        owner=user, habit=habit, completion_date=today, status="completed"
    )
    account = FinancialAccount.objects.create(
        owner=user, name="Main", currency_code="IRR",
        current_balance=Decimal("1000"),
    )
    Transaction.objects.create(
        owner=user, account=account, amount=Decimal("500"),
        currency_code="IRR", transaction_type="income", date=today,
    )
    Transaction.objects.create(
        owner=user, account=account, amount=Decimal("200"),
        currency_code="IRR", transaction_type="expense", date=today,
    )
    return {"project": project, "done": done, "today": today}


@pytest.mark.django_db
class TestDashboard:
    def test_dashboard_aggregates(self, authenticated_client, seeded):
        body = authenticated_client.get(f"{BASE}dashboard/").json()
        assert body["date"] == seeded["today"].isoformat()
        assert body["tasks"]["due_today_count"] == 1
        assert body["tasks"]["overdue_count"] == 1
        assert body["tasks"]["completed_today_count"] == 1
        assert body["tasks"]["counts_by_status"]["todo"] == 3
        assert len(body["events_today"]) == 1
        assert body["time_allocation"]["scheduled_minutes"] == 120
        assert body["time_allocation"]["by_project"][0]["project_name"] == "Apollo"
        assert body["projects"]["counts_by_status"] == {"in_progress": 1}
        assert body["goals"]["active"][0]["progress"]["percentage"] == 100.0
        assert body["habits"]["active_count"] == 1
        assert body["habits"]["completed_today_count"] == 1
        assert body["habits"]["top_streaks"][0]["current_streak"] == 5
        finance = body["finance"]
        assert finance["accounts_by_currency"][0]["total_balance"] == "1000.00"
        flow = finance["cash_flow_by_currency"][0]
        assert flow == {
            "currency_code": "IRR", "income": "500.00",
            "expenses": "200.00", "net": "300.00",
        }
        assert body["notifications"]["unread_count"] == 0

    def test_dashboard_empty_user(self, authenticated_client):
        body = authenticated_client.get(f"{BASE}dashboard/").json()
        assert body["tasks"]["due_today_count"] == 0
        assert body["finance"]["accounts_by_currency"] == []

    def test_dashboard_bad_date(self, authenticated_client):
        response = authenticated_client.get(
            f"{BASE}dashboard/", {"date": "not-a-date"}
        )
        assert response.status_code == 400
        assert "error" in response.json()

    def test_owner_isolation(self, authenticated_client, db):
        other = UserModel.objects.create_user(
            email="other@example.com", password="other-pass-123"
        )
        Task.objects.create(
            owner=other, title="Theirs", status="todo",
            due_date=timezone.now() - timedelta(days=1),
        )
        body = authenticated_client.get(f"{BASE}dashboard/").json()
        assert body["tasks"]["overdue_count"] == 0


@pytest.mark.django_db
class TestInsights:
    def test_insights_series_and_summary(self, authenticated_client, seeded):
        today = seeded["today"]
        body = authenticated_client.get(
            f"{BASE}insights/",
            {"from": (today - timedelta(days=6)).isoformat(),
             "to": today.isoformat()},
        ).json()
        assert len(body["series"]) == 7
        last = body["series"][-1]
        assert last["date"] == today.isoformat()
        assert last["tasks_completed"] == 1
        assert last["habit_completions"] == 1
        assert last["income"] == "500.00"
        assert last["expenses"] == "200.00"
        assert last["net"] == "300.00"
        assert body["summary"]["tasks_completed"] == 1
        assert body["summary"]["habit_completion_rate"] == 1.0
        assert body["currency_code"] == "IRR"

    def test_insights_defaults(self, authenticated_client):
        body = authenticated_client.get(f"{BASE}insights/").json()
        assert len(body["series"]) == 30

    def test_insights_bad_range(self, authenticated_client):
        response = authenticated_client.get(
            f"{BASE}insights/", {"from": "2026-01-10", "to": "2026-01-01"}
        )
        assert response.status_code == 400
