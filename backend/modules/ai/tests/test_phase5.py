"""Phase 5 (62 AI agent, 64 voice) scenario tests.

Scenario: 08:00 day-plan proposal under awake/work constraints, user
tweaks + accepts, blocks land in the calendar; weekly review cites
real entities; approvals really execute (reject = no-op).
"""
from datetime import datetime, time, timedelta
from zoneinfo import ZoneInfo

import pytest
from django.core.files.uploadedfile import SimpleUploadedFile
from django.utils import timezone

from modules.core.infrastructure.models import UserSettings
from modules.goals.infrastructure.models import Goal
from modules.habits.infrastructure.models import (
    Habit, HabitCompletionRecord)
from modules.notes.infrastructure.models import Note
from modules.planner.infrastructure.models import Task, TimeBlock
from modules.projects.infrastructure.models import Project
from modules.relations.infrastructure.models import ActivityEvent, Link
from modules.voice.infrastructure.models import Transcription

TEHRAN = ZoneInfo("Asia/Tehran")
AI = "/api/v1/ai/"


def next_saturday():
    today = timezone.now().astimezone(TEHRAN).date()
    return today + timedelta(days=(5 - today.weekday()) % 7 or 7)


@pytest.fixture
def client(authenticated_client, user):
    UserSettings.objects.update_or_create(
        owner=user, defaults={"timezone": "Asia/Tehran"})
    return authenticated_client


@pytest.mark.django_db
def test_scenario_day_plan_tweak_accept_blocks_in_calendar(client, user):
    saturday = next_saturday()  # work day Sat-Wed 09:00-18:00
    due = datetime.combine(saturday, time(20, 0), tzinfo=TEHRAN)
    resume = Task.objects.create(
        owner=user, title="ارسال رزومه به شرکت X", status="todo",
        priority="high", due_date=due,
        estimated_duration=timedelta(minutes=60))
    Task.objects.create(
        owner=user, title="تمرین آلمانی", status="todo",
        due_date=due, estimated_duration=timedelta(minutes=45))
    Habit.objects.create(owner=user, title="آلمانی روزانه",
                         status="active", current_streak=3)

    resp = client.post(f"{AI}day-plan/",
                       {"date": saturday.isoformat()}, format="json")
    assert resp.status_code == 201, resp.content
    plan = resp.json()
    assert plan["mode"] == "local_rule_based"
    assert plan["constraints"]["is_work_day"] is True
    work = plan["constraints"]["work_windows"][0]
    assert work["start"][11:16] == "09:00"
    assert work["end"][11:16] == "18:00"
    awake = plan["constraints"]["awake_windows"][0]
    assert awake["start"][11:16] == "08:00"
    # Task blocks never overlap work 09-18 and stay inside awake.
    task_blocks = [b for b in plan["blocks"] if b["kind"] == "task"]
    assert task_blocks
    for block in task_blocks:
        start = datetime.fromisoformat(block["start"])
        end = datetime.fromisoformat(block["end"])
        work_start = datetime.fromisoformat(work["start"])
        work_end = datetime.fromisoformat(work["end"])
        assert end <= work_start or start >= work_end
        assert block["citations"][0]["type"] == "task"
    assert any(i["kind"] == "habit" for i in plan["items"])
    assert TimeBlock.objects.filter(owner=user).count() == 0

    # User tweak: move the resume block to 19:00-20:00, keep the rest.
    items = []
    for item in plan["items"]:
        item = dict(item)
        if item.get("task_id") == str(resume.id):
            item["start"] = datetime.combine(
                saturday, time(19, 0), tzinfo=TEHRAN).isoformat()
            item["end"] = datetime.combine(
                saturday, time(20, 0), tzinfo=TEHRAN).isoformat()
        items.append(item)
    resp = client.post(f"{AI}day-plan/{plan['id']}/accept/",
                       {"items": items}, format="json")
    assert resp.status_code == 200, resp.content
    accepted = resp.json()
    assert accepted["status"] == "accepted"
    assert accepted["created_count"] >= 2  # work + task blocks

    blocks = TimeBlock.objects.filter(owner=user, task=resume)
    assert blocks.count() == 1
    assert blocks.first().start.astimezone(TEHRAN).hour == 19
    assert TimeBlock.objects.filter(owner=user, kind="work").exists()
    # Blocks are visible through the calendar time-blocks API.
    listing = client.get("/api/v1/planner/time-blocks/").json()
    rows = listing.get("items") or listing.get("results") or listing
    assert any(r.get("task_id") == str(resume.id) or
               r.get("task") == str(resume.id) for r in rows)
    # Double accept is rejected.
    assert client.post(f"{AI}day-plan/{plan['id']}/accept/", {},
                       format="json").status_code == 400


@pytest.mark.django_db
def test_day_plan_accept_latest_frontend_shape(client, user):
    saturday = next_saturday()
    Task.objects.create(owner=user, title="کار شنبه", status="todo",
                        estimated_duration=timedelta(minutes=30))
    plan = client.post(f"{AI}day-plan/", {"date": saturday.isoformat()},
                       format="json").json()
    resp = client.post(f"{AI}day-plan/accept/", {
        "date": saturday.isoformat(), "blocks": plan["blocks"],
    }, format="json")
    assert resp.status_code == 200, resp.content
    assert resp.json()["created_count"] == len(plan["blocks"])


@pytest.mark.django_db
def test_weekly_review_cites_real_entities(client, user):
    done = Task.objects.create(
        owner=user, title="تأیید مدرک anabin", status="done",
        completed_at=timezone.now())
    Task.objects.create(
        owner=user, title="کار عقب‌افتاده", status="todo",
        due_date=timezone.now() - timedelta(days=2))
    habit = Habit.objects.create(owner=user, title="آلمانی",
                                 status="active", current_streak=5)
    HabitCompletionRecord.objects.create(
        owner=user, habit=habit,
        completion_date=timezone.now().astimezone(TEHRAN).date(),
        status="completed")
    goal = Goal.objects.create(owner=user, title="مهاجرت آلمان",
                               status="in_progress")

    resp = client.post(f"{AI}weekly-review/", {}, format="json")
    assert resp.status_code == 201, resp.content
    review = resp.json()
    assert "تأیید مدرک anabin" in review["narrative"]
    ref_ids = {r["id"] for r in review["entity_refs"]}
    assert str(done.id) in ref_ids
    assert str(habit.id) in ref_ids
    assert str(goal.id) in ref_ids
    assert review["sections"][0]["citations"] == review["entity_refs"]
    assert review["tasks_done"] >= 1
    # GET shape (frontend) returns one review object.
    got = client.get(f"{AI}weekly-review/")
    assert got.status_code == 200
    assert got.json()["narrative"]


@pytest.mark.django_db
def test_approval_executes_and_reject_is_noop(client, user):
    created = client.post(f"{AI}approvals/", {
        "action_type": "create_task", "title": "ساخت تسک اپلای",
        "payload": {"title": "اپلای به شرکت Y", "priority": "high"},
    }, format="json")
    assert created.status_code == 201, created.content
    approval_id = created.json()["id"]
    assert not Task.objects.filter(owner=user,
                                   title="اپلای به شرکت Y").exists()

    resp = client.post(f"{AI}approvals/{approval_id}/approve/", {},
                       format="json")
    assert resp.status_code == 200, resp.content
    body = resp.json()
    assert body["status"] == "approved"
    assert body["executed_at"]
    assert body["execution_result"]["created"][0]["title"] == \
        "اپلای به شرکت Y"
    assert Task.objects.filter(owner=user, title="اپلای به شرکت Y").exists()
    assert ActivityEvent.objects.filter(
        owner=user, verb="ai_approval_executed").exists()

    rejected = client.post(f"{AI}approvals/", {
        "action_type": "create_note", "title": "یادداشت",
        "payload": {"title": "نباید ساخته شود"},
    }, format="json").json()
    resp = client.post(f"{AI}approvals/{rejected['id']}/reject/", {},
                       format="json")
    assert resp.json()["status"] == "rejected"
    assert not Note.objects.filter(
        owner=user, title="نباید ساخته شود").exists()

    unknown = client.post(f"{AI}approvals/", {
        "action_type": "launch_rocket", "title": "?",
        "payload": {},
    }, format="json").json()
    resp = client.post(f"{AI}approvals/{unknown['id']}/approve/", {},
                       format="json")
    assert resp.status_code == 400
    # Still pending, so it can be rejected.
    assert client.get(f"{AI}approvals/{unknown['id']}/").json(
    )["status"] == "pending"


@pytest.mark.django_db
def test_approval_create_link_executor(client, user):
    project = Project.objects.create(owner=user, name="مهاجرت",
                                     status="in_progress")
    task = Task.objects.create(owner=user, title="رزومه", status="todo")
    approval = client.post(f"{AI}approvals/", {
        "action_type": "create_link", "title": "لینک تسک به پروژه",
        "payload": {"source_type": "task", "source_id": str(task.id),
                    "target_type": "project",
                    "target_id": str(project.id),
                    "relation_type": "belongs_to"},
    }, format="json").json()
    resp = client.post(f"{AI}approvals/{approval['id']}/approve/", {},
                       format="json")
    assert resp.status_code == 200, resp.content
    assert Link.objects.filter(
        owner=user, source_id=task.id, target_id=project.id).exists()


@pytest.mark.django_db
def test_ask_citations_and_graph(client, user):
    project = Project.objects.create(owner=user, name="پروژه مهاجرت آلمان",
                                     status="in_progress")
    task = Task.objects.create(
        owner=user, title="ارسال رزومه", status="todo",
        due_date=timezone.now() - timedelta(days=1))
    Link.objects.create(
        owner=user, source_type="task", source_id=task.id,
        target_type="project", target_id=project.id,
        relation_type="belongs_to")

    resp = client.post(f"{AI}ask/", {"question": "What is overdue?"},
                       format="json")
    assert resp.status_code == 200, resp.content
    body = resp.json()
    assert any(c["id"] == str(task.id) and c["type"] == "task"
               for c in body["citations"])
    assert "[1]" in body["answer"]

    resp = client.post(f"{AI}ask/", {
        "question": "What is ارسال رزومه related to?"}, format="json")
    body = resp.json()
    assert "پروژه مهاجرت آلمان" in body["answer"]
    assert {c["type"] for c in body["citations"]} >= {"task", "project"}


@pytest.mark.django_db
def test_voice_transcription_linked_entity(client, user):
    upload = client.post("/api/v1/voice/transcriptions/", {
        "file": SimpleUploadedFile("cmd.webm", b"fake",
                                   content_type="audio/webm"),
    }, format="multipart")
    assert upload.status_code == 201, upload.content
    tid = upload.json()["id"]
    assert upload.json()["status"] == "pending"  # honest STT state

    # Pending + no text: cannot create, says why.
    resp = client.post(f"/api/v1/voice/transcriptions/{tid}/create-entity/",
                       {}, format="json")
    assert resp.status_code == 400

    resp = client.post(
        f"/api/v1/voice/transcriptions/{tid}/create-entity/",
        {"text": "create task send resume tomorrow"}, format="json")
    assert resp.status_code == 201, resp.content
    body = resp.json()
    assert body["linked_entity"]["type"] == "task"
    transcription = Transcription.objects.get(id=tid)
    assert transcription.created_task is not None
    assert transcription.created_task.title == "send resume"
    assert Link.objects.filter(
        owner=user, source_type="transcription", source_id=tid,
        target_type="task").exists()
    detail = client.get(f"/api/v1/voice/transcriptions/{tid}/").json()
    assert detail["linked_entity"]["id"] == \
        str(transcription.created_task_id)
    # No duplicates.
    assert client.post(
        f"/api/v1/voice/transcriptions/{tid}/create-entity/",
        {"text": "create task again"}, format="json").status_code == 400


@pytest.mark.django_db
def test_voice_interpret_execute_and_confirm(client, user):
    preview = client.post("/api/v1/voice/commands/interpret/",
                          {"text": "create note meeting notes"},
                          format="json")
    assert preview.status_code == 200
    assert not Note.objects.filter(owner=user).exists()

    resp = client.post("/api/v1/voice/commands/interpret/", {
        "text": "create note meeting notes", "execute": True,
    }, format="json")
    assert resp.status_code == 201, resp.content
    assert resp.json()["entity"]["type"] == "note"
    assert Note.objects.filter(owner=user, title="meeting notes").exists()

    resp = client.post("/api/v1/voice/commands/confirm/", {
        "text": "یادم بنداز فردا به شرکت زنگ بزنم",
    }, format="json")
    assert resp.status_code == 201, resp.content
    assert resp.json()["entity"]["type"] == "task"

    # Link endpoint to an existing entity.
    transcription = Transcription.objects.create(
        owner=user, filename="a.webm", storage_key="voice/a.webm",
        text="meeting notes")
    note = Note.objects.filter(owner=user).first()
    resp = client.post(
        f"/api/v1/voice/transcriptions/{transcription.id}/link/",
        {"entity_type": "note", "entity_id": str(note.id)},
        format="json")
    assert resp.status_code == 200, resp.content
    transcription.refresh_from_db()
    assert transcription.created_note_id == note.id
