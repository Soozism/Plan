"""Phase-1 relations tests, centred on the design doc's real scenario:

Task "ارسال رزومه به شرکت X" linked to the migration project, the
Germany goal and the referrer contact, mentioned in a meeting note;
all three detail endpoints show it; a document-translation expense
linked to the project raises its cost.
"""
from datetime import date, timedelta
from decimal import Decimal

import pytest
from django.contrib.auth import get_user_model
from django.core.files.uploadedfile import SimpleUploadedFile
from django.utils import timezone
from rest_framework.test import APIClient

from modules.core.infrastructure.models import Area, Category, Tag
from modules.finance.infrastructure.models import FinancialAccount, Transaction
from modules.goals.infrastructure.models import Goal, KeyResult
from modules.habits.infrastructure.models import Habit, HabitCompletionRecord
from modules.notes.infrastructure.models import Note
from modules.people.infrastructure.models import Contact, Interaction
from modules.planner.infrastructure.models import Task, TimeEntry
from modules.projects.infrastructure.models import Milestone, Project, ProjectNode
from modules.relations.infrastructure.models import ActivityEvent, Link

pytestmark = pytest.mark.django_db


@pytest.fixture
def client(user):
    api = APIClient()
    api.force_authenticate(user=user)
    return api


@pytest.fixture
def other():
    return get_user_model().objects.create_user(
        email="other@example.com", password="x", first_name="O", last_name="T")


def links_of(client, entity_type, entity_id):
    response = client.get("/api/v1/relations/links/",
                          {"entity_type": entity_type, "entity_id": str(entity_id)})
    assert response.status_code == 200, response.content
    return response.data


class TestPhase1Scenario:
    def test_resume_task_everywhere_and_expense_raises_project_cost(
            self, client, user):
        # No seeded areas: a fresh user starts with none and creates
        # their own.
        response = client.get("/api/v1/core/areas/")
        assert response.status_code == 200
        assert response.data == []
        created = client.post("/api/v1/core/areas/",
                              {"name": "مهاجرت آلمان", "color": "#dc2626",
                               "icon": "flight"}, format="json")
        assert created.status_code == 201, created.content
        migration_area = created.data

        project = Project.objects.create(
            owner=user, name="مهاجرت", status="in_progress",
            budget=Decimal("10000000"), budget_currency="IRR",
            area_id=migration_area["id"])
        goal = Goal.objects.create(
            owner=user, title="هدف آلمان", status="in_progress",
            project=project, area_id=migration_area["id"])
        KeyResult.objects.create(
            owner=user, goal=goal, title="رزومه آماده", target_value=Decimal("1"),
            current_value=Decimal("1"), weight=1)
        KeyResult.objects.create(
            owner=user, goal=goal, title="اپلای", target_value=Decimal("10"),
            current_value=Decimal("5"), weight=3)
        contact = Contact.objects.create(
            owner=user, first_name="معرف", last_name="آلمان")

        # Task created through the API, linked to project + goal + contact.
        response = client.post("/api/v1/planner/tasks/", {
            "title": "ارسال رزومه به شرکت X",
            "project_id": str(project.id),
            "goal_id": str(goal.id),
            "contact_ids": [str(contact.id)],
        }, format="json")
        assert response.status_code == 201, response.content
        task_id = response.data["id"]
        assert response.data["goal"] == str(goal.id)
        assert response.data["contact_ids"] == [str(contact.id)]

        # Meeting note mentioning the task, project and contact.
        response = client.post("/api/v1/notes/notes/", {
            "title": "جلسه با معرف",
            "body": "قرار شد [[ارسال رزومه به شرکت X]] تا جمعه انجام شود. "
                    "پروژه [[project:مهاجرت]] و [[هدف آلمان]] هم بررسی شد.",
            "area_id": migration_area["id"],
        }, format="json")
        assert response.status_code == 201, response.content
        note_id = response.data["id"]

        # All three detail endpoints show the task.
        task_links = links_of(client, "task", task_id)
        outgoing = {(l["relation_type"], l["target_type"])
                    for l in task_links["outgoing"]}
        assert ("involves", "contact") in outgoing
        incoming = {(l["relation_type"], l["source_type"])
                    for l in task_links["incoming"]}
        assert ("mentions", "note") in incoming

        overview = client.get(f"/api/v1/projects/projects/{project.id}/overview/")
        assert overview.status_code == 200, overview.content
        assert task_id in [t["id"] for t in overview.data["tasks"]]
        assert str(goal.id) in [g["id"] for g in overview.data["goals"]]
        assert str(contact.id) in [p["id"] for p in overview.data["people"]]
        assert note_id in [n["id"] for n in overview.data["notes"]]

        goal_detail = client.get(f"/api/v1/goals/goals/{goal.id}/")
        assert goal_detail.status_code == 200
        # Weighted partial KR: (1*1 + 0.5*3) / 4 = 62.5%
        assert goal_detail.data["rollup"]["kr_percent"] == 62.5
        assert goal_detail.data["rollup"]["tasks_total"] == 1
        goal_links = links_of(client, "goal", goal.id)
        assert ("mentions", "note") in {
            (l["relation_type"], l["source_type"]) for l in goal_links["incoming"]}

        contact_detail = client.get(f"/api/v1/people/contacts/{contact.id}/")
        assert contact_detail.status_code == 200
        contact_links = links_of(client, "contact", contact.id)
        assert task_id in [l["source_id"] for l in contact_links["incoming"]]

        # Backlink with snippet.
        backlinks = client.get("/api/v1/relations/backlinks/",
                               {"entity_type": "task", "entity_id": task_id})
        assert backlinks.status_code == 200
        assert backlinks.data[0]["source_type"] == "note"
        assert "رزومه" in backlinks.data[0]["snippet"]

        # Translation expense linked to the project raises its cost.
        account = FinancialAccount.objects.create(
            owner=user, name="بانک", currency_code="IRR",
            current_balance=Decimal("50000000"))
        response = client.post("/api/v1/finance/transactions/", {
            "account_id": str(account.id), "amount": "2500000",
            "currency_code": "IRR", "transaction_type": "expense",
            "date": date.today().isoformat(),
            "description": "ترجمه مدرک",
            "project_id": str(project.id),
        }, format="json")
        assert response.status_code == 201, response.content

        overview = client.get(f"/api/v1/projects/projects/{project.id}/overview/")
        assert overview.data["money"]["spent"] == "2500000.00"
        assert overview.data["rollup"]["spent_amount"] == "2500000.00"
        assert overview.data["money"]["transactions"][0]["title"] == "ترجمه مدرک"

        # Activity timeline has the task creation + link + note + expense.
        activity = client.get("/api/v1/relations/activity/",
                              {"entity_type": "task", "entity_id": task_id})
        verbs = [a["verb"] for a in activity.data]
        assert "task_created" in verbs
        feed = client.get("/api/v1/relations/activity/")
        feed_verbs = {a["verb"] for a in feed.data}
        assert {"note_created", "transaction_created", "link_created"} <= feed_verbs

        # Area rollup counts the migration entities.
        rollup = client.get(f"/api/v1/core/areas/{migration_area['id']}/rollup/")
        assert rollup.status_code == 200
        assert rollup.data["counts"]["project"] == 1
        assert rollup.data["counts"]["goal"] == 1
        assert rollup.data["rollup"]["spent"] == "2500000.00"


class TestLinks:
    def test_create_delete_idempotent_and_grouped(self, client, user):
        task = Task.objects.create(owner=user, title="A")
        other_task = Task.objects.create(owner=user, title="B")
        payload = {"source_type": "task", "source_id": str(task.id),
                   "target_type": "task", "target_id": str(other_task.id),
                   "relation_type": "blocks"}
        first = client.post("/api/v1/relations/links/", payload, format="json")
        assert first.status_code == 201
        again = client.post("/api/v1/relations/links/", payload, format="json")
        assert again.status_code == 200
        assert again.data["id"] == first.data["id"]
        assert Link.objects.count() == 1

        bundle = links_of(client, "task", task.id)
        assert bundle["grouped"]["outgoing"]["blocks"][0]["target_title"] == "B"

        deleted = client.delete(f"/api/v1/relations/links/{first.data['id']}/")
        assert deleted.status_code == 204
        assert links_of(client, "task", task.id)["outgoing"] == []
        # Re-creating restores the soft-deleted edge.
        restored = client.post("/api/v1/relations/links/", payload, format="json")
        assert restored.status_code == 200
        assert len(links_of(client, "task", task.id)["outgoing"]) == 1

    def test_blocks_cycle_rejected(self, client, user):
        a = Task.objects.create(owner=user, title="A")
        b = Task.objects.create(owner=user, title="B")
        c = Task.objects.create(owner=user, title="C")
        for source, target in ((a, b), (b, c)):
            response = client.post("/api/v1/relations/links/", {
                "source_type": "task", "source_id": str(source.id),
                "target_type": "task", "target_id": str(target.id),
                "relation_type": "blocks"}, format="json")
            assert response.status_code == 201
        response = client.post("/api/v1/relations/links/", {
            "source_type": "task", "source_id": str(c.id),
            "target_type": "task", "target_id": str(a.id),
            "relation_type": "blocks"}, format="json")
        assert response.status_code == 409

    def test_owner_isolation_and_validation(self, client, user, other):
        mine = Task.objects.create(owner=user, title="Mine")
        theirs = Project.objects.create(owner=other, name="Theirs")
        response = client.post("/api/v1/relations/links/", {
            "source_type": "task", "source_id": str(mine.id),
            "target_type": "project", "target_id": str(theirs.id),
            "relation_type": "belongs_to"}, format="json")
        assert response.status_code == 404
        response = client.post("/api/v1/relations/links/", {
            "source_type": "task", "source_id": str(mine.id),
            "target_type": "task", "target_id": str(mine.id),
            "relation_type": "related"}, format="json")
        assert response.status_code == 400
        response = client.post("/api/v1/relations/links/", {
            "source_type": "task", "source_id": str(mine.id),
            "target_type": "task", "target_id": str(mine.id),
            "relation_type": "bogus"}, format="json")
        assert response.status_code == 400
        # Other user's links are invisible.
        Link.objects.create(owner=other, source_type="task",
                            source_id=theirs.id, target_type="project",
                            target_id=theirs.id, relation_type="related")
        response = client.get("/api/v1/relations/links/")
        assert response.data == []

    def test_entity_picker_search(self, client, user, other):
        Task.objects.create(owner=user, title="ارسال رزومه")
        Project.objects.create(owner=user, name="رزومه‌سازی")
        Task.objects.create(owner=other, title="ارسال رزومه")
        response = client.get("/api/v1/relations/entities/",
                              {"q": "رزومه", "types": "task,project"})
        assert response.status_code == 200
        titles = {(r["type"], r["title"]) for r in response.data}
        assert titles == {("task", "ارسال رزومه"), ("project", "رزومه‌سازی")}
        assert all("subtitle" in r for r in response.data)


class TestAreasTagsCategories:
    def test_area_crud_and_assignment(self, client, user):
        area = Area.objects.create(owner=user, name="کار", sort_order=0)
        response = client.post("/api/v1/projects/projects/", {
            "title": "P", "area_id": str(area.id)}, format="json")
        assert response.status_code == 201, response.content
        assert response.data["area_id"] == str(area.id)
        assert response.data["area_name"] == "کار"
        entities = client.get(f"/api/v1/core/areas/{area.id}/entities/")
        assert entities.data["project"][0]["title"] == "P"
        # Duplicate name is a 400, archived areas hide from the list.
        dup = client.post("/api/v1/core/areas/", {"name": "کار"}, format="json")
        assert dup.status_code == 400
        client.patch(f"/api/v1/core/areas/{area.id}/",
                     {"archived": True}, format="json")
        names = [a["name"] for a in client.get("/api/v1/core/areas/").data]
        assert "کار" not in names

    def test_unified_tag_across_modules(self, client, user):
        tag = Tag.objects.create(owner=user, name="آلمان", kind="context")
        project = Project.objects.create(owner=user, name="P")
        project.tags.add(tag)
        goal = Goal.objects.create(owner=user, title="G")
        goal.tags.add(tag)
        habit = Habit.objects.create(owner=user, title="H")
        habit.tags.add(tag)
        contact = Contact.objects.create(owner=user, first_name="C")
        contact.tags.add(tag)
        note = Note.objects.create(owner=user, title="N", body="x")
        note.tags.add(tag)
        task = Task.objects.create(owner=user, title="T")
        task.tags.add(tag)

        response = client.get(f"/api/v1/core/tags/{tag.id}/entities/")
        assert response.status_code == 200
        grouped = response.data
        for entity_type in ("project", "goal", "habit", "contact", "note", "task"):
            assert len(grouped[entity_type]) == 1, entity_type

        # Tag assignment through write payloads (goal + habit).
        response = client.post("/api/v1/goals/goals/", {
            "title": "G2", "tag_ids": [str(tag.id)]}, format="json")
        assert response.status_code == 201, response.content
        assert response.data["tag_ids"] == [str(tag.id)]
        response = client.post("/api/v1/habits/habits/", {
            "title": "H2", "tags": [str(tag.id)]}, format="json")
        assert response.status_code == 201, response.content
        assert response.data["tag_ids"] == [str(tag.id)]

    def test_category_page_and_assignment(self, client, user):
        category = Category.objects.create(owner=user, name="مهاجرت")
        response = client.post("/api/v1/projects/projects/", {
            "title": "P", "category_id": str(category.id)}, format="json")
        assert response.status_code == 201
        assert response.data["category_id"] == str(category.id)
        entities = client.get(f"/api/v1/core/categories/{category.id}/entities/")
        assert entities.data["project"][0]["title"] == "P"


class TestTaskRelations:
    def test_task_habit_contact_note_links_replace_on_update(self, client, user):
        habit = Habit.objects.create(owner=user, title="آلمانی")
        contact = Contact.objects.create(owner=user, first_name="A")
        note = Note.objects.create(owner=user, title="N", body="")
        response = client.post("/api/v1/planner/tasks/", {
            "title": "T", "habit_id": str(habit.id),
            "contact_ids": [str(contact.id)], "note_ids": [str(note.id)],
        }, format="json")
        assert response.status_code == 201, response.content
        assert response.data["habit_id"] == str(habit.id)
        assert response.data["note_ids"] == [str(note.id)]
        task_id = response.data["id"]

        response = client.patch(f"/api/v1/planner/tasks/{task_id}/", {
            "contact_ids": []}, format="json")
        assert response.status_code == 200
        assert response.data["contact_ids"] == []
        assert response.data["habit_id"] == str(habit.id)  # untouched

    def test_task_goal_must_be_owned(self, client, user, other):
        goal = Goal.objects.create(owner=other, title="Theirs")
        response = client.post("/api/v1/planner/tasks/", {
            "title": "T", "goal_id": str(goal.id)}, format="json")
        assert response.status_code == 404

    def test_calendar_event_habit_link(self, client, user):
        habit = Habit.objects.create(owner=user, title="ورزش")
        start = timezone.now()
        response = client.post("/api/v1/planner/calendar/", {
            "title": "جلسه ورزش", "start": start.isoformat(),
            "end": (start + timedelta(hours=1)).isoformat(),
            "habit_id": str(habit.id)}, format="json")
        assert response.status_code == 201, response.content
        assert response.data["habit"] == str(habit.id)
        assert response.data["habit_title"] == "ورزش"

    def test_goal_project_validated(self, client, user, other):
        project = Project.objects.create(owner=other, name="Theirs")
        response = client.post("/api/v1/goals/goals/", {
            "title": "G", "project_id": str(project.id)}, format="json")
        assert response.status_code == 404


class TestMentions:
    def test_mention_sync_on_update_and_unlinked_suggestions(self, client, user):
        project = Project.objects.create(owner=user, name="مهاجرت")
        note = Note.objects.create(
            owner=user, title="یادداشت", content="درباره مهاجرت صحبت شد")
        # Unlinked mention suggestion (name in text, no [[...]]).
        response = client.get("/api/v1/relations/unlinked-mentions/",
                              {"entity_type": "note", "entity_id": str(note.id)})
        assert [r["title"] for r in response.data] == ["مهاجرت"]

        note.body = "پروژه [[مهاجرت]] شروع شد"
        note.save()
        assert Link.objects.filter(
            source_type="note", source_id=note.id, target_type="project",
            target_id=project.id, relation_type="mentions",
            is_deleted=False).exists()
        note.body = "دیگر اشاره‌ای نیست"
        note.save()
        assert not Link.objects.filter(
            source_type="note", source_id=note.id,
            relation_type="mentions", is_deleted=False).exists()

    def test_task_description_mentions(self, client, user):
        contact = Contact.objects.create(
            owner=user, first_name="علی", last_name="رضایی")
        task = Task.objects.create(
            owner=user, title="پیگیری", description="با [[علی رضایی]] تماس بگیر")
        assert Link.objects.filter(
            source_type="task", source_id=task.id, target_type="contact",
            target_id=contact.id, relation_type="mentions").exists()


class TestActivityAndRollups:
    def test_activity_writers(self, client, user):
        task = Task.objects.create(owner=user, title="T")
        task.complete()
        project = Project.objects.create(owner=user, name="P", status="idea")
        project.status = "in_progress"
        project.save()
        habit = Habit.objects.create(owner=user, title="H")
        HabitCompletionRecord.objects.create(
            owner=user, habit=habit, completion_date=date.today(),
            status="completed")
        contact = Contact.objects.create(owner=user, first_name="C")
        Interaction.objects.create(
            owner=user, contact=contact, title="تماس",
            interaction_type="call")
        verbs = set(ActivityEvent.objects.filter(owner=user)
                    .values_list("verb", flat=True))
        assert {"task_created", "task_completed", "project_created",
                "project_status_changed", "habit_completed",
                "contact_interaction"} <= verbs

    def test_event_bus_subscriber(self, user):
        from modules.planner.domain.entities import TaskCompleted
        from shared.events.bus import event_bus
        task = Task.objects.create(owner=user, title="T")
        ActivityEvent.objects.all().delete()
        event_bus.publish(TaskCompleted(
            task_id=task.id, completed_at=timezone.now()))
        assert ActivityEvent.objects.filter(
            verb="task_completed", entity_id=task.id).exists()

    def test_project_rollup_combined(self, client, user):
        project = Project.objects.create(
            owner=user, name="P", budget=Decimal("1000"),
            budget_currency="IRR",
            target_date=timezone.now() + timedelta(days=30))
        done = Task.objects.create(
            owner=user, title="done", project=project, status="done")
        Task.objects.create(
            owner=user, title="open", project=project, status="in_progress",
            due_date=timezone.now() + timedelta(days=2))
        ProjectNode.objects.create(
            owner=user, project=project, name="n1", workflow_stage="done")
        ProjectNode.objects.create(
            owner=user, project=project, name="n2", workflow_stage="todo")
        Milestone.objects.create(
            owner=user, project=project, title="m1", status="completed")
        TimeEntry.objects.create(
            owner=user, task=done, duration=timedelta(hours=3))
        account = FinancialAccount.objects.create(owner=user, name="A")
        txn = Transaction.objects.create(
            owner=user, account=account, amount=Decimal("400"),
            transaction_type="expense", date=date.today(),
            description="هزینه")
        Link.objects.create(
            owner=user, source_type="transaction", source_id=txn.id,
            target_type="project", target_id=project.id,
            relation_type="funds")

        response = client.get(f"/api/v1/projects/projects/{project.id}/")
        rollup = response.data["rollup"]
        assert rollup["tasks_total"] == 2 and rollup["tasks_done"] == 1
        assert rollup["nodes_done"] == 1 and rollup["milestones_done"] == 1
        # Combined: 3 done of 5.
        assert rollup["progress_percent"] == 60.0
        assert rollup["hours_logged"] == 3.0
        assert rollup["spent"] == "400.00"
        assert rollup["next_deadline"] is not None

        progress = client.get(
            f"/api/v1/projects/projects/{project.id}/progress/")
        assert progress.data["overall_progress"] == 60.0
        assert progress.data["total_tasks"] == 2

    def test_habit_adherence_and_contact_promises(self, client, user):
        habit = Habit.objects.create(owner=user, title="H")
        for offset, status in ((0, "completed"), (1, "completed"),
                               (2, "pending"), (3, "skipped")):
            HabitCompletionRecord.objects.create(
                owner=user, habit=habit,
                completion_date=date.today() - timedelta(days=offset),
                status=status)
        response = client.get("/api/v1/relations/rollup/",
                              {"entity_type": "habit", "entity_id": str(habit.id)})
        assert response.data["rollup"]["habit_adherence_percent"] == 66.67

        contact = Contact.objects.create(owner=user, first_name="C")
        Interaction.objects.create(
            owner=user, contact=contact, title="تماس",
            interaction_type="call")
        task = Task.objects.create(owner=user, title="قول", status="todo")
        Link.objects.create(
            owner=user, source_type="task", source_id=task.id,
            target_type="contact", target_id=contact.id,
            relation_type="waiting_on")
        response = client.get(f"/api/v1/people/contacts/{contact.id}/")
        assert response.data["rollup"]["open_promises"] == 1
        assert response.data["rollup"]["last_contact_at"] is not None


class TestAttachmentsAndNotes:
    def test_attachment_destination_validated(self, client, user, other):
        project = Project.objects.create(owner=user, name="P")
        theirs = Project.objects.create(owner=other, name="Theirs")
        upload = SimpleUploadedFile("cv.pdf", b"%PDF-1.4 fake",
                                    content_type="application/pdf")
        response = client.post("/api/v1/attachments/", {
            "file": upload, "entity_type": "project",
            "entity_id": str(project.id)}, format="multipart")
        assert response.status_code == 201, response.content
        assert response.data["filename"] == "cv.pdf"
        assert response.data["size"] == len(b"%PDF-1.4 fake")

        upload = SimpleUploadedFile("x.pdf", b"x")
        response = client.post("/api/v1/attachments/", {
            "file": upload, "entity_type": "project",
            "entity_id": str(theirs.id)}, format="multipart")
        assert response.status_code == 404

        listed = client.get("/api/v1/attachments/", {
            "entity_type": "project", "entity_id": str(project.id)})
        # Livefix list envelope (phase-1 tree returned a bare list).
        assert listed.data["total"] == 1
        assert listed.data["items"][0]["filename"] == "cv.pdf"
        overview = client.get(f"/api/v1/projects/projects/{project.id}/overview/")
        assert overview.data["attachments"][0]["filename"] == "cv.pdf"

    def test_note_crud_area_tags(self, client, user):
        area = Area.objects.create(owner=user, name="یادگیری")
        tag = Tag.objects.create(owner=user, name="کتاب")
        response = client.post("/api/v1/notes/notes/", {
            "title": "خلاصه", "content": "متن",
            "area": str(area.id), "tags": [str(tag.id)]}, format="json")
        assert response.status_code == 201, response.content
        assert response.data["body"] == "متن"
        assert response.data["area_name"] == "یادگیری"
        assert response.data["tag_ids"] == [str(tag.id)]
        note_id = response.data["id"]
        response = client.patch(f"/api/v1/notes/notes/{note_id}/",
                                {"is_pinned": True}, format="json")
        assert response.data["is_pinned"] is True
        # Livefix note versioning: pin-only edits create no version
        # (phase-1 minimal module bumped on every update).
        assert response.data["version"] == 1
