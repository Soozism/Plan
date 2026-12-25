"""Phase-2 real-world scenario tests.

Saturday week board (Jalali Sat-Fri), drag-equivalent board move,
overdue contact + budget alert on the same board, Dey habit heatmap,
plus contract tests for every phase-2 feature.
"""
from datetime import date, datetime, time, timedelta
from decimal import Decimal

import pytest
from django.utils import timezone
from rest_framework.test import APIClient

from modules.attachments.infrastructure.models import Attachment
from modules.core.infrastructure.models import UserSettings
from modules.finance.infrastructure.models import (
    Budget, FinancialAccount, Payee, RecurringTransaction, Transaction)
from modules.goals.infrastructure.models import Goal, KeyResult
from modules.habits.infrastructure.models import Habit, HabitCompletionRecord
from modules.notes.infrastructure.models import Note
from modules.notifications.infrastructure.models import Notification
from modules.people.infrastructure.models import (
    Contact, ContactEvent, Interaction)
from modules.planner.infrastructure.models import (
    CalendarEvent, Task, TaskDependency)
from modules.projects.infrastructure.models import Milestone, Project
from modules.relations.infrastructure.models import Link
from shared.utilities.jalali import from_jalali, to_jalali, week_start_saturday

pytestmark = pytest.mark.django_db

SATURDAY = date(2026, 12, 19)  # a Saturday; 1405-09-28


@pytest.fixture
def client(user):
    api = APIClient()
    api.force_authenticate(user=user)
    return api


def aware(d, hour=9):
    return timezone.make_aware(datetime.combine(d, time(hour)))


@pytest.fixture
def scenario(user):
    """Germany-migration Saturday: project/goal/habit/contact/budget."""
    project = Project.objects.create(
        owner=user, name="مهاجرت آلمان", status="in_progress",
        outcome="جاب آفر آلمان گرفته شده", budget=Decimal("50000000"),
        budget_currency="IRR", target_date=aware(date(2027, 6, 1)))
    goal = Goal.objects.create(
        owner=user, title="آلمان", status="in_progress", project=project,
        outcome="زندگی و کار در آلمان", target_date=date(2027, 6, 1))
    habit = Habit.objects.create(
        owner=user, title="آلمانی روزانه", status="active", kind="build",
        cue="بعد از صبحانه", routine_stack="morning", goal=goal,
        start_date=date(2026, 11, 1))
    kr_auto = KeyResult.objects.create(
        owner=user, goal=goal, title="پایبندی آلمانی",
        target_value=Decimal("80"), current_value=Decimal("0"),
        source_type="habit_adherence", source_id=habit.id, weight=2)
    KeyResult.objects.create(
        owner=user, goal=goal, title="اپلای", target_value=Decimal("10"),
        current_value=Decimal("5"), weight=1)
    contact = Contact.objects.create(
        owner=user, first_name="معرف", last_name="برلین",
        cadence_days=14, cadence_tier="close",
        last_touch_at=aware(SATURDAY - timedelta(days=30)),
        birthday=date(1990, 12, 21))
    account = FinancialAccount.objects.create(
        owner=user, name="بانک", currency_code="IRR",
        current_balance=Decimal("100000000"))
    payee = Payee.objects.create(owner=user, name="مترجم", contact=contact)
    budget = Budget.objects.create(
        owner=user, name="مهاجرت", amount=Decimal("1000000"),
        currency_code="IRR", period="monthly",
        period_start=date(2026, 12, 1), period_end=date(2026, 12, 31),
        project=project, goal=goal, alert_threshold=Decimal("0.80"))
    expense = Transaction.objects.create(
        owner=user, account=account, payee=payee,
        amount=Decimal("900000"), currency_code="IRR",
        transaction_type="expense", date=SATURDAY,
        description="ترجمه مدارک", project=project, goal=goal,
        contact=contact)
    milestone = Milestone.objects.create(
        owner=user, project=project, title="مدارک آماده",
        status="in_progress", due_date=aware(SATURDAY + timedelta(days=3)))
    blocker = Task.objects.create(
        owner=user, title="گرفتن مدرک زبان", status="todo",
        horizon="today", project=project, milestone=milestone,
        start_date=aware(SATURDAY), due_date=aware(SATURDAY, 18))
    blocked = Task.objects.create(
        owner=user, title="ارسال رزومه", status="todo", horizon="today",
        project=project, milestone=milestone,
        start_date=aware(SATURDAY, 10), due_date=aware(SATURDAY, 20))
    TaskDependency.objects.create(
        owner=user, predecessor=blocker, successor=blocked)
    Link.objects.create(
        owner=user, source_type="task", source_id=blocked.id,
        target_type="contact", target_id=contact.id,
        relation_type="waiting_on", role="معرف")
    event = CalendarEvent.objects.create(
        owner=user, title="جلسه با معرف", start=aware(SATURDAY, 11),
        end=aware(SATURDAY, 12), event_type="meeting")
    # Contact deliberately not on the event: cadence is overdue.
    for offset in range(20):
        HabitCompletionRecord.objects.create(
            owner=user, habit=habit,
            completion_date=SATURDAY - timedelta(days=offset),
            status="completed")
    return locals()


class TestSaturdayWeekBoard:
    def test_week_board_saturday_overdue_contact_and_budget_alert(
            self, client, scenario):
        assert SATURDAY.weekday() == 5  # Saturday
        assert week_start_saturday(SATURDAY) == SATURDAY
        response = client.get("/api/v1/planner/week-board/",
                              {"date": SATURDAY.isoformat()})
        assert response.status_code == 200, response.content
        data = response.data
        assert len(data["days"]) == 7
        first, last = data["days"][0], data["days"][-1]
        assert first["date"] == "2026-12-19"
        assert last["date"] == "2026-12-25"  # Friday
        assert first["weekday_index"] == 0 and last["weekday_index"] == 6
        assert first["jalali"]["label"] == "1405-09-28"
        titles = [t["title"] for t in first["tasks"]]
        assert "گرفتن مدرک زبان" in titles and "ارسال رزومه" in titles
        assert any(h["title"] == "آلمانی روزانه" for h in first["habits"])
        assert any(e["title"] == "جلسه با معرف" for e in first["events"])
        assert first["promises"], "waiting_on promise on the board"
        # Overdue contact + budget alert on the same board / first column.
        assert data["overdue_contacts"]
        assert data["overdue_contacts"][0]["cadence_status"] == "overdue"
        assert first["overdue_contacts"] == data["overdue_contacts"]
        assert data["budget_alerts"]
        assert data["budget_alerts"][0]["funding_status"] == "near_limit"
        assert first["budget_alerts"] == data["budget_alerts"]
        assert data["settings"]["habit_active_cap"] == 7
        assert data["settings"]["work_days"] == [5, 6, 0, 1, 2]

    def test_drag_equivalent_board_move_and_blocked_next_actions(
            self, client, scenario):
        blocked = scenario["blocked"]
        response = client.get("/api/v1/planner/tasks/next-actions/")
        assert response.status_code == 200, response.content
        ids = [t["id"] for t in response.data]
        assert str(blocked.id) not in ids
        assert str(scenario["blocker"].id) in ids

        board = client.get("/api/v1/relations/board/",
                           {"module": "tasks", "group_by": "status"})
        assert board.status_code == 200, board.content
        keys = [c["key"] for c in board.data["columns"]]
        assert "todo" in keys and "in_progress" in keys
        card = next(c for c in board.data["cards"]
                    if c["id"] == str(blocked.id))
        assert card["is_blocked"] is True
        assert card["people"][0]["role"] == "معرف"

        moved = client.post("/api/v1/relations/board/move/", {
            "module": "tasks", "id": str(blocked.id),
            "group_by": "status", "value": "in_progress",
            "board_order": 3}, format="json")
        assert moved.status_code == 200, moved.content
        assert moved.data["status"] == "in_progress"
        blocked.refresh_from_db()
        assert blocked.status == "in_progress" and blocked.board_order == 3

        moved = client.post("/api/v1/relations/board/move/", {
            "module": "tasks", "id": str(blocked.id),
            "group_by": "horizon", "value": "evening"}, format="json")
        assert moved.data["horizon"] == "evening"

        bad = client.post("/api/v1/relations/board/move/", {
            "module": "people", "id": str(scenario["contact"].id),
            "group_by": "cadence_status", "value": "ok"}, format="json")
        assert bad.status_code == 400


class TestHabitHeatmapDey:
    def test_heatmap_dey_freeze_rest_strength_xp(self, client, user, scenario):
        habit = scenario["habit"]
        dey1 = from_jalali(1405, 10, 1)
        assert to_jalali(dey1) == (1405, 10, 1)
        HabitCompletionRecord.objects.create(
            owner=user, habit=habit, completion_date=dey1, status="completed")
        HabitCompletionRecord.objects.create(
            owner=user, habit=habit, completion_date=dey1 + timedelta(days=1),
            status="skipped", is_freeze=True)
        HabitCompletionRecord.objects.create(
            owner=user, habit=habit, completion_date=dey1 + timedelta(days=2),
            status="skipped", is_rest=True)
        response = client.get(f"/api/v1/habits/habits/{habit.id}/heatmap/",
                              {"year_jalali": 1405})
        assert response.status_code == 200, response.content
        data = response.data
        assert data["jalali_year"] == 1405
        dey = next(m for m in data["months"] if m["month"] == 10)
        assert dey["month_name"] == "دی"
        by_label = {c["jalali_label"]: c for c in dey["cells"]}
        assert by_label["1405-10-01"]["status"] == "completed"
        assert by_label["1405-10-02"]["status"] == "freeze"
        assert by_label["1405-10-03"]["status"] == "rest"
        assert 0 < data["strength"] <= 1

        detail = client.get(f"/api/v1/habits/habits/{habit.id}/")
        assert detail.status_code == 200, detail.content
        assert detail.data["kind"] == "build"
        assert detail.data["cue"] == "بعد از صبحانه"
        assert detail.data["routine_stack"] == "morning"
        assert detail.data["strength"] > 0
        assert detail.data["xp"] >= 200  # 21 completions x 10
        assert detail.data["goal_id"] == str(scenario["goal"].id)


class TestMoneyPeopleGoal:
    def test_money_attached_and_payee_contact(self, client, scenario):
        project = client.get(
            f"/api/v1/projects/projects/{scenario['project'].id}/")
        assert project.status_code == 200, project.content
        assert project.data["outcome"] == "جاب آفر آلمان گرفته شده"
        assert project.data["money"]["spent"] == "900000.00"
        grouping = project.data["milestones"]
        assert grouping[0]["tasks_total"] == 2
        assert grouping[0]["progress_percent"] == 0

        contact = client.get(
            f"/api/v1/people/contacts/{scenario['contact'].id}/")
        assert contact.status_code == 200, contact.content
        assert contact.data["cadence_days"] == 14
        assert contact.data["cadence_status"] in ("overdue", "due_this_week")
        assert contact.data["next_due"]
        assert contact.data["last_touch"]

        # Payee = Contact: create from contact only, idempotent.
        created = client.post("/api/v1/finance/payees/",
                              {"contact_id": str(scenario["contact"].id)},
                              format="json")
        assert created.status_code == 201, created.content
        assert created.data["id"] == str(scenario["payee"].id)
        assert created.data["contact_id"] == str(scenario["contact"].id)

        txn = client.get(
            f"/api/v1/finance/transactions/{scenario['expense'].id}/")
        assert txn.data["project_id"] == str(scenario["project"].id)
        assert txn.data["goal_id"] == str(scenario["goal"].id)
        assert txn.data["contact_id"] == str(scenario["contact"].id)
        assert txn.data["payee_contact_id"] == str(scenario["contact"].id)

        budget = client.get(
            f"/api/v1/finance/budgets/{scenario['budget'].id}/")
        assert budget.data["funding_status"] == "near_limit"
        assert budget.data["alert"] is True
        assert budget.data["goal_id"] == str(scenario["goal"].id)

    def test_involvement_role_and_timeline_unification(
            self, client, user, scenario):
        created = client.post("/api/v1/relations/involvements/", {
            "entity_type": "project",
            "entity_id": str(scenario["project"].id),
            "contact_id": str(scenario["contact"].id),
            "role": "منتور"}, format="json")
        assert created.status_code in (200, 201), created.content
        listed = client.get("/api/v1/relations/involvements/", {
            "entity_type": "project",
            "entity_id": str(scenario["project"].id)})
        assert any(p["role"] == "منتور" for p in listed.data)

        event = client.post("/api/v1/people/contact-events/", {
            "contact": str(scenario["contact"].id),
            "title": "تماس پیگیری", "event_type": "meeting",
            "start": aware(SATURDAY, 15).isoformat(),
            "end": aware(SATURDAY, 16).isoformat(),
            "timezone": "Asia/Tehran", "all_day": False,
            "location": "", "source": "confirmed"}, format="json")
        assert event.status_code == 201, event.content
        assert event.data["calendar_event_id"]
        twin = CalendarEvent.objects.get(id=event.data["calendar_event_id"])
        assert twin.source == "contact_event"
        assert list(twin.contacts.all()) == [scenario["contact"]]

        Interaction.objects.create(
            owner=user, contact=scenario["contact"], title="پیام",
            interaction_type="message", occurred_at=aware(SATURDAY, 17))
        timeline = client.get(
            f"/api/v1/people/contacts/{scenario['contact'].id}/timeline/")
        assert timeline.status_code == 200, timeline.content
        kinds = [i["kind"] for i in timeline.data["items"]]
        assert "interaction" in kinds and "calendar_event" in kinds
        # ContactEvent twin is not duplicated in the timeline.
        titles = [i["title"] for i in timeline.data["items"]]
        assert titles.count("تماس پیگیری") == 1

    def test_kr_auto_source_and_goal_strict(self, client, scenario):
        goal = client.get(f"/api/v1/goals/goals/{scenario['goal'].id}/")
        assert goal.status_code == 200, goal.content
        assert goal.data["outcome"] == "زندگی و کار در آلمان"
        assert goal.data["strict"]["valid"] is True

        krs = client.get("/api/v1/goals/key-results/",
                         {"goal_id": str(scenario["goal"].id)})
        assert krs.status_code == 200, krs.content
        items = (krs.data.get("results") or krs.data.get("items")
                 if isinstance(krs.data, dict) else krs.data)
        auto = next(k for k in items if k["source_type"] == "habit_adherence")
        assert auto["source_id"] == str(scenario["habit"].id)
        assert float(auto["computed_current"]) > 0

        bad = client.post("/api/v1/goals/goals/", {
            "title": "هدف ناقص", "strict": True,
            "key_results": [{"title": "فقط یکی", "target_value": "1"}]},
            format="json")
        assert bad.status_code == 400, bad.content
        bad_score = client.post("/api/v1/goals/goals/", {
            "title": "امتیاز بد", "score": "1.5"}, format="json")
        assert bad_score.status_code == 400


class TestBoardsViewsOrphans:
    def test_saved_view_smart_filter_and_orphans(self, client, user, scenario):
        Note.objects.create(owner=user, title="یادداشت بی‌جا",
                            content="x", para_bucket="inbox")
        created = client.post("/api/v1/core/saved-views/", {
            "module": "tasks", "name": "امروز مسدود",
            "filter_json": {"all": [
                {"field": "horizon", "op": "in",
                 "value": ["today", "evening"]},
                {"field": "is_blocked", "op": "truthy", "value": True}]},
            "sort": "-priority", "layout": "board",
            "group_by": "status"}, format="json")
        assert created.status_code == 201, created.content
        view_id = created.data["id"]
        applied = client.get(f"/api/v1/core/saved-views/{view_id}/apply/")
        assert applied.status_code == 200, applied.content
        titles = [c["title"] for c in applied.data["cards"]]
        assert titles == ["ارسال رزومه"]

        smart = client.get("/api/v1/relations/smart-filter/", {
            "module": "tasks",
            "filter": '{"horizon": "today"}'})
        assert smart.status_code == 200, smart.content
        assert smart.data["total"] >= 2

        orphans = client.get("/api/v1/relations/orphans/")
        assert orphans.status_code == 200, orphans.content
        assert orphans.data["counts"]["notes_unfiled"] >= 1
        assert "contacts_overdue" in orphans.data["groups"]

        deleted = client.delete(f"/api/v1/core/saved-views/{view_id}/")
        assert deleted.status_code == 204

    def test_settings_defaults(self, client):
        response = client.get("/api/v1/core/settings/me/")
        assert response.status_code == 200, response.content
        assert response.data["habit_active_cap"] == 7
        assert response.data["work_days"] == [5, 6, 0, 1, 2]
        assert response.data["scheduling_windows"]["work"]["start"] == "09:00"
        assert response.data["scheduling_windows"]["awake"]["end"] == "01:00"


class TestHabitCapNotesFinance:
    def test_habit_cap_waitlist(self, client, user):
        UserSettings.objects.update_or_create(
            owner=user, defaults={"habit_active_cap": 2})
        for index in range(3):
            response = client.post("/api/v1/habits/habits/", {
                "title": f"عادت {index}", "kind": "build",
                "cue": "صبح", "routine_stack": "morning"}, format="json")
            assert response.status_code == 201, response.content
        habits = Habit.objects.filter(owner=user)
        assert habits.filter(status="active", waitlisted=False).count() == 2
        assert habits.filter(waitlisted=True).count() == 1
        waitlist = client.get("/api/v1/habits/habits/waitlist/")
        assert len(waitlist.data) == 1

    def test_notes_para_template_auto_archive(self, client, user, scenario):
        templates = client.get("/api/v1/notes/templates/")
        assert templates.status_code == 200, templates.content
        kinds = [t["template_type"] for t in templates.data["templates"]]
        assert "meeting" in kinds and "weekly_review" in kinds

        created = client.post("/api/v1/notes/from-template/", {
            "template_type": "meeting", "title": "جلسه مهاجرت",
            "project_id": str(scenario["project"].id)}, format="json")
        assert created.status_code == 201, created.content
        assert created.data["para_bucket"] == "project"
        assert created.data["template_type"] == "meeting"
        note_id = created.data["id"]

        Note.objects.filter(id=note_id).update(
            content="## اکشن‌ها\n- [ ] ارسال مدارک\n- [ ] رزرو وقت سفارت")
        actions = client.post(f"/api/v1/notes/{note_id}/action-items/",
                              {}, format="json")
        assert actions.status_code == 201, actions.content
        assert actions.data["created"] == 2

        scenario["project"].status = "completed"
        scenario["project"].save(update_fields=["status"])
        archived = client.post("/api/v1/notes/auto-archive/", {},
                               format="json")
        assert archived.data["archived"] >= 1
        note = Note.objects.get(id=note_id)
        assert note.para_bucket == "archive" and note.archived_at

    def test_recurring_catch_up_idempotent(self, client, user, scenario):
        recurring = RecurringTransaction.objects.create(
            owner=user, name="اشتراک آلمانی",
            account=scenario["account"], amount=Decimal("500000"),
            currency_code="IRR", transaction_type="expense",
            frequency="FREQ=MONTHLY", next_date=date(2026, 10, 19),
            status="active", project=scenario["project"],
            goal=scenario["goal"], contact=scenario["contact"],
            payee=scenario["payee"])
        response = client.post(
            f"/api/v1/finance/recurring-transactions/{recurring.id}/catch-up/",
            {"as_of": "2026-12-19"}, format="json")
        assert response.status_code == 200, response.content
        assert response.data["generated"] == 3  # Oct, Nov, Dec
        generated = Transaction.objects.filter(recurring_template=recurring)
        assert generated.count() == 3
        assert all(t.project_id == scenario["project"].id
                   for t in generated)
        again = client.post(
            f"/api/v1/finance/recurring-transactions/{recurring.id}/catch-up/",
            {"as_of": "2026-12-19"}, format="json")
        assert again.data["generated"] == 0
        due = client.get("/api/v1/finance/recurring-transactions/due/",
                         {"as_of": "2027-01-20"})
        assert due.data["count"] >= 1
        unreconciled = client.get("/api/v1/finance/reconciliations/unreconciled/")
        assert unreconciled.data["count"] >= 3
        journal = client.get("/api/v1/finance/journal-entries/catch-up/")
        assert journal.status_code == 200


class TestDashboardChartsSearchCelery:
    def test_dashboard_kpi_and_charts(self, client, scenario):
        dashboard = client.get("/api/v1/analytics/dashboard/",
                               {"date": SATURDAY.isoformat()})
        assert dashboard.status_code == 200, dashboard.content
        cards = {c["key"]: c for c in dashboard.data["kpi_cards"]}
        assert {"tasks_completed", "open_tasks", "habit_strength_avg",
                "spent", "net_worth", "budget_alerts",
                "contacts_overdue"} <= set(cards)
        for card in cards.values():
            assert len(card["sparkline"]) == 14
            assert "delta" in card and "value" in card
        assert dashboard.data["jalali"]["label"] == "1405-09-28"

        cashflow = client.get("/api/v1/analytics/charts/cashflow/", {
            "from": "2026-12-01", "to": "2026-12-31",
            "group_by": "jalali_month"})
        assert cashflow.status_code == 200, cashflow.content
        assert cashflow.data["points"]
        assert cashflow.data["currency_code"] == "IRR"
        by_project = client.get(
            "/api/v1/analytics/charts/spend-by-project/",
            {"from": "2026-12-01", "to": "2026-12-31"})
        assert by_project.data["points"][0]["name"] == "مهاجرت آلمان"
        by_category = client.get(
            "/api/v1/analytics/charts/spend-by-category/",
            {"from": "2026-12-01", "to": "2026-12-31"})
        assert by_category.status_code == 200
        net_worth = client.get("/api/v1/analytics/charts/net-worth/", {
            "from": "2026-12-15", "to": "2026-12-19"})
        assert len(net_worth.data["points"]) == 5
        age = client.get("/api/v1/analytics/charts/age-of-money/", {
            "from": "2026-12-01", "to": "2026-12-31"})
        assert "average_age_days" in age.data

    def test_search_complete_ranked_type_filter(self, client, user, scenario):
        Attachment.objects.create(
            owner=user, filename="رزومه-آلمان.pdf",
            content_type="application/pdf", storage_key="x",
            entity_type="project", entity_id=scenario["project"].id,
            description="رزومه")
        Interaction.objects.create(
            owner=user, contact=scenario["contact"], title="رزومه را فرستادم",
            interaction_type="message", occurred_at=aware(SATURDAY))
        response = client.get("/api/v1/search/", {"q": "رزومه"})
        assert response.status_code == 200, response.content
        types = {r["type"] for r in response.data["results"]}
        assert {"task", "attachment", "interaction"} <= types
        scores = [r["score"] for r in response.data["results"]]
        assert scores == sorted(scores, reverse=True)

        finance = client.get("/api/v1/search/", {
            "q": "ترجمه", "types": "transaction,event"})
        assert {r["type"] for r in finance.data["results"]} == {"transaction"}
        event = client.get("/api/v1/search/", {
            "q": "جلسه", "type": "event"})
        assert event.data["results"][0]["type"] == "event"
        unknown = client.get("/api/v1/search/", {
            "q": "x", "types": "nope"})
        assert unknown.status_code == 400

    def test_celery_tasks_notifications_summary_archive(
            self, client, user, scenario):
        from modules.notifications.tasks import (
            auto_archive_task, daily_summary_task,
            generate_notifications_task, rollover_tasks_task)

        stale = Task.objects.create(
            owner=user, title="کار دیروز", status="todo", horizon="today",
            start_date=aware(date.today() - timedelta(days=2)))
        rolled = rollover_tasks_task.apply().get()
        assert rolled["rolled_over"] >= 1
        stale.refresh_from_db()
        assert stale.rollover_count == 1
        rollover_tasks_task.apply().get()
        stale.refresh_from_db()
        assert stale.rollover_count == 1  # once per day

        HabitCompletionRecord.objects.filter(
            habit=scenario["habit"], completion_date=SATURDAY).delete()
        result = generate_notifications_task.apply(
            args=[SATURDAY.isoformat()]).get()
        assert result["total"] > 0
        kinds = set(Notification.objects.filter(owner=user).values_list(
            "kind", flat=True))
        assert {"habit", "budget", "birthday", "contact_cadence",
                "milestone"} <= kinds
        before = Notification.objects.filter(owner=user).count()
        generate_notifications_task.apply(args=[SATURDAY.isoformat()]).get()
        assert Notification.objects.filter(owner=user).count() == before

        summary = daily_summary_task.apply(
            args=[SATURDAY.isoformat()]).get()
        assert summary["summaries"] == 1
        listed = client.get("/api/v1/core/daily-summaries/")
        assert listed.status_code == 200, listed.content
        items = (listed.data.get("results") or listed.data.get("items")
                 if isinstance(listed.data, dict) else listed.data)
        assert items[0]["jalali_label"] == "1405-09-28"
        assert items[0]["spent_irr"] == "900000.00"

        Note.objects.create(owner=user, title="نوت پروژه",
                            project=scenario["project"],
                            para_bucket="project")
        scenario["project"].status = "completed"
        scenario["project"].save(update_fields=["status"])
        archived = auto_archive_task.apply().get()
        assert archived["notes_archived"] >= 1
