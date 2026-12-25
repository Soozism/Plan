"""Areas: no seeding, seed-cleanup migration, area coverage/filtering,
area detail aggregate and project hub.

Real-world scenario: sooz starts fresh, creates their own areas,
assigns work/money to them, and opens the area page + project hub.
"""
import importlib
from datetime import date, timedelta
from decimal import Decimal

import pytest
from django.apps import apps as django_apps
from django.contrib.auth import get_user_model
from django.utils import timezone
from rest_framework.test import APIClient

from modules.core.infrastructure.models import Area

User = get_user_model()
SEED_NAMES = ["کار", "مهاجرت آلمان", "یادگیری", "سلامت", "مالی",
              "روابط", "شخصی"]


@pytest.fixture
def client(user):
    c = APIClient()
    c.force_authenticate(user=user)
    return c


@pytest.fixture
def other_client(db):
    other = User.objects.create_user(
        email="other-areas@example.com", password="Str0ng-Pass-2026!",
        first_name="O", last_name="T")
    c = APIClient()
    c.force_authenticate(user=other)
    return other, c


def make_area(client, name="حوزه من", **extra):
    resp = client.post("/api/v1/core/areas/",
                       {"name": name, **extra}, format="json")
    assert resp.status_code == 201, resp.content
    return resp.data


def items(resp):
    data = resp.data
    if isinstance(data, dict):
        return data.get("items", data.get("results", []))
    return data


@pytest.mark.django_db
class TestNoSeeding:
    def test_register_creates_no_areas_or_personal_content(self, db):
        resp = APIClient().post(
            "/api/v1/identity/auth/register/",
            {"email": "fresh@example.com",
             "password": "Str0ng-Pass-2026!",
             "password_confirm": "Str0ng-Pass-2026!",
             "first_name": "Fresh", "last_name": "User"},
            format="json")
        assert resp.status_code in (200, 201), resp.content
        new_user = User.objects.get(email="fresh@example.com")
        assert Area.objects.filter(owner=new_user).count() == 0
        from modules.goals.infrastructure.models import Goal
        from modules.projects.infrastructure.models import Project
        assert Goal.objects.filter(owner=new_user).count() == 0
        assert Project.objects.filter(owner=new_user).count() == 0

    def test_area_list_never_seeds_and_seed_endpoint_gone(self, client):
        for _ in range(2):
            resp = client.get("/api/v1/core/areas/")
            assert resp.status_code == 200
            assert resp.data == []
        resp = client.post("/api/v1/core/areas/seed/", {}, format="json")
        assert resp.status_code in (404, 405)

    def test_deleting_all_areas_does_not_reseed(self, client, user):
        area = make_area(client)
        resp = client.delete(f"/api/v1/core/areas/{area['id']}/")
        assert resp.status_code in (200, 204)
        assert client.get("/api/v1/core/areas/").data == []

    def test_recreate_soft_deleted_area_restores_it(self, client):
        area = make_area(client, "کار")
        client.delete(f"/api/v1/core/areas/{area['id']}/")
        again = make_area(client, "کار", color="#111111")
        assert again["id"] == area["id"]
        assert again["color"] == "#111111"


@pytest.mark.django_db
class TestSeedCleanupMigration:
    def _cleanup(self):
        module = importlib.import_module(
            "modules.core.migrations.0008_remove_seeded_areas")
        return module.cleanup_seed_areas(django_apps)

    def test_unreferenced_seed_areas_removed_referenced_kept(
            self, user, other_client):
        from modules.projects.infrastructure.models import Project
        other, _ = other_client
        for name in SEED_NAMES:
            Area.objects.create(owner=user, name=name)
        custom = Area.objects.create(owner=user, name="حوزه سفارشی")
        referenced = Area.objects.get(owner=user, name="مهاجرت آلمان")
        Project.objects.create(owner=user, name="P", area=referenced)
        # Another user's same-named area is independent.
        Area.objects.create(owner=other, name="کار")

        result = self._cleanup()
        assert result == {"removed": 7, "kept_referenced": 1}
        remaining = set(Area.objects.filter(
            owner=user, is_deleted=False).values_list("name", flat=True))
        assert remaining == {"مهاجرت آلمان", "حوزه سفارشی"}
        assert not Area.objects.filter(
            owner=other, is_deleted=False).exists()
        assert Area.objects.filter(
            owner=user, name="کار", is_deleted=True).exists()
        # Idempotent: second run changes nothing.
        assert self._cleanup() == {"removed": 0, "kept_referenced": 1}
        custom.refresh_from_db()
        assert not custom.is_deleted

    def test_link_reference_keeps_seed_area(self, user):
        from modules.relations.infrastructure.models import Link
        from modules.planner.infrastructure.models import Task
        area = Area.objects.create(owner=user, name="سلامت")
        task = Task.objects.create(owner=user, title="T")
        Link.objects.create(
            owner=user, source_type="task", source_id=task.id,
            target_type="area", target_id=area.id,
            relation_type="belongs_to")
        assert self._cleanup() == {"removed": 0, "kept_referenced": 1}
        area.refresh_from_db()
        assert not area.is_deleted

    def test_new_fk_reference_keeps_seed_area(self, user):
        from modules.planner.infrastructure.models import Task
        area = Area.objects.create(owner=user, name="یادگیری")
        Task.objects.create(owner=user, title="T", area=area)
        assert self._cleanup()["kept_referenced"] == 1


@pytest.mark.django_db
class TestAreaCrud:
    def test_color_icon_order_archive(self, client):
        area = make_area(client, "الف", color="#123456", icon="star",
                         order=3)
        assert area["sort_order"] == 3 and area["order"] == 3
        assert area["archived"] is False and area["is_archived"] is False

        resp = client.post(f"/api/v1/core/areas/{area['id']}/archive/")
        assert resp.status_code == 200 and resp.data["is_archived"] is True
        assert client.get("/api/v1/core/areas/").data == []
        archived = client.get("/api/v1/core/areas/?is_archived=true")
        assert [a["id"] for a in archived.data] == [area["id"]]
        everything = client.get("/api/v1/core/areas/?include_archived=true")
        assert len(everything.data) == 1

        resp = client.post(f"/api/v1/core/areas/{area['id']}/unarchive/")
        assert resp.data["archived"] is False
        resp = client.patch(f"/api/v1/core/areas/{area['id']}/",
                            {"is_archived": True, "order": 7},
                            format="json")
        assert resp.status_code == 200, resp.content
        assert resp.data["archived"] is True
        assert resp.data["sort_order"] == 7


@pytest.mark.django_db
class TestAreaAssignAndFilter:
    """Assign + ?area=/?area_id= filter across every covered module."""

    def _assert_filtered(self, client, url, expected_id, param="area"):
        resp = client.get(url)
        assert resp.status_code == 200, (url, resp.content)
        ids = [str(row["id"]) for row in items(resp)]
        assert ids == [str(expected_id)], (url, ids)

    def test_planner_task_and_event(self, client, other_client):
        area = make_area(client, "برنامه")
        other_area = make_area(client, "دیگر")
        resp = client.post("/api/v1/planner/tasks/",
                           {"title": "تسک حوزه", "area_id": area["id"]},
                           format="json")
        assert resp.status_code == 201, resp.content
        assert resp.data["area_id"] == area["id"]
        assert resp.data["area"] == area["id"]
        assert resp.data["area_name"] == "برنامه"
        task_id = resp.data["id"]
        client.post("/api/v1/planner/tasks/",
                    {"title": "تسک دیگر", "area": other_area["id"]},
                    format="json")
        self._assert_filtered(
            client, f"/api/v1/planner/tasks/?area={area['id']}", task_id)
        self._assert_filtered(
            client, f"/api/v1/planner/tasks/?area_id={area['id']}", task_id)
        # Clear via explicit null, then reassign via PATCH alias.
        resp = client.patch(f"/api/v1/planner/tasks/{task_id}/",
                            {"area_id": None}, format="json")
        assert resp.data["area_id"] is None
        resp = client.patch(f"/api/v1/planner/tasks/{task_id}/",
                            {"area": area["id"]}, format="json")
        assert resp.data["area_id"] == area["id"]

        start = timezone.now() + timedelta(days=1)
        end = start + timedelta(hours=1)
        resp = client.post("/api/v1/planner/calendar/", {
            "title": "رویداد", "start": start.isoformat(),
            "end": end.isoformat(), "area_id": area["id"]}, format="json")
        assert resp.status_code == 201, resp.content
        assert resp.data["area_id"] == area["id"]
        assert resp.data["area_name"] == "برنامه"
        event_id = resp.data["id"]
        resp = client.get("/api/v1/planner/calendar/", {
            "start": (start - timedelta(days=1)).isoformat(),
            "end": (end + timedelta(days=1)).isoformat(),
            "area": area["id"]})
        assert resp.status_code == 200, resp.content
        assert [str(r["id"]) for r in items(resp)] == [str(event_id)]

        # Another user's area is rejected (404 pattern in planner).
        _, stranger = other_client
        foreign = make_area(stranger, "بیگانه")
        resp = client.post("/api/v1/planner/tasks/",
                           {"title": "X", "area_id": foreign["id"]},
                           format="json")
        assert resp.status_code in (400, 404)

    def test_project_goal_habit_note_contact(self, client, user):
        from modules.goals.infrastructure.models import Goal
        from modules.habits.infrastructure.models import Habit
        from modules.notes.infrastructure.models import Note
        from modules.people.infrastructure.models import Contact
        from modules.projects.infrastructure.models import Project
        area = Area.objects.create(owner=user, name="حوزه")
        other = Area.objects.create(owner=user, name="دیگر")
        project = Project.objects.create(owner=user, name="P", area=area)
        Project.objects.create(owner=user, name="Q", area=other)
        goal = Goal.objects.create(owner=user, title="G", area=area)
        Goal.objects.create(owner=user, title="H", area=other)
        habit = Habit.objects.create(owner=user, title="Hb", area=area)
        Habit.objects.create(owner=user, title="Hc", area=other)
        note = Note.objects.create(owner=user, title="N", area=area)
        Note.objects.create(owner=user, title="M", area=other)
        contact = Contact.objects.create(
            owner=user, first_name="A", area=area)
        Contact.objects.create(owner=user, first_name="B", area=other)

        cases = [
            ("/api/v1/projects/projects/", project.id),
            ("/api/v1/goals/goals/", goal.id),
            ("/api/v1/habits/habits/", habit.id),
            ("/api/v1/notes/notes/", note.id),
            ("/api/v1/people/contacts/", contact.id),
        ]
        for base, expected in cases:
            self._assert_filtered(
                client, f"{base}?area={area.id}", expected)
            self._assert_filtered(
                client, f"{base}?area_id={area.id}", expected)

    def test_finance_account_category_transaction_budget_envelope(
            self, client, other_client):
        area = make_area(client, "مالی من")
        other_area = make_area(client, "دیگر")

        resp = client.post("/api/v1/finance/accounts/", {
            "name": "حساب", "account_type": "cash",
            "initial_balance": "1000000", "area_id": area["id"]},
            format="json")
        assert resp.status_code == 201, resp.content
        assert resp.data["area_id"] == area["id"]
        assert resp.data["area_name"] == "مالی من"
        account_id = resp.data["id"]
        client.post("/api/v1/finance/accounts/", {
            "name": "حساب دیگر", "account_type": "cash",
            "area": other_area["id"]}, format="json")
        self._assert_filtered(
            client, f"/api/v1/finance/accounts/?area={area['id']}",
            account_id)

        resp = client.post("/api/v1/finance/categories/", {
            "name": "خوراک", "category_type": "expense",
            "area_id": area["id"]}, format="json")
        assert resp.status_code == 201, resp.content
        assert resp.data["area_id"] == area["id"]
        category_id = resp.data["id"]
        self._assert_filtered(
            client, f"/api/v1/finance/categories/?area_id={area['id']}",
            category_id)

        today = date.today().isoformat()
        resp = client.post("/api/v1/finance/transactions/", {
            "account_id": account_id, "amount": "250000",
            "transaction_type": "expense", "date": today,
            "description": "خرید", "area_id": area["id"],
            "category_id": category_id}, format="json")
        assert resp.status_code == 201, resp.content
        assert resp.data["area_id"] == area["id"]
        assert resp.data["area_name"] == "مالی من"
        txn_id = resp.data["id"]
        client.post("/api/v1/finance/transactions/expense/", {
            "account_id": account_id, "amount": "1000", "date": today,
            "area": other_area["id"]}, format="json")
        self._assert_filtered(
            client, f"/api/v1/finance/transactions/?area={area['id']}",
            txn_id)
        # Clear + reassign on PATCH.
        resp = client.patch(f"/api/v1/finance/transactions/{txn_id}/",
                            {"area_id": None}, format="json")
        assert resp.status_code == 200, resp.content
        assert resp.data["area_id"] is None
        resp = client.patch(f"/api/v1/finance/transactions/{txn_id}/",
                            {"area": area["id"]}, format="json")
        assert resp.data["area_id"] == area["id"]

        resp = client.post("/api/v1/finance/budgets/", {
            "name": "بودجه", "amount": "500000", "period": "monthly",
            "period_start": date.today().replace(day=1).isoformat(),
            "period_end": today, "area_id": area["id"]}, format="json")
        assert resp.status_code == 201, resp.content
        assert resp.data["area_id"] == area["id"]
        budget_id = resp.data["id"]
        self._assert_filtered(
            client, f"/api/v1/finance/budgets/?area={area['id']}",
            budget_id)

        resp = client.post("/api/v1/finance/envelopes/", {
            "name": "پاکت", "kind": "refill", "target_amount": "300000",
            "area_id": area["id"], "create_funding_task": False},
            format="json")
        assert resp.status_code == 201, resp.content
        assert resp.data["area_id"] == area["id"]
        assert resp.data["area_name"] == "مالی من"
        envelope_id = resp.data["id"]
        resp = client.get(f"/api/v1/finance/envelopes/?area={area['id']}")
        assert [e["id"] for e in resp.data] == [envelope_id]
        # Envelope PATCH with a foreign area is rejected.
        _, stranger = other_client
        foreign = make_area(stranger, "بیگانه")
        resp = client.patch(f"/api/v1/finance/envelopes/{envelope_id}/",
                            {"area_id": foreign["id"]}, format="json")
        assert resp.status_code in (400, 404)
        # Finance create with a foreign area is a 400 (existing pattern).
        resp = client.post("/api/v1/finance/accounts/", {
            "name": "X", "account_type": "cash",
            "area_id": foreign["id"]}, format="json")
        assert resp.status_code == 400


@pytest.mark.django_db
class TestAreaDetailAndProjectHub:
    def _scenario(self, client, user):
        from modules.finance.infrastructure.models import (
            Budget, Envelope, FinancialAccount, Transaction)
        from modules.goals.infrastructure.models import Goal
        from modules.habits.infrastructure.models import Habit
        from modules.notes.infrastructure.models import Note
        from modules.people.infrastructure.models import Contact
        from modules.planner.infrastructure.models import Task
        from modules.projects.infrastructure.models import (
            Milestone, Project)
        area = Area.objects.create(owner=user, name="مهاجرت من",
                                   color="#dc2626", icon="flight")
        project = Project.objects.create(
            owner=user, name="پروژه", area=area,
            budget=Decimal("10000000"), budget_currency="IRR")
        goal = Goal.objects.create(owner=user, title="هدف", area=area,
                                   project=project)
        Task.objects.create(owner=user, title="انجام‌شده", area=area,
                            project=project, status="done")
        Task.objects.create(owner=user, title="در حال انجام", area=area,
                            project=project, status="in_progress")
        Task.objects.create(owner=user, title="صف", project=project,
                            status="todo")
        Habit.objects.create(owner=user, title="عادت", area=area)
        Note.objects.create(owner=user, title="یادداشت", area=area,
                            project=project)
        contact = Contact.objects.create(owner=user, first_name="رفیق",
                                         area=area)
        account = FinancialAccount.objects.create(
            owner=user, name="حساب", area=area,
            current_balance=Decimal("20000000"))
        Transaction.objects.create(
            owner=user, account=account, amount=Decimal("5000000"),
            currency_code="IRR", transaction_type="income",
            date=date.today(), area=area, project=project,
            description="درآمد پروژه")
        Transaction.objects.create(
            owner=user, account=account, amount=Decimal("2500000"),
            currency_code="IRR", transaction_type="expense",
            date=date.today(), project=project,
            description="هزینه پروژه")  # legacy: area via project
        Budget.objects.create(
            owner=user, name="بودجه", amount=Decimal("4000000"),
            currency_code="IRR", period="monthly",
            period_start=date.today().replace(day=1),
            period_end=date.today(), area=area)
        Envelope.objects.create(
            owner=user, name="پاکت", target_amount=Decimal("1000000"),
            currency_code="IRR", area=area)
        Milestone.objects.create(owner=user, project=project,
                                 title="نقطه عطف", status="completed")
        Milestone.objects.create(owner=user, project=project,
                                 title="بعدی", status="not_started")
        from modules.attachments.infrastructure.models import Attachment
        Attachment.objects.create(
            owner=user, filename="doc.pdf", storage_key="k",
            entity_type="project", entity_id=project.id)
        from modules.relations.infrastructure.models import Link
        Link.objects.create(
            owner=user, source_type="project", source_id=project.id,
            target_type="contact", target_id=contact.id,
            relation_type="involves")
        return area, project, goal

    def test_area_detail_aggregate(self, client, user):
        area, project, _ = self._scenario(client, user)
        for suffix in ("detail", "aggregate", "rollup"):
            resp = client.get(f"/api/v1/core/areas/{area.id}/{suffix}/")
            assert resp.status_code == 200, resp.content
            data = resp.data
            assert data["area"]["name"] == "مهاجرت من"
            assert data["counts"]["projects"] == 1
            assert data["counts"]["project"] == 1  # legacy singular
            assert data["counts"]["goals"] == 1
            assert data["counts"]["tasks"] == 2
            assert data["counts"]["habits"] == 1
            assert data["counts"]["notes"] == 1
            assert data["counts"]["contacts"] == 1
            assert data["counts"]["accounts"] == 1
            assert data["counts"]["budgets"] == 1
            assert data["counts"]["envelopes"] == 1
            assert data["recent"]["projects"][0]["title"] == "پروژه"
            assert data["recent"]["tasks"]
            finance = data["finance"]
            assert finance["currency_code"] == "IRR"
            assert finance["income"] == "5000000.00"
            assert finance["expense"] == "2500000.00"
            assert finance["net"] == "2500000.00"
            assert finance["budget_total"] == "4000000.00"
            assert finance["envelope_target_total"] == "1000000.00"

    def test_project_hub_aggregate(self, client, user):
        area, project, goal = self._scenario(client, user)
        resp = client.get(f"/api/v1/projects/projects/{project.id}/hub/")
        assert resp.status_code == 200, resp.content
        data = resp.data
        assert data["project"]["area_id"] == str(area.id)
        money = data["money"]
        assert money["budget"] == "10000000.00"
        assert money["income"] == "5000000.00"
        assert money["expense"] == "2500000.00"
        assert money["net"] == "2500000.00"
        assert money["remaining"] == "7500000.00"
        assert money["budget_utilization_percent"] == 25.0
        assert money["currency_code"] == "IRR"
        assert data["tasks_by_status"]["done"] == 1
        assert data["tasks_by_status"]["in_progress"] == 1
        assert data["tasks_by_status"]["todo"] == 1
        assert data["counts"]["tasks"] == 3
        assert data["counts"]["goals"] == 1
        assert data["counts"]["people"] == 1
        assert data["counts"]["notes"] == 1
        assert data["counts"]["attachments"] == 1
        assert data["counts"]["milestones"] == 2
        assert data["counts"]["milestones_done"] == 1
        assert [m["title"] for m in data["milestones"]] == [
            "نقطه عطف", "بعدی"]
        assert data["goals"][0]["id"] == str(goal.id)
        assert data["attachments"][0]["filename"] == "doc.pdf"

    def test_transaction_and_note_create_with_project_link(
            self, client, user):
        area, project, _ = self._scenario(client, user)
        account_resp = client.get("/api/v1/finance/accounts/")
        account_id = items(account_resp)[0]["id"]
        resp = client.post("/api/v1/finance/transactions/expense/", {
            "account_id": account_id, "amount": "100000",
            "date": date.today().isoformat(),
            "project_id": str(project.id), "area_id": str(area.id)},
            format="json")
        assert resp.status_code == 201, resp.content
        assert resp.data["project_id"] == str(project.id)
        resp = client.post("/api/v1/notes/notes/", {
            "title": "یادداشت پروژه", "project_id": str(project.id),
            "area_id": str(area.id)}, format="json")
        assert resp.status_code == 201, resp.content
        assert resp.data["project_id"] == str(project.id)
        hub = client.get(f"/api/v1/projects/projects/{project.id}/hub/")
        assert hub.data["counts"]["notes"] == 2
        assert hub.data["money"]["expense"] == "2600000.00"


@pytest.mark.django_db
class TestAreaRoomDashboard:
    """Rich Area room: pulse, attention, KPIs, chart series."""

    def test_dashboard_real_data_and_owner_isolation(
            self, client, user, other_client):
        other, other_c = other_client
        area = Area.objects.create(
            owner=user, name="اتاق", description="توضیح حوزه")
        Task = django_apps.get_model("planner", "Task")
        Task.objects.create(
            owner=user, title="عقب‌افتاده", area=area, status="todo",
            due_date=timezone.now() - timedelta(days=3))
        Task.objects.create(
            owner=user, title="انجام‌شده", area=area, status="done",
            completed_at=timezone.now())
        # Another owner's rows in a same-named area must not leak in.
        other_area = Area.objects.create(owner=other, name="اتاق")
        Task.objects.create(
            owner=other, title="مال دیگری", area=other_area,
            status="todo", due_date=timezone.now() - timedelta(days=9))

        resp = client.get(f"/api/v1/core/areas/{area.id}/aggregate/")
        assert resp.status_code == 200, resp.content
        dash = resp.data["dashboard"]
        assert resp.data["area"]["description"] == "توضیح حوزه"
        assert dash["kpis"]["overdue_tasks"] == 1
        assert dash["kpis"]["done_tasks"] == 1
        assert dash["kpis"]["currency_code"] == "IRR"
        assert dash["pulse"]["score"] is not None
        assert dash["pulse"]["components"]
        kinds = [a["kind"] for a in dash["attention"]]
        assert "overdue_task" in kinds
        assert dash["next_action"]["kind"] == "overdue_task"
        assert len(dash["charts"]["weekly"]) == 12
        assert len(dash["charts"]["finance_months"]) == 6
        assert len(dash["charts"]["habit_heatmap"]) == 84
        assert dash["sections"]["tasks_open"][0]["overdue"] is True
        # Cross-owner detail is a 404, never the other user's room.
        assert other_c.get(
            f"/api/v1/core/areas/{area.id}/aggregate/").status_code == 404

    def test_empty_area_dashboard_is_honest(self, client, user):
        area = Area.objects.create(owner=user, name="خالی")
        resp = client.get(f"/api/v1/core/areas/{area.id}/aggregate/")
        dash = resp.data["dashboard"]
        assert dash["pulse"]["score"] is None
        assert dash["attention"] == []
        assert dash["next_action"] is None
        assert dash["kpis"]["open_tasks"] == 0
        assert dash["kpis"]["month_net"] == "0.00"

    def test_area_description_round_trips(self, client, user):
        created = make_area(client, "با توضیح", description="هدف این حوزه")
        assert created["description"] == "هدف این حوزه"
        resp = client.patch(
            f"/api/v1/core/areas/{created['id']}/",
            {"description": "توضیح تازه"}, format="json")
        assert resp.status_code == 200, resp.content
        assert resp.data["description"] == "توضیح تازه"
