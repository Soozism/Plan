"""Phase-3 scenario + contract tests.

Real-world scenario (spec phase 3): next week is blocked out for
German / open-source / personal project; Wednesday is overcommitted
and flagged *before* it happens; the Germany goal is deadline-at-risk
because remaining estimate exceeds free capacity. Plus one contract
test per remaining phase-3 feature.
"""
from datetime import date, datetime, time, timedelta
from decimal import Decimal
from zoneinfo import ZoneInfo

import pytest
from django.utils import timezone
from rest_framework.test import APIClient

from modules.core.infrastructure.models import Area, UserSettings
from modules.finance.infrastructure.models import (
    Envelope, FinancialAccount, Transaction)
from modules.goals.infrastructure.models import Goal, KeyResult
from modules.habits.infrastructure.models import Habit, HabitCompletionRecord
from modules.notes.infrastructure.models import Note
from modules.people.infrastructure.models import (
    Contact, ContactGroup, Interaction)
from modules.planner.infrastructure.models import (
    CalendarEvent, Task, TaskDependency, TimeBlock)
from modules.projects.infrastructure.models import Project
from modules.relations.infrastructure.models import Link
from shared.utilities.jalali import from_jalali, to_jalali

pytestmark = pytest.mark.django_db
TEHRAN = ZoneInfo("Asia/Tehran")
SATURDAY = date(2027, 1, 2)          # next Jalali week starts here
WEDNESDAY = SATURDAY + timedelta(days=4)


@pytest.fixture
def client(user):
    api = APIClient()
    api.force_authenticate(user=user)
    return api


def at(day, hour, minute=0):
    return datetime.combine(day, time(hour, minute), tzinfo=TEHRAN)


@pytest.fixture
def scenario(user):
    UserSettings.objects.update_or_create(
        owner=user, defaults={"timezone": "Asia/Tehran",
                              "daily_capacity_minutes": 300})
    area = Area.objects.create(owner=user, name="مهاجرت آلمان")
    project = Project.objects.create(
        owner=user, name="مهاجرت آلمان", status="in_progress", area=area,
        outcome="جاب آفر آلمان", start_date=at(SATURDAY, 9),
        target_date=at(date(2027, 6, 1), 18))
    life = Goal.objects.create(
        owner=user, title="زندگی در آلمان", horizon="life", area=area,
        project=project, target_date=date(2028, 3, 20))
    year = Goal.objects.create(
        owner=user, title="مهاجرت در ۱۴۰۶", horizon="year",
        parent_goal=life, project=project, jalali_year=1406,
        target_date=date(2027, 6, 1))
    quarter = Goal.objects.create(
        owner=user, title="آلمان Q4 ۱۴۰۵", horizon="quarter",
        parent_goal=year, project=project, jalali_year=1405,
        jalali_quarter=4, target_date=date(2027, 2, 1))
    kr = KeyResult.objects.create(
        owner=user, goal=quarter, title="اپلای", target_value=Decimal("10"),
        current_value=Decimal("2"), weight=2)
    habit = Habit.objects.create(
        owner=user, title="آلمانی روزانه", status="active", goal=quarter,
        area=area, start_date=date(2026, 12, 1))
    german = Task.objects.create(
        owner=user, title="آلمانی B1", status="todo", horizon="anytime",
        project=project, goal=quarter, priority="high",
        start_date=at(SATURDAY, 19), due_date=at(date(2027, 2, 1), 18),
        estimated_duration=timedelta(hours=180))
    opensource = Task.objects.create(
        owner=user, title="اپن‌سورس Haystack", status="todo",
        horizon="anytime", project=project, goal=quarter,
        start_date=at(SATURDAY + timedelta(days=2), 19),
        due_date=at(date(2027, 2, 1), 18),
        estimated_duration=timedelta(hours=120))
    personal = Task.objects.create(
        owner=user, title="پروژه شخصی", status="todo", horizon="anytime",
        due_date=at(WEDNESDAY, 23), estimated_duration=timedelta(hours=3))
    # Next-week blocks; Wednesday: 2h German + 2h open-source +
    # 1.5h personal = 5.5h > 5h capacity -> overcommit.
    blocks = {}
    for key, task, day, start, end in [
            ("sat_german", german, SATURDAY, (19, 0), (21, 0)),
            ("mon_os", opensource, SATURDAY + timedelta(days=2),
             (19, 0), (21, 0)),
            ("wed_german", german, WEDNESDAY, (18, 0), (20, 0)),
            ("wed_os", opensource, WEDNESDAY, (20, 0), (22, 0)),
            ("wed_personal", personal, WEDNESDAY, (22, 0), (23, 30))]:
        blocks[key] = TimeBlock.objects.create(
            owner=user, task=task, kind="task",
            start=at(day, *start), end=at(day, *end),
            timezone="Asia/Tehran")
    return locals()


def test_scenario_wednesday_overcommit_flagged_before(client, scenario):
    resp = client.get(f"/api/v1/planner/workload/?date={SATURDAY}")
    assert resp.status_code == 200, resp.content
    data = resp.json()
    wed = next(d for d in data["days"] if d["date"] == str(WEDNESDAY))
    assert wed["planned_minutes"] == 330
    assert wed["capacity_minutes"] == 300
    assert wed["is_over"] and wed["status"] == "red"
    assert wed["jalali"]["label"] == "%04d-%02d-%02d" % to_jalali(WEDNESDAY)
    assert str(WEDNESDAY) in data["overcommitted_days"]
    assert data["overcommit"][0]["suggestions"]  # move proposal
    # Hourly calendar shows the same, in advance.
    resp = client.get(
        f"/api/v1/planner/hourly-calendar/?date={SATURDAY}&days=7")
    days = resp.json()["days"]
    wed = next(d for d in days if d["date"] == str(WEDNESDAY))
    assert wed["is_over"] and len(wed["blocks"]) == 3
    assert resp.json()["overcommit"]


def test_scenario_germany_goal_deadline_at_risk(client, scenario):
    resp = client.get(f"/api/v1/planner/deadline-risks/?date={SATURDAY}")
    assert resp.status_code == 200, resp.content
    risks = resp.json()["at_risk"]
    goal_risk = next(r for r in risks if r["entity_type"] == "goal"
                     and r["id"] == str(scenario["quarter"].id))
    assert goal_risk["deadline_at_risk"]
    assert goal_risk["remaining_estimate_minutes"] == 300 * 60
    assert goal_risk["remaining_estimate_minutes"] > \
        goal_risk["free_capacity_minutes"]
    assert goal_risk["deficit_minutes"] > 0


def test_gantt_critical_path_and_shift_proposal(client, scenario, user):
    a = Task.objects.create(
        owner=user, title="anabin", status="todo",
        start_date=at(SATURDAY, 9), due_date=at(SATURDAY + timedelta(4), 18))
    b = Task.objects.create(
        owner=user, title="رزومه", status="todo",
        start_date=at(SATURDAY + timedelta(4), 9),
        due_date=at(SATURDAY + timedelta(9), 18))
    c = Task.objects.create(
        owner=user, title="اپلای", status="todo",
        start_date=at(SATURDAY + timedelta(9), 9),
        due_date=at(SATURDAY + timedelta(45), 18))
    TaskDependency.objects.create(owner=user, predecessor=a, successor=b)
    TaskDependency.objects.create(owner=user, predecessor=b, successor=c)
    resp = client.get("/api/v1/planner/gantt/")
    assert resp.status_code == 200, resp.content
    data = resp.json()
    types = {i["type"] for i in data["items"]}
    assert {"project", "goal", "task"} <= types
    assert data["jalali_months"] and data["critical_path"]
    crit = {i["id"] for i in data["items"] if i["is_critical"]}
    assert {str(a.id), str(b.id), str(c.id)} <= crit
    assert any(e["relation_type"] == "blocks" for e in data["edges"])
    # Drag anabin +10 days: dependents cascade in the proposal only.
    resp = client.post("/api/v1/planner/gantt/shift/", {
        "entity_type": "task", "id": str(a.id), "delta_days": 10},
        format="json")
    shifts = {s["id"]: s for s in resp.json()["shifts"]}
    assert shifts[str(a.id)]["delta_days"] == 10
    assert shifts[str(b.id)]["delta_days"] > 0
    assert shifts[str(c.id)]["delta_days"] > 0
    a.refresh_from_db()
    assert a.start_date.date() == SATURDAY  # proposal did not apply
    resp = client.post("/api/v1/planner/gantt/shift/", {
        "entity_type": "task", "id": str(a.id), "delta_days": 10,
        "apply": True}, format="json")
    assert resp.json()["applied"]
    a.refresh_from_db()
    assert a.start_date.date() == SATURDAY + timedelta(days=10)


def test_time_block_conflicts_move_and_titled_block(client, scenario):
    block = scenario["blocks"]["wed_german"]
    resp = client.get("/api/v1/planner/time-blocks/conflicts/", {
        "start": at(WEDNESDAY, 19).isoformat(),
        "end": at(WEDNESDAY, 21).isoformat()})
    assert resp.json()["has_conflicts"]
    # Drag onto the open-source block without force -> 409 + conflicts.
    resp = client.post(f"/api/v1/planner/time-blocks/{block.id}/move/", {
        "start": at(WEDNESDAY, 20).isoformat(),
        "end": at(WEDNESDAY, 22).isoformat()}, format="json")
    assert resp.status_code == 409, resp.content
    resp = client.post(f"/api/v1/planner/time-blocks/{block.id}/move/", {
        "start": at(WEDNESDAY, 20).isoformat(),
        "end": at(WEDNESDAY, 22).isoformat(), "dry_run": True},
        format="json")
    assert resp.status_code == 200 and resp.json()["conflicts"]
    # Titled focus block with no task.
    resp = client.post("/api/v1/planner/time-blocks/", {
        "title": "تمرکز عمیق", "kind": "focus",
        "start": at(SATURDAY, 8).isoformat(),
        "end": at(SATURDAY, 9).isoformat()}, format="json")
    assert resp.status_code == 201, resp.content
    assert resp.json()["title"] == "تمرکز عمیق"
    assert resp.json()["task_id"] is None


def test_goal_tree_confidence_and_kr_checkin(client, scenario):
    kr = scenario["kr"]
    resp = client.post(f"/api/v1/goals/key-results/{kr.id}/checkins/", {
        "date": str(SATURDAY), "confidence": 0.55, "note": "کند شده"},
        format="json")
    assert resp.status_code == 201, resp.content
    assert resp.json()["check_in"]["confidence_band"] == "at_risk"
    # Same week re-post updates, not duplicates.
    client.post(f"/api/v1/goals/key-results/{kr.id}/checkins/", {
        "date": str(SATURDAY + timedelta(days=2)), "confidence": 0.8},
        format="json")
    resp = client.get(f"/api/v1/goals/key-results/{kr.id}/checkins/")
    assert len(resp.json()["series"]) == 1
    assert resp.json()["sparkline"] == [0.8]
    resp = client.get("/api/v1/goals/tree/")
    tree = resp.json()["tree"]
    life = next(n for n in tree if n["id"] == str(scenario["life"].id))
    assert life["horizon"] == "life"
    year = life["children"][0]
    quarter = year["children"][0]
    assert year["horizon"] == "year" and quarter["horizon"] == "quarter"
    assert quarter["quarter_label"] == "1405 Q4"
    assert quarter["key_results"][0]["confidence"] == 0.8
    assert quarter["projects"] and quarter["habits"]


def test_graph_depth2_and_orphans_graph(client, scenario, user):
    orphan = Task.objects.create(owner=user, title="یتیم", status="todo")
    resp = client.get("/api/v1/relations/graph/", {
        "entity_type": "goal", "entity_id": str(scenario["quarter"].id),
        "depth": 2})
    assert resp.status_code == 200, resp.content
    node_types = {n["type"] for n in resp.json()["nodes"]}
    assert {"goal", "project", "habit", "task"} <= node_types
    assert resp.json()["edges"]
    resp = client.get("/api/v1/relations/graph/orphans/")
    assert resp.status_code == 200
    assert any(n["id"] == str(orphan.id)
               for n in resp.json()["degree_zero"])


def test_daily_page_aggregate_and_free_text(client, scenario, user):
    HabitCompletionRecord.objects.create(
        owner=user, habit=scenario["habit"], completion_date=WEDNESDAY,
        status="completed")
    account = FinancialAccount.objects.create(
        owner=user, name="بانک", currency_code="IRR",
        current_balance=Decimal("10000000"))
    Transaction.objects.create(
        owner=user, account=account, amount=Decimal("500000"),
        currency_code="IRR", transaction_type="expense", date=WEDNESDAY,
        description="ترجمه مدرک", project=scenario["project"])
    contact = Contact.objects.create(owner=user, first_name="معرف")
    Interaction.objects.create(
        owner=user, contact=contact, title="تماس",
        occurred_at=at(WEDNESDAY, 12))
    jalali = "%04d-%02d-%02d" % to_jalali(WEDNESDAY)
    resp = client.get(f"/api/v1/core/daily-page/?jalali={jalali}")
    assert resp.status_code == 200, resp.content
    data = resp.json()
    assert data["date"] == str(WEDNESDAY)
    assert len(data["blocks"]) == 3
    assert data["summary"]["habits_done"] == 1
    assert data["summary"]["spent_irr"] == "500000.00"
    assert data["summary"]["people_touched"] == 1
    resp = client.put("/api/v1/core/daily-page/", {
        "date": str(WEDNESDAY), "free_text": "روز شلوغی بود",
        "energy": 3}, format="json")
    assert resp.json()["free_text"] == "روز شلوغی بود"
    assert resp.json()["journal"] == "روز شلوغی بود"


def test_area_balance_radar(client, scenario):
    jy, jm, _ = to_jalali(WEDNESDAY)
    resp = client.get(
        f"/api/v1/core/areas/balance/?jalali_year={jy}&jalali_month={jm}")
    assert resp.status_code == 200, resp.content
    rows = resp.json()["areas"]
    migration = next(r for r in rows if r["name"] == "مهاجرت آلمان")
    assert migration["block_minutes"] > 0
    assert migration["radar_value"] == 100.0
    assert not migration["neglected"]


def test_weekly_rollover_xn_idempotent(client, scenario, user):
    stale = Task.objects.create(
        owner=user, title="مانده هفته قبل", status="todo", horizon="today",
        start_date=at(SATURDAY - timedelta(days=3), 19),
        due_date=at(SATURDAY - timedelta(days=2), 18))
    resp = client.post("/api/v1/planner/weekly-cycle/rollover/",
                       {"date": str(SATURDAY)}, format="json")
    rolled = {r["id"]: r for r in resp.json()["rolled"]}
    assert rolled[str(stale.id)]["rollover_count"] == 1
    assert rolled[str(stale.id)]["rolled_label"] == "×1"
    resp = client.post("/api/v1/planner/weekly-cycle/rollover/",
                       {"date": str(SATURDAY)}, format="json")
    rolled = {r["id"]: r for r in resp.json()["rolled"]}
    assert rolled[str(stale.id)]["rollover_count"] == 1  # idempotent


def test_rituals_morning_capacity_and_evening(client, scenario):
    german, personal = scenario["german"], scenario["personal"]
    resp = client.post("/api/v1/planner/rituals/morning/", {
        "date": str(WEDNESDAY),
        "task_ids": [str(german.id), str(personal.id)],
        "estimates": {str(german.id): 240, str(personal.id): 180}},
        format="json")
    assert resp.status_code == 200, resp.content
    check = resp.json()["capacity_check"]
    assert check["selected_minutes"] == 420
    assert check["overcommitted"] and check["excess_minutes"] >= 120
    resp = client.post("/api/v1/planner/rituals/evening/", {
        "date": str(WEDNESDAY), "completed_task_ids": [str(personal.id)],
        "rollover_task_ids": [str(german.id)], "energy": 2,
        "note": "فردا آلمانی اول"}, format="json")
    assert resp.status_code == 200, resp.content
    assert resp.json()["rolled_tasks"][0]["rolled_label"] == "×1"
    personal.refresh_from_db()
    assert personal.status == "done"
    resp = client.get(f"/api/v1/planner/rituals/?date={WEDNESDAY}")
    assert resp.json()["morning"] and resp.json()["evening"]


def test_auto_schedule_personal_window_deterministic(client, scenario, user):
    task = Task.objects.create(
        owner=user, title="تمرین مصاحبه", status="todo", horizon="anytime",
        priority="high", due_date=at(SATURDAY + timedelta(days=6), 23),
        estimated_duration=timedelta(hours=2))
    payload = {"task_ids": [str(task.id)], "from_date": str(SATURDAY),
               "to_date": str(SATURDAY + timedelta(days=6))}
    first = client.post("/api/v1/planner/auto-schedule/propose/",
                        payload, format="json").json()
    second = client.post("/api/v1/planner/auto-schedule/propose/",
                         payload, format="json").json()
    assert first["proposals"] == second["proposals"]  # deterministic
    proposal = first["proposals"][0]
    start = datetime.fromisoformat(proposal["start"]).astimezone(TEHRAN)
    # Personal window: not inside Sat-Wed 09:00-18:00 work.
    assert not (start.weekday() in (5, 6, 0, 1, 2)
                and 9 <= start.hour < 18)
    assert first["overcommitted_days"] == [str(WEDNESDAY)]
    assert not first["applied"]
    applied = client.post("/api/v1/planner/auto-schedule/propose/",
                          {**payload, "apply": True}, format="json").json()
    assert applied["applied"] and applied["blocks"][0]["task_id"] == \
        str(task.id)


def test_recurring_tasks_and_occurrence_status(client, scenario, user):
    resp = client.post("/api/v1/planner/recurring-tasks/", {
        "title": "آلمانی صبحگاهی", "frequency": "weekly",
        "weekdays": [5, 0, 2], "start_date": str(SATURDAY),
        "time_of_day": "08:00", "duration_minutes": 45,
        "goal_id": str(scenario["quarter"].id)}, format="json")
    assert resp.status_code == 201, resp.content
    template_id = resp.json()["id"]
    resp = client.post(
        f"/api/v1/planner/recurring-tasks/{template_id}/generate/",
        {"from_date": str(SATURDAY),
         "to_date": str(SATURDAY + timedelta(days=13))}, format="json")
    assert resp.json()["generated"] == 6  # Sat/Mon/Wed x2 weeks
    resp = client.post(
        f"/api/v1/planner/recurring-tasks/{template_id}/generate/",
        {"from_date": str(SATURDAY),
         "to_date": str(SATURDAY + timedelta(days=13))}, format="json")
    assert resp.json()["generated"] == 0  # idempotent
    resp = client.post("/api/v1/planner/occurrences/status/", {
        "source_type": "recurring_task", "source_id": template_id,
        "occurrence_date": str(SATURDAY), "status": "done"}, format="json")
    assert resp.json()["status"] == "done"
    task = Task.objects.get(id=resp.json()["task_id"])
    assert task.status == "done"
    # Calendar event occurrences with per-occurrence status.
    event = CalendarEvent.objects.create(
        owner=user, title="کلاس آلمانی", start=at(SATURDAY, 19),
        end=at(SATURDAY, 20), recurrence_rule="FREQ=WEEKLY;COUNT=4")
    resp = client.get(
        f"/api/v1/planner/calendar/{event.id}/occurrences/"
        f"?from={SATURDAY}&to={SATURDAY + timedelta(days=30)}")
    assert resp.json()["count"] == 4
    client.post("/api/v1/planner/occurrences/status/", {
        "source_type": "calendar_event", "source_id": str(event.id),
        "occurrence_date": str(SATURDAY + timedelta(days=7)),
        "status": "skipped"}, format="json")
    resp = client.get(
        f"/api/v1/planner/calendar/{event.id}/occurrences/"
        f"?from={SATURDAY}&to={SATURDAY + timedelta(days=30)}")
    statuses = [o["status"] for o in resp.json()["occurrences"]]
    assert statuses == ["pending", "skipped", "pending", "pending"]


def test_project_health_kpi(client, scenario):
    project = scenario["project"]
    for offset, health in [(0, "on_track"), (7, "at_risk")]:
        resp = client.post(
            f"/api/v1/projects/projects/{project.id}/health-checkins/", {
                "date": str(SATURDAY + timedelta(days=offset)),
                "health": health, "note": "یادداشت"}, format="json")
        assert resp.status_code == 201, resp.content
    resp = client.get(
        f"/api/v1/projects/projects/{project.id}/health-checkins/")
    assert resp.json()["sparkline"] == [5, 3]
    assert resp.json()["current_health"] == "at_risk"
    resp = client.post("/api/v1/goals/kpis/", {
        "name": "ساعت آلمانی هفتگی", "unit": "ساعت",
        "area_id": str(scenario["area"].id), "target_value": "10",
        "value": "6", "date": str(SATURDAY)}, format="json")
    assert resp.status_code == 201, resp.content
    kpi = resp.json()
    assert kpi["current_value"] == "6.00" and kpi["on_target"] is False
    resp = client.post(f"/api/v1/goals/kpis/{kpi['id']}/readings/", {
        "value": "11", "date": str(SATURDAY + timedelta(days=7))},
        format="json")
    assert resp.json()["on_target"] is True
    assert resp.json()["sparkline"] == [6.0, 11.0]


def test_person_events_dual_birthday_groups_network(client, scenario, user):
    contact = Contact.objects.create(
        owner=user, first_name="سارا", last_name="برلین",
        birthday=date(1995, 1, 5), birthday_calendar="both")
    resp = client.get(
        f"/api/v1/people/person-events/?days=30&date={SATURDAY}")
    birthdays = [e for e in resp.json()["events"]
                 if e["event_type"] == "birthday"
                 and e["contact_id"] == str(contact.id)]
    assert birthdays and birthdays[0]["birthday"]["next_gregorian"]
    assert birthdays[0]["birthday"]["next_jalali"]
    assert birthdays[0]["birthday"]["jalali_label"]
    resp = client.post(f"/api/v1/people/contacts/{contact.id}/person-events/",
                       {"event_type": "job_change", "date": str(SATURDAY),
                        "old_value": "شرکت الف", "new_value": "شرکت ب"},
                       format="json")
    assert resp.status_code == 201, resp.content
    assert resp.json()["calendar_event_id"]  # unified twin
    resp = client.get(
        f"/api/v1/people/person-events/?days=30&date={SATURDAY}")
    assert any(e["event_type"] == "job_change" and e["trigger"]
               for e in resp.json()["events"])
    group = ContactGroup.objects.create(owner=user, name="برلین")
    resp = client.post(f"/api/v1/people/contact-groups/{group.id}/members/",
                       {"contact_ids": [str(contact.id)]}, format="json")
    assert resp.json()["member_count"] == 1
    resp = client.get("/api/v1/people/network-graph/")
    assert any(n["type"] == "contact_group" for n in resp.json()["nodes"])
    assert any(e["relation_type"] == "member_of"
               for e in resp.json()["edges"])


def test_zero_based_envelopes_sinking_cover(client, scenario, user):
    account = FinancialAccount.objects.create(
        owner=user, name="بانک", currency_code="IRR",
        current_balance=Decimal("100000000"))
    Transaction.objects.create(
        owner=user, account=account, amount=Decimal("50000000"),
        currency_code="IRR", transaction_type="income", date=SATURDAY,
        description="حقوق")
    account.current_balance += Decimal("50000000")
    account.save()
    resp = client.get("/api/v1/finance/zero-based/")
    assert resp.json()["unassigned_irr"] == "150000000.00"
    # Save-by envelope linked to the Germany KR; monthly share auto,
    # funding task created in the planner.
    save_by = from_jalali(1406, 3, 31)
    resp = client.post("/api/v1/finance/envelopes/", {
        "name": "مهاجرت", "kind": "save_by", "target_amount": "120000000",
        "save_by_date": str(save_by),
        "goal_id": str(scenario["quarter"].id),
        "key_result_id": str(scenario["kr"].id)}, format="json")
    assert resp.status_code == 201, resp.content
    envelope = resp.json()
    assert Decimal(envelope["monthly_share"]) > 0
    assert envelope["funding_task"]["created"]
    assert Task.objects.filter(
        id=envelope["funding_task"]["id"]).exists()
    # Sinking fund for Nowruz travel.
    resp = client.post("/api/v1/finance/envelopes/", {
        "name": "سفر نوروز", "kind": "sinking",
        "target_amount": "30000000",
        "save_by_date": str(from_jalali(1406, 1, 1))}, format="json")
    sinking = resp.json()
    assert Decimal(sinking["monthly_share"]) > 0
    # Allocation flow on income reduces unassigned Rial.
    resp = client.post("/api/v1/finance/allocations/", {
        "allocations": [{"envelope_id": envelope["id"],
                         "amount": "20000000"},
                        {"envelope_id": sinking["id"],
                         "amount": "10000000"}]}, format="json")
    assert resp.status_code == 201, resp.content
    assert resp.json()["unassigned_after_irr"] == "120000000.00"
    # Overspend the sinking fund, then cover from migration envelope.
    resp = client.post(f"/api/v1/finance/envelopes/{sinking['id']}/spend/",
                       {"amount": "14000000"}, format="json")
    assert resp.json()["is_overspent"]
    assert resp.json()["overspent_amount"] == "4000000.00"
    resp = client.post(f"/api/v1/finance/envelopes/{sinking['id']}/cover/",
                       {"from_envelope_id": envelope["id"]}, format="json")
    assert resp.status_code == 201, resp.content
    assert resp.json()["envelope"]["balance"] == "0.00"
    assert resp.json()["tradeoff"]["source_balance_after"] == \
        "16000000.00"
    assert resp.json()["tradeoff"]["estimated_delay_months"] >= 1
    # Over-allocation is rejected.
    resp = client.post("/api/v1/finance/allocations/", {
        "allocations": [{"envelope_id": envelope["id"],
                         "amount": "999999999"}]}, format="json")
    assert resp.status_code == 400


def test_note_convert_and_capture_triage(client, scenario, user):
    account = FinancialAccount.objects.create(
        owner=user, name="بانک", currency_code="IRR",
        current_balance=Decimal("50000000"))
    note = Note.objects.create(
        owner=user, title="ترجمه مدرک", para_bucket="inbox",
        content="برای [[مهاجرت آلمان]] مبلغ ۲ میلیون تومان "
                "تا 1405-11-15 پرداخت شود")
    resp = client.post(f"/api/v1/notes/{note.id}/convert/",
                       {"target_type": "expense"}, format="json")
    assert resp.status_code == 201, resp.content
    data = resp.json()
    assert data["converted_type"] == "transaction"
    assert data["parsed"]["amount_irr"] == "20000000.00"  # 2M Toman
    assert data["entity"]["amount"] == "20000000.00"
    tx = Transaction.objects.get(id=data["converted_id"])
    assert str(tx.project_id) == str(scenario["project"].id)
    note.refresh_from_db()
    assert note.archived_at is not None
    # Capture: classification + triage to task with parsed date.
    resp = client.post("/api/v1/core/capture/", {
        "text": "باید رزومه را تا 1405-11-20 ارسال کنم"}, format="json")
    assert resp.status_code == 201, resp.content
    item = resp.json()
    assert item["kind"] == "task"
    assert item["parsed"]["jalali_date"]["label"] == "1405-11-20"
    resp = client.get("/api/v1/core/capture/inbox/")
    assert resp.json()["count"] == 1 and resp.json()["rules"]
    resp = client.post(f"/api/v1/core/capture/{item['id']}/triage/",
                       {"action": "convert"}, format="json")
    assert resp.json()["converted_type"] == "task"
    assert Task.objects.filter(id=resp.json()["converted_id"]).exists()
    resp = client.get("/api/v1/core/capture/inbox/")
    assert resp.json()["count"] == 0
    # Expense capture classification.
    resp = client.post("/api/v1/core/capture/", {
        "text": "خرید کتاب آلمانی ۵۰۰ هزار تومان"}, format="json")
    assert resp.json()["kind"] == "expense"
    assert resp.json()["parsed"]["amount_irr"] == "5000000.00"
