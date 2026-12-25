"""Phase-4 scenario + contract tests.

Real-world scenario (spec phase 4): on the canvas, the migration path
anabin -> resume -> apply -> interview is drawn with dependency
edges; completing one card frees the next and notifies. The default
rules close the loops and fire idempotently. Plus one contract test
per remaining phase-4 feature (33, 45, 54, 61, 66, 67).
"""
from datetime import date, datetime, time, timedelta
from decimal import Decimal
from zoneinfo import ZoneInfo

import pytest
from django.utils import timezone
from rest_framework.test import APIClient

from modules.core.infrastructure.models import Tag, UserSettings
from modules.finance.infrastructure.models import (
    Category as FinanceCategory, Envelope, EnvelopeEntry,
    FinancialAccount, Transaction)
from modules.goals.infrastructure.models import Goal, KeyResult
from modules.habits.infrastructure.models import (
    Habit, HabitCompletionRecord)
from modules.notes.infrastructure.models import Note
from modules.notifications.infrastructure.models import Notification
from modules.people.infrastructure.models import Contact
from modules.planner.infrastructure.models import Task, TimeBlock
from modules.projects.infrastructure.models import Project
from modules.relations.infrastructure.models import Link, RuleRun
from shared.utilities.jalali import to_jalali, week_start_saturday

pytestmark = pytest.mark.django_db
TEHRAN = ZoneInfo("Asia/Tehran")
TODAY = timezone.localdate()


@pytest.fixture
def client(user):
    api = APIClient()
    api.force_authenticate(user=user)
    UserSettings.objects.update_or_create(
        owner=user, defaults={"timezone": "Asia/Tehran"})
    return api


def at(day, hour, minute=0):
    return datetime.combine(day, time(hour, minute), tzinfo=TEHRAN)


@pytest.fixture
def migration_path(user):
    project = Project.objects.create(
        owner=user, name="مهاجرت آلمان", status="in_progress")
    tasks = {}
    for key, title in [("anabin", "تأیید مدرک در anabin"),
                       ("resume", "رزومه آلمانی"),
                       ("apply", "اپلای شرکت‌ها"),
                       ("interview", "مصاحبه")]:
        tasks[key] = Task.objects.create(
            owner=user, title=title, status="todo", horizon="anytime",
            project=project)
    return project, tasks


def make_board(client, tasks):
    resp = client.post("/api/v1/relations/canvas/boards/", {
        "name": "نقشه استراتژی مهاجرت", "kind": "strategy",
        "cards": [
            {"key": key, "entity_type": "task",
             "entity_id": str(tasks[key].id), "x": i * 300, "y": 0}
            for i, key in enumerate(
                ["anabin", "resume", "apply", "interview"])],
        "edges": [
            {"source": "anabin", "target": "resume",
             "relation_type": "blocks", "label": "وابسته"},
            {"source": "resume", "target": "apply",
             "relation_type": "dependency", "label": "وابسته"},
            {"source": "apply", "target": "interview",
             "relation_type": "blocks", "label": "وابسته"},
        ],
    }, format="json")
    assert resp.status_code == 201, resp.content
    return resp.json()


def test_scenario_canvas_migration_path_frees_next(client, migration_path):
    _, tasks = migration_path
    board = make_board(client, tasks)
    assert board["card_count"] == 4 and board["edge_count"] == 3
    cards = {c["entity_id"]: c for c in board["cards"]}
    resume = cards[str(tasks["resume"].id)]
    anabin = cards[str(tasks["anabin"].id)]
    # Live cards: status read from the task, dependency state computed.
    assert resume["is_live"] and resume["status"] == "todo"
    assert resume["is_blocked"] and resume["blocked_by"] == [anabin["id"]]
    assert not anabin["is_blocked"]
    assert board["blocked_count"] == 3
    # Save suggests converting each labeled edge to a real Link.
    assert len(board["suggestions"]) == 3
    assert all(s["relation_type"] == "blocks"
               for s in board["suggestions"])
    # Convert one edge: a real blocks Link appears.
    edge = board["edges"][0]
    resp = client.post(
        f"/api/v1/relations/canvas/boards/{board['id']}"
        f"/edges/{edge['id']}/convert/", {}, format="json")
    assert resp.status_code == 200, resp.content
    assert resp.json()["converted"] and resp.json()["link_id"]
    assert Link.objects.filter(
        relation_type="blocks", source_id=tasks["anabin"].id,
        target_id=tasks["resume"].id).exists()
    # Positions persist through bulk save; suggestions shrink to 2.
    resp = client.post(
        f"/api/v1/relations/canvas/boards/{board['id']}/save/", {
            "viewport": {"x": 10, "y": 20, "zoom": 1.2},
            "cards": [{"id": anabin["id"], "x": 42, "y": 84}]},
        format="json")
    assert resp.status_code == 200, resp.content
    saved = resp.json()
    assert saved["viewport"]["zoom"] == 1.2
    assert next(c for c in saved["cards"]
                if c["id"] == anabin["id"])["x"] == 42
    assert len(saved["suggestions"]) == 2
    # Completing anabin frees resume (only) and notifies.
    resp = client.post(
        f"/api/v1/relations/canvas/boards/{board['id']}"
        f"/cards/{anabin['id']}/complete/", {}, format="json")
    assert resp.status_code == 200, resp.content
    result = resp.json()
    tasks["anabin"].refresh_from_db()
    assert tasks["anabin"].status == "done"
    assert [c["entity_id"] for c in result["freed_next"]] == [
        str(tasks["resume"].id)]
    assert result["notifications"] and result["notifications"][0]["created"]
    note = Notification.objects.get(kind="canvas")
    assert "رزومه" in note.title
    assert note.action["type"] == "open_card"
    assert note.context["board_id"] == board["id"]
    # Apply/interview are still blocked; board progress moved.
    board_after = result["board"]
    assert board_after["done_count"] == 1
    assert board_after["blocked_count"] == 2
    # CRUD: free-text card, edge label edit, card + board delete.
    resp = client.post(
        f"/api/v1/relations/canvas/boards/{board['id']}/cards/",
        {"title": "یادداشت آزاد", "x": 0, "y": 300}, format="json")
    assert resp.status_code == 201, resp.content
    free_card = resp.json()
    assert not free_card["is_live"]
    resp = client.patch(
        f"/api/v1/relations/canvas/edges/{edge['id']}/",
        {"label": "پیش‌نیاز"}, format="json")
    assert resp.json()["label"] == "پیش‌نیاز"
    assert client.delete(
        f"/api/v1/relations/canvas/cards/{free_card['id']}/"
    ).status_code == 204
    assert client.get("/api/v1/relations/canvas/boards/").json()
    assert client.delete(
        f"/api/v1/relations/canvas/boards/{board['id']}/"
    ).status_code == 204


def seed_rule_triggers(user):
    """One live trigger for (almost) every default rule."""
    goal = Goal.objects.create(
        owner=user, title="مهاجرت آلمان", status="in_progress")
    kr = KeyResult.objects.create(
        owner=user, goal=goal, title="اپلای انجام‌شده",
        target_value=Decimal("10"), current_value=Decimal("2"))
    done_task = Task.objects.create(
        owner=user, title="ارسال رزومه", status="done", goal=goal,
        completed_at=timezone.now())
    envelope = Envelope.objects.create(
        owner=user, name="سفر", target_amount=Decimal("1000000"))
    EnvelopeEntry.objects.create(
        owner=user, envelope=envelope, amount=Decimal("-500000"),
        kind="spend", date=TODAY)
    contact = Contact.objects.create(
        owner=user, first_name="معرف", last_name="آلمان",
        cadence_days=7,
        last_touch_at=timezone.now() - timedelta(days=30))
    habit = Habit.objects.create(
        owner=user, title="آلمانی روزانه", status="active",
        goal_target_value=30, start_date=TODAY - timedelta(days=30))
    for offset in (1, 2, 3):
        HabitCompletionRecord.objects.create(
            owner=user, habit=habit,
            completion_date=TODAY - timedelta(days=offset),
            status="failed")
    project = Project.objects.create(
        owner=user, name="پروژه تمام‌شده", status="completed")
    note = Note.objects.create(
        owner=user, title="یادداشت پروژه", project=project)
    deadline_task = Task.objects.create(
        owner=user, title="مهلت فردا", status="todo",
        due_date=timezone.now() + timedelta(days=1))
    return locals()


def test_rules_fire_idempotently(client, user):
    seeded = seed_rule_triggers(user)
    resp = client.get("/api/v1/relations/rules/")
    assert resp.status_code == 200, resp.content
    rules = resp.json()["rules"]
    assert len(rules) == 8 and all(r["enabled"] for r in rules)

    first = client.post("/api/v1/relations/rules/run/", {},
                        format="json").json()
    assert first["total_fired"] >= 6, first
    fired = {r["key"]: r["fired"] for r in first["results"]}
    assert fired["task_done_kr_log"] == 1
    assert fired["envelope_overspend_review"] == 1
    assert fired["contact_cadence_today"] == 1
    assert fired["habit_shrink_suggestion"] == 1
    assert fired["project_complete_archive_notes"] == 1
    assert fired["deadline_near_notification"] >= 1
    # Effects landed exactly once.
    seeded["kr"].refresh_from_db()
    assert seeded["kr"].current_value == Decimal("3")
    assert Task.objects.filter(
        owner=user, title__contains="بازبینی پاکت").count() == 1
    assert Task.objects.filter(
        owner=user, title__contains="تماس با",
        horizon="today").count() == 1
    seeded["note"].refresh_from_db()
    assert seeded["note"].archived_at is not None
    assert Notification.objects.filter(kind="habit_shrink").count() == 1

    second = client.post("/api/v1/relations/rules/run/", {},
                         format="json").json()
    assert second["total_fired"] == 0, second
    seeded["kr"].refresh_from_db()
    assert seeded["kr"].current_value == Decimal("3")  # not re-logged
    assert Task.objects.filter(
        owner=user, title__contains="بازبینی پاکت").count() == 1
    runs = client.get("/api/v1/relations/rules/runs/").json()
    assert runs["count"] == RuleRun.objects.filter(owner=user).count() >= 6

    # Toggle + config validation; no generic builder.
    resp = client.post("/api/v1/relations/rules/deadline_near_notification"
                       "/toggle/", {}, format="json")
    assert resp.json()["enabled"] is False
    resp = client.patch(
        "/api/v1/relations/rules/deadline_near_notification/",
        {"enabled": True, "config": {"task_days": 5}}, format="json")
    assert resp.json()["config"]["task_days"] == 5
    assert client.patch(
        "/api/v1/relations/rules/deadline_near_notification/",
        {"config": {"bogus": 1}}, format="json").status_code == 400
    assert client.get(
        "/api/v1/relations/rules/no_such_rule/").status_code == 404


def test_estimate_bias_and_pad(client, user):
    project = Project.objects.create(owner=user, name="مهاجرت")
    tag = Tag.objects.create(owner=user, name="آلمانی")
    for i in range(3):
        task = Task.objects.create(
            owner=user, title=f"تسک {i}", status="done", project=project,
            estimated_duration=timedelta(minutes=60),
            actual_duration=timedelta(minutes=120),
            completed_at=timezone.now())
        task.tags.add(tag)
    resp = client.get("/api/v1/planner/estimate-bias/")
    assert resp.status_code == 200, resp.content
    data = resp.json()
    assert data["overall"]["bias_ratio"] == 2.0
    assert data["overall"]["direction"] == "underestimate"
    assert data["by_project"][0]["project_id"] == str(project.id)
    assert data["by_tag"][0]["name"] == "آلمانی"
    pad = client.post("/api/v1/planner/estimate-pad/", {
        "estimate_minutes": 60, "project_id": str(project.id)},
        format="json").json()
    assert pad["pad_factor"] == 2.0 and pad["padded_minutes"] == 120
    assert pad["based_on"] == "project" and pad["sample_count"] == 3


def test_habit_shrink_suggestion_apply_dismiss(client, user):
    habit = Habit.objects.create(
        owner=user, title="آلمانی", status="active",
        goal_target_value=30, start_date=TODAY - timedelta(days=30))
    for offset in (1, 2, 3):
        HabitCompletionRecord.objects.create(
            owner=user, habit=habit,
            completion_date=TODAY - timedelta(days=offset),
            status="failed")
    resp = client.get(
        f"/api/v1/habits/habits/{habit.id}/shrink-suggestion/")
    assert resp.status_code == 200, resp.content
    suggestion = resp.json()
    assert suggestion["suggested"]
    assert suggestion["consecutive_misses"] == 3
    assert suggestion["suggested_target_value"] == 15
    assert client.get("/api/v1/habits/shrink-suggestions/").json(
        )["count"] == 1
    applied = client.post(
        f"/api/v1/habits/habits/{habit.id}/shrink-suggestion/apply/",
        {}, format="json").json()
    assert applied["goal_target_value"] == 15
    dismissed = client.post(
        f"/api/v1/habits/habits/{habit.id}/shrink-suggestion/dismiss/",
        {"days": 7}, format="json").json()
    assert dismissed["suggestion"]["suggested"] is False


def test_finance_age_sankey_treemap(client, user):
    project = Project.objects.create(owner=user, name="مهاجرت آلمان")
    account = FinancialAccount.objects.create(
        owner=user, name="بانک", currency_code="IRR",
        current_balance=Decimal("8000000"))
    salary = FinanceCategory.objects.create(
        owner=user, name="حقوق", category_type="income")
    food = FinanceCategory.objects.create(
        owner=user, name="خوراک", category_type="expense")
    Transaction.objects.create(
        owner=user, account=account, category=salary,
        amount=Decimal("10000000"), currency_code="IRR",
        transaction_type="income", date=TODAY - timedelta(days=40),
        description="حقوق")
    spend = Transaction.objects.create(
        owner=user, account=account, category=food, project=project,
        amount=Decimal("2000000"), currency_code="IRR",
        transaction_type="expense", date=TODAY - timedelta(days=10),
        description="ترجمه مدرک")
    envelope = Envelope.objects.create(
        owner=user, name="مهاجرت", target_amount=Decimal("5000000"))
    EnvelopeEntry.objects.create(
        owner=user, envelope=envelope, amount=Decimal("3000000"),
        kind="allocation", date=TODAY - timedelta(days=20))
    EnvelopeEntry.objects.create(
        owner=user, envelope=envelope, amount=Decimal("-2000000"),
        kind="spend", date=TODAY - timedelta(days=10),
        transaction=spend)

    age = client.get("/api/v1/finance/age-of-money/").json()
    assert age["currency_code"] == "IRR"
    assert age["average_age_days"] == 30.0  # 40d-old income, spent 10d ago
    assert age["unspent_amount"] == "8000000.00"
    assert age["buffer_days"] is not None

    sankey = client.get("/api/v1/finance/sankey/").json()
    layers = {n["layer"] for n in sankey["nodes"]}
    assert layers == {0, 1, 2}
    assert sankey["total_income_irr"] == "10000000.00"
    assert sankey["unassigned_irr"] == "7000000.00"
    envelope_links = [l for l in sankey["links"]
                      if l["target"].startswith("envelope:")]
    assert envelope_links and envelope_links[0]["value"] == "3000000.00"
    income_out = sum(Decimal(l["value"]) for l in sankey["links"]
                     if l["source"].startswith("income:"))
    assert income_out == Decimal("10000000")

    treemap = client.get(
        "/api/v1/finance/treemap/?group_by=project").json()
    assert treemap["total_irr"] == "2000000.00"
    assert treemap["children"][0]["name"] == "مهاجرت آلمان"
    assert treemap["children"][0]["percent"] == 100.0
    assert treemap["children"][0]["children"][0]["name"] == "خوراک"
    area_map = client.get("/api/v1/finance/treemap/?group_by=area").json()
    assert area_map["children"][0]["name"] == "بدون حوزه"


def test_notification_intelligence_quiet_digest(client, user):
    # Quiet window covering all day: 00:00-23:59 local.
    resp = client.patch("/api/v1/notifications/settings/", {
        "quiet_hours_enabled": True, "quiet_start": "00:00",
        "quiet_end": "23:59", "morning_digest_enabled": True},
        format="json")
    assert resp.status_code == 200, resp.content
    assert resp.json()["in_quiet_window"] is True
    from modules.notifications.application.services import notify
    task = Task.objects.create(owner=user, title="تسک", status="todo")
    quiet_note, _ = notify(
        user, kind="task_due", title="تسک نزدیک", entity_type="task",
        entity_id=task.id, url=f"/planner/tasks/{task.id}",
        dedupe_key="test-quiet")
    assert quiet_note.deliver_after is not None and quiet_note.bundled
    assert quiet_note.action["type"] == "complete_task"
    urgent, _ = notify(
        user, kind="reminder", title="فوری", priority="high",
        dedupe_key="test-urgent")
    assert urgent.deliver_after is None  # high priority never deferred
    listed = client.get("/api/v1/notifications/?deliverable=true").json()
    titles = [item["title"] for item in listed["items"]]
    assert "فوری" in titles and "تسک نزدیک" not in titles
    counts = client.get("/api/v1/notifications/unread_count/").json()
    assert counts["deferred_count"] >= 1
    # Morning digest bundles unread once per day.
    digest = client.post("/api/v1/notifications/digest/generate/",
                         {"force": True}, format="json").json()
    assert digest["generated"] and digest["total"] >= 2
    again = client.post("/api/v1/notifications/digest/generate/",
                        {"force": True}, format="json").json()
    assert again["generated"] is False
    quiet_note.refresh_from_db()
    assert quiet_note.bundled and quiet_note.digest_date == TODAY
    preview = client.get("/api/v1/notifications/digest/").json()
    assert preview["settings"]["quiet_start"] == "00:00"


def test_daily_correlation_and_heatmap(client, user):
    habit = Habit.objects.create(
        owner=user, title="آلمانی روزانه", status="active",
        start_date=TODAY - timedelta(days=60))
    # German done exactly on days with a 2h evening block.
    for offset in range(1, 15):
        day = TODAY - timedelta(days=offset)
        done = offset % 2 == 0
        HabitCompletionRecord.objects.create(
            owner=user, habit=habit, completion_date=day,
            status="completed" if done else "failed")
        if done:
            TimeBlock.objects.create(
                owner=user, title="آلمانی عصر", kind="habit",
                start=at(day, 19), end=at(day, 21),
                timezone="Asia/Tehran", is_completed=True)
    resp = client.get("/api/v1/analytics/daily-summary/correlation/"
                      "?days=30")
    assert resp.status_code == 200, resp.content
    cards = {c["key"]: c for c in resp.json()["cards"]}
    german = cards["german_vs_evening"]
    assert german["correlation"] is not None
    assert german["correlation"] > 0.8
    assert german["sample_days"] >= 10

    jalali_year = to_jalali(TODAY)[0]
    heatmap = client.get(
        f"/api/v1/analytics/heatmap/?jalali_year={jalali_year}"
        "&metric=habit_score").json()
    assert heatmap["jalali_year"] == jalali_year
    assert len(heatmap["months"]) == 12
    assert len(heatmap["cells"]) in (365, 366)
    assert heatmap["active_days"] >= 7
    assert max(c["level"] for c in heatmap["cells"]) == 4


def test_plan_adherence_score_trend_disable(client, user):
    week_start = week_start_saturday(TODAY)
    task = Task.objects.create(
        owner=user, title="تسک هفته", status="done",
        due_date=at(week_start + timedelta(days=1), 18),
        completed_at=timezone.now())
    Task.objects.create(
        owner=user, title="تسک انجام‌نشده", status="todo",
        due_date=at(week_start + timedelta(days=2), 18))
    TimeBlock.objects.create(
        owner=user, task=task, kind="task", start=at(week_start, 19),
        end=at(week_start, 21), timezone="Asia/Tehran",
        is_completed=True)
    TimeBlock.objects.create(
        owner=user, title="بلاک از دست‌رفته", kind="focus",
        start=at(week_start + timedelta(days=1), 19),
        end=at(week_start + timedelta(days=1), 21),
        timezone="Asia/Tehran", is_completed=False)
    habit = Habit.objects.create(
        owner=user, title="آلمانی", status="active",
        start_date=week_start - timedelta(days=30))
    HabitCompletionRecord.objects.create(
        owner=user, habit=habit, completion_date=week_start,
        status="completed")
    HabitCompletionRecord.objects.create(
        owner=user, habit=habit,
        completion_date=week_start + timedelta(days=1), status="failed")

    resp = client.get(
        f"/api/v1/analytics/plan-adherence/?date={TODAY}&weeks=4")
    assert resp.status_code == 200, resp.content
    data = resp.json()
    assert data["enabled"] is True
    # blocks 50% kept, tasks 50%, habits 50% -> score 50.
    assert data["score"] == 50.0
    assert len(data["trend"]) == 4 and len(data["sparkline"]) == 4
    assert data["current"]["planned_block_minutes"] == 240

    disabled = client.post("/api/v1/analytics/plan-adherence/settings/",
                           {"enabled": False}, format="json").json()
    assert disabled["enabled"] is False
    off = client.get("/api/v1/analytics/plan-adherence/").json()
    assert off["enabled"] is False and off["score"] is None
    forced = client.get(
        "/api/v1/analytics/plan-adherence/?force=true").json()
    assert forced["score"] == 50.0
