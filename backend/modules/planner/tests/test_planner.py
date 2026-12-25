"""
Tests for planner module.
"""
import pytest
from datetime import datetime, timedelta, date
from django.utils import timezone
from modules.planner.infrastructure.models import Task, TaskDependency, CalendarEvent, TimeEntry, TimeBlock
from modules.planner.domain.enums import TaskStatus, TaskPriority, EventType, DependencyType
from modules.planner.application.services import TaskService, CalendarService, TimeTrackingService, SchedulingService
from modules.planner.application.commands import *

UserModel = None  # Will be set in fixture


@pytest.fixture
def user(db):
    from django.contrib.auth import get_user_model
    return get_user_model().objects.create_user(
        email="test@example.com",
        password="testpassword123",
    )


@pytest.mark.django_db
class TestTaskModel:
    """Test Task model."""

    def test_create_task(self, user):
        task = Task.objects.create(
            owner=user,
            title="Test Task",
            description="A test task",
            status=TaskStatus.TODO,
            priority=TaskPriority.HIGH,
        )
        assert task.title == "Test Task"
        assert task.status == TaskStatus.TODO
        assert task.priority == TaskPriority.HIGH
        assert task.owner == user

    def test_task_subtasks(self, user):
        parent = Task.objects.create(owner=user, title="Parent")
        child = Task.objects.create(owner=user, title="Child", parent_task=parent)

        assert child.parent_task == parent
        assert child in parent.subtasks.all()

    def test_task_overdue(self, user):
        past = timezone.now() - timedelta(days=1)
        task = Task.objects.create(owner=user, title="Overdue", due_date=past)
        assert task.is_overdue is True

        future = timezone.now() + timedelta(days=1)
        task.due_date = future
        task.save()
        assert task.is_overdue is False

    def test_task_completion(self, user):
        task = Task.objects.create(owner=user, title="To Complete", status=TaskStatus.TODO)
        task.status = TaskStatus.DONE
        task.completed_at = timezone.now()
        task.save()

        assert task.status == TaskStatus.DONE
        assert task.completed_at is not None


@pytest.mark.django_db
class TestTaskDependency:
    """Test TaskDependency model."""

    def test_create_dependency(self, user):
        task1 = Task.objects.create(owner=user, title="Task 1")
        task2 = Task.objects.create(owner=user, title="Task 2")

        dep = TaskDependency.objects.create(
            owner=user,
            predecessor=task1,
            successor=task2,
            dependency_type=DependencyType.FINISH_TO_START,
        )

        assert dep.predecessor == task1
        assert dep.successor == task2
        assert dep.dependency_type == DependencyType.FINISH_TO_START


@pytest.mark.django_db
class TestCalendarEvent:
    """Test CalendarEvent model."""

    def test_create_event(self, user):
        start = timezone.now() + timedelta(hours=1)
        end = start + timedelta(hours=2)

        event = CalendarEvent.objects.create(
            owner=user,
            title="Meeting",
            event_type=EventType.MEETING,
            start=start,
            end=end,
        )

        assert event.title == "Meeting"
        assert event.event_type == EventType.MEETING
        assert event.duration == timedelta(hours=2)

    def test_recurring_event(self, user):
        start = timezone.now() + timedelta(days=1)
        end = start + timedelta(hours=1)

        event = CalendarEvent.objects.create(
            owner=user,
            title="Weekly Meeting",
            event_type=EventType.MEETING,
            start=start,
            end=end,
            recurrence_rule="FREQ=WEEKLY;BYDAY=MO",
        )

        assert event.recurrence_rule == "FREQ=WEEKLY;BYDAY=MO"


@pytest.mark.django_db
class TestTimeEntry:
    """Test TimeEntry model."""

    def test_start_stop_timer(self, user):
        entry = TimeEntry.objects.create(
            owner=user,
            description="Working on task",
            is_running=True,
        )

        assert entry.is_running is True
        assert entry.end_time is None

        entry.stop()

        assert entry.is_running is False
        assert entry.end_time is not None
        assert entry.duration is not None


@pytest.mark.django_db
class TestTimeBlock:
    """Test TimeBlock model."""

    def test_create_time_block(self, user):
        task = Task.objects.create(owner=user, title="Task to block")
        start = timezone.now() + timedelta(hours=1)
        end = start + timedelta(hours=2)

        block = TimeBlock.objects.create(
            owner=user,
            task=task,
            start=start,
            end=end,
        )

        assert block.task == task
        assert block.duration == timedelta(hours=2)


@pytest.mark.django_db
class TestTaskService:
    """Test TaskService."""

    def test_create_task(self, user):
        service = TaskService()
        command = CreateTaskCommand(
            owner_id=user.id,
            title="New Task",
            description="Description",
            priority=TaskPriority.URGENT,
        )

        task_dto = service.create_task(command)

        assert task_dto.title == "New Task"
        assert task_dto.priority == TaskPriority.URGENT
        assert task_dto.owner_id == user.id

    def test_complete_task(self, user):
        service = TaskService()
        command = CreateTaskCommand(
            owner_id=user.id,
            title="Task to Complete",
        )
        task_dto = service.create_task(command)

        complete_cmd = CompleteTaskCommand(task_id=task_dto.id, owner_id=user.id)
        completed = service.complete_task(complete_cmd)

        assert completed.status == TaskStatus.DONE
        assert completed.completed_at is not None

    def test_cancel_task(self, user):
        service = TaskService()
        command = CreateTaskCommand(owner_id=user.id, title="To Cancel")
        task_dto = service.create_task(command)

        cancel_cmd = CancelTaskCommand(task_id=task_dto.id, owner_id=user.id)
        cancelled = service.cancel_task(cancel_cmd)

        assert cancelled.status == TaskStatus.CANCELLED

    def test_list_tasks(self, user):
        service = TaskService()
        for i in range(5):
            Task.objects.create(owner=user, title=f"Task {i}")

        from modules.planner.application.queries import ListTasksQuery
        from shared.pagination import PaginationParams

        query = ListTasksQuery(owner_id=user.id, params=PaginationParams(page=1, page_size=10))
        response = service.list_tasks(query)

        assert response.total == 5
        assert len(response.items) == 5


@pytest.mark.django_db
class TestCalendarService:
    """Test CalendarService."""

    def test_create_event(self, user):
        service = CalendarService()
        start = timezone.now() + timedelta(hours=1)
        end = start + timedelta(hours=2)

        command = CreateCalendarEventCommand(
            owner_id=user.id,
            title="Meeting",
            event_type=EventType.MEETING,
            start=start,
            end=end,
        )

        event_dto = service.create_event(command)

        assert event_dto.title == "Meeting"
        assert event_dto.event_type == EventType.MEETING

    def test_get_events_in_range(self, user):
        service = CalendarService()
        now = timezone.now()

        for i in range(3):
            CalendarEvent.objects.create(
                owner=user,
                title=f"Event {i}",
                start=now + timedelta(days=i),
                end=now + timedelta(days=i, hours=1),
            )

        from modules.planner.application.queries import GetCalendarEventsQuery
        query = GetCalendarEventsQuery(
            owner_id=user.id,
            start_date=now,
            end_date=now + timedelta(days=5),
        )

        response = service.get_events(query)
        assert response.total == 3


@pytest.mark.django_db
class TestTimeTrackingService:
    """Test TimeTrackingService."""

    def test_start_stop_timer(self, user):
        service = TimeTrackingService()

        # Start timer
        start_cmd = StartTimerCommand(owner_id=user.id, description="Working")
        entry = service.start_timer(start_cmd)

        assert entry.is_running is True
        assert entry.description == "Working"

        # Stop timer
        stop_cmd = StopTimerCommand(owner_id=user.id)
        stopped = service.stop_timer(stop_cmd)

        assert stopped.is_running is False
        assert stopped.duration is not None

    def test_manual_time_entry(self, user):
        service = TimeTrackingService()
        task = Task.objects.create(owner=user, title="Tracked Task")

        base = timezone.now()
        command = CreateTimeEntryCommand(
            owner_id=user.id,
            task_id=task.id,
            description="Manual entry",
            start_time=base - timedelta(hours=2),
            end_time=base - timedelta(hours=1),
        )

        entry = service.create_time_entry(command)
        assert entry.duration == timedelta(hours=1)


@pytest.mark.django_db
class TestSchedulingService:
    """Test SchedulingService."""

    def test_create_time_block(self, user):
        service = SchedulingService()
        task = Task.objects.create(owner=user, title="Blocked Task")

        start = timezone.now() + timedelta(hours=1)
        end = start + timedelta(hours=2)

        command = CreateTimeBlockCommand(
            owner_id=user.id,
            task_id=task.id,
            start=start,
            end=end,
        )

        block = service.create_time_block(command)
        assert block.task_id == task.id
        assert block.duration == timedelta(hours=2)

    def test_find_available_time(self, user):
        service = SchedulingService()

        # Create a busy event
        now = timezone.now()
        CalendarEvent.objects.create(
            owner=user,
            title="Busy",
            start=now + timedelta(hours=2),
            end=now + timedelta(hours=3),
        )

        from modules.planner.application.queries import FindAvailableTimeQuery

        query = FindAvailableTimeQuery(
            owner_id=user.id,
            duration=60,
            start_date=now,
            end_date=now + timedelta(days=1),
        )

        slots = service.find_available_time(query)
        assert len(slots) > 0

    def test_today_schedule(self, user):
        service = SchedulingService()
        now = timezone.now()

        Task.objects.create(owner=user, title="Today Task", due_date=now + timedelta(hours=2))
        CalendarEvent.objects.create(
            owner=user, title="Today Event",
            start=now + timedelta(hours=1), end=now + timedelta(hours=2)
        )

        from modules.planner.application.queries import GetTodayScheduleQuery

        query = GetTodayScheduleQuery(owner_id=user.id, date=date.today())
        schedule = service.get_today_schedule(query)

        assert len(schedule.tasks) >= 1
        assert len(schedule.events) >= 1


# --- API regression tests -------------------------------------------------
# The write endpoints used to serialize service DTOs with model-based
# serializers (project/goal/tags/task.title ...), which crashed on
# every create/update/action; frontend draft keys (project, tags,
# task) were silently dropped, frontend event types (work/deadline/
# blocked) raised ValueError -> 500, and estimated_duration did not
# round-trip as the numeric minutes the frontend sends/reads.

PLANNER_API = "/api/v1/planner"


def _api_client(user):
    from rest_framework.test import APIClient

    client = APIClient()
    client.force_authenticate(user=user)
    return client


def _iso(dt):
    return dt.isoformat().replace("+00:00", "Z")


@pytest.mark.django_db
class TestPlannerTaskAPI:
    def test_create_task_with_frontend_draft_keys_and_minutes(self, user):
        from modules.core.infrastructure.models import Category, Tag
        from modules.projects.infrastructure.models import Project

        project = Project.objects.create(owner=user, name="Proj")
        category = Category.objects.create(owner=user, name="Cat")
        tag = Tag.objects.create(owner=user, name="Tag")
        parent = Task.objects.create(owner=user, title="Parent")
        client = _api_client(user)

        response = client.post(
            f"{PLANNER_API}/tasks/",
            {
                "title": "Draft task",
                "description": "from draft",
                "status": "todo",
                "priority": "high",
                "due_date": _iso(timezone.now() + timedelta(days=1)),
                "estimated_duration": 90,
                "parent_task": str(parent.id),
                "project": str(project.id),
                "goal": None,
                "category": str(category.id),
                "tags": [str(tag.id)],
            },
            format="json",
        )

        assert response.status_code == 201, response.content
        assert response.data["estimated_duration"] == 90
        assert response.data["project"] == str(project.id)
        assert response.data["parent_task"] == str(parent.id)
        assert response.data["category"] == str(category.id)
        assert response.data["tags"] == [str(tag.id)]
        assert response.data["goal"] is None
        assert response.data["project_name"] == "Proj"
        assert response.data["category_name"] == "Cat"
        assert response.data["parent_task_title"] == "Parent"

        task = Task.objects.get(id=response.data["id"])
        assert task.project_id == project.id
        assert task.parent_task_id == parent.id
        assert task.category_id == category.id
        assert task.estimated_duration == timedelta(minutes=90)
        assert [t.id for t in task.tags.all()] == [tag.id]

    def test_create_task_with_id_keys(self, user):
        from modules.core.infrastructure.models import Tag
        from modules.projects.infrastructure.models import Project

        project = Project.objects.create(owner=user, name="Proj")
        tag = Tag.objects.create(owner=user, name="Tag")
        parent = Task.objects.create(owner=user, title="Parent")
        client = _api_client(user)

        response = client.post(
            f"{PLANNER_API}/tasks/",
            {
                "title": "Id-key task",
                "estimated_duration": 45,
                "project_id": str(project.id),
                "parent_task_id": str(parent.id),
                "tag_ids": [str(tag.id)],
            },
            format="json",
        )

        assert response.status_code == 201, response.content
        assert response.data["estimated_duration"] == 45
        assert response.data["project"] == str(project.id)
        assert response.data["tags"] == [str(tag.id)]

    def test_update_task_minutes_and_clear_relation(self, user):
        from modules.projects.infrastructure.models import Project

        project = Project.objects.create(owner=user, name="Proj")
        task = Task.objects.create(
            owner=user, title="Old", project=project,
            estimated_duration=timedelta(minutes=90),
        )
        client = _api_client(user)

        response = client.patch(
            f"{PLANNER_API}/tasks/{task.id}/",
            {"title": "New", "estimated_duration": 30, "project": None},
            format="json",
        )

        assert response.status_code == 200, response.content
        assert response.data["title"] == "New"
        assert response.data["estimated_duration"] == 30
        assert response.data["project"] is None
        task.refresh_from_db()
        assert task.project_id is None
        assert task.estimated_duration == timedelta(minutes=30)

    def test_task_actions_complete_reopen_cancel_archive(self, user):
        client = _api_client(user)
        task = Task.objects.create(owner=user, title="Act", status="todo")

        response = client.post(f"{PLANNER_API}/tasks/{task.id}/complete/")
        assert response.status_code == 200, response.content
        assert response.data["status"] == "done"
        assert response.data["completed_at"] is not None

        # Completing again is a 400, not a 500.
        response = client.post(f"{PLANNER_API}/tasks/{task.id}/complete/")
        assert response.status_code == 400, response.content

        response = client.post(f"{PLANNER_API}/tasks/{task.id}/reopen/")
        assert response.status_code == 200, response.content
        assert response.data["status"] == "todo"

        response = client.post(f"{PLANNER_API}/tasks/{task.id}/cancel/")
        assert response.status_code == 200, response.content
        assert response.data["status"] == "cancelled"

        other = Task.objects.create(owner=user, title="Archive me")
        response = client.post(f"{PLANNER_API}/tasks/{other.id}/archive/")
        assert response.status_code == 200, response.content
        assert response.data["archived_at"] is not None

    def test_create_task_invalid_enum_is_400(self, user):
        client = _api_client(user)
        for payload in ({"title": "x", "status": "bogus"},
                        {"title": "x", "priority": "bogus"}):
            response = client.post(
                f"{PLANNER_API}/tasks/", payload, format="json"
            )
            assert response.status_code == 400, response.content

    def test_task_list_retrieve_overdue_today(self, user):
        now = timezone.now()
        overdue = Task.objects.create(
            owner=user, title="Overdue", status="todo",
            due_date=now - timedelta(days=1),
            estimated_duration=timedelta(minutes=15),
        )
        today_noon = now.replace(hour=12, minute=0, second=0, microsecond=0)
        today_task = Task.objects.create(
            owner=user, title="Today", status="todo", due_date=today_noon,
        )
        client = _api_client(user)

        response = client.get(f"{PLANNER_API}/tasks/", {"status": "todo"})
        assert response.status_code == 200, response.content
        items = {item["id"]: item for item in response.data["items"]}
        assert str(overdue.id) in items
        assert items[str(overdue.id)]["estimated_duration"] == 15
        assert items[str(overdue.id)]["is_overdue"] is True

        response = client.get(f"{PLANNER_API}/tasks/{today_task.id}/")
        assert response.status_code == 200, response.content
        assert response.data["title"] == "Today"

        response = client.get(f"{PLANNER_API}/tasks/overdue/")
        assert response.status_code == 200, response.content
        assert str(overdue.id) in [i["id"] for i in response.data["items"]]

        response = client.get(f"{PLANNER_API}/tasks/today/")
        assert response.status_code == 200, response.content
        assert str(today_task.id) in [i["id"] for i in response.data]

    def test_task_list_priority_ordering_is_by_severity(self, user):
        # Regression: ``priority`` is a string field, so ordering by
        # it directly sorted alphabetically (high, low, medium,
        # urgent) instead of by severity.
        for priority in ("medium", "urgent", "low", "high"):
            Task.objects.create(
                owner=user, title=f"{priority} task", priority=priority
            )
        client = _api_client(user)

        response = client.get(
            f"{PLANNER_API}/tasks/", {"ordering": "-priority"}
        )
        assert response.status_code == 200, response.content
        assert [i["priority"] for i in response.data["items"]] == [
            "urgent", "high", "medium", "low",
        ]

        response = client.get(
            f"{PLANNER_API}/tasks/", {"ordering": "priority"}
        )
        assert response.status_code == 200, response.content
        assert [i["priority"] for i in response.data["items"]] == [
            "low", "medium", "high", "urgent",
        ]

        # The default ordering starts with -priority too, and a
        # comma-separated term list is accepted as one parameter.
        response = client.get(f"{PLANNER_API}/tasks/")
        assert response.status_code == 200, response.content
        assert response.data["items"][0]["priority"] == "urgent"

        response = client.get(
            f"{PLANNER_API}/tasks/", {"ordering": "-priority,title"}
        )
        assert response.status_code == 200, response.content
        assert [i["priority"] for i in response.data["items"]] == [
            "urgent", "high", "medium", "low",
        ]


@pytest.mark.django_db
class TestPlannerCalendarAPI:
    @pytest.mark.parametrize("event_type", [
        "personal", "work", "meeting", "deadline", "reminder",
        "blocked", "other", "appointment", "task_block", "habit",
    ])
    def test_create_event_event_types_round_trip(self, user, event_type):
        client = _api_client(user)
        start = timezone.now() + timedelta(days=1)
        response = client.post(
            f"{PLANNER_API}/calendar/",
            {
                "title": f"{event_type} event",
                "event_type": event_type,
                "start": _iso(start),
                "end": _iso(start + timedelta(hours=1)),
                "timezone": "UTC",
                "status": "tentative",
            },
            format="json",
        )
        assert response.status_code == 201, response.content
        assert response.data["event_type"] == event_type
        assert response.data["status"] == "tentative"
        assert response.data["habit"] is None

    def test_create_event_with_draft_task_and_contacts_keys(self, user):
        from modules.people.infrastructure.models import Contact

        task = Task.objects.create(owner=user, title="Linked")
        contact = Contact.objects.create(owner=user, first_name="Ada")
        client = _api_client(user)
        start = timezone.now() + timedelta(days=1)

        response = client.post(
            f"{PLANNER_API}/calendar/",
            {
                "title": "Linked event",
                "event_type": "work",
                "start": _iso(start),
                "end": _iso(start + timedelta(hours=2)),
                "task": str(task.id),
                "contacts": [str(contact.id)],
            },
            format="json",
        )

        assert response.status_code == 201, response.content
        assert response.data["task"] == str(task.id)
        assert response.data["task_title"] == "Linked"
        assert response.data["contacts"] == [str(contact.id)]
        event = CalendarEvent.objects.get(id=response.data["id"])
        assert event.task_id == task.id
        assert [c.id for c in event.contacts.all()] == [contact.id]

    def test_create_event_invalid_type_is_400_not_500(self, user):
        client = _api_client(user)
        start = timezone.now() + timedelta(days=1)
        response = client.post(
            f"{PLANNER_API}/calendar/",
            {
                "title": "Bogus",
                "event_type": "bogus",
                "start": _iso(start),
                "end": _iso(start + timedelta(hours=1)),
            },
            format="json",
        )
        assert response.status_code == 400, response.content

    def test_update_list_and_retrieve_event(self, user):
        client = _api_client(user)
        start = timezone.now() + timedelta(days=1)
        created = client.post(
            f"{PLANNER_API}/calendar/",
            {
                "title": "Before",
                "event_type": "personal",
                "start": _iso(start),
                "end": _iso(start + timedelta(hours=1)),
            },
            format="json",
        )
        assert created.status_code == 201, created.content
        event_id = created.data["id"]

        response = client.patch(
            f"{PLANNER_API}/calendar/{event_id}/",
            {"title": "After", "event_type": "deadline"},
            format="json",
        )
        assert response.status_code == 200, response.content
        assert response.data["title"] == "After"
        assert response.data["event_type"] == "deadline"

        response = client.get(f"{PLANNER_API}/calendar/{event_id}/")
        assert response.status_code == 200, response.content
        assert response.data["event_type"] == "deadline"

        response = client.get(
            f"{PLANNER_API}/calendar/",
            {
                "start": _iso(start - timedelta(hours=1)),
                "end": _iso(start + timedelta(days=1)),
            },
        )
        assert response.status_code == 200, response.content
        assert event_id in [i["id"] for i in response.data["items"]]


@pytest.mark.django_db
class TestPlannerTimerBlockDependencyAPI:
    def test_start_and_stop_timer(self, user):
        task = Task.objects.create(owner=user, title="Timed")
        client = _api_client(user)

        response = client.post(
            f"{PLANNER_API}/time-entries/start_timer/",
            {"task": str(task.id), "description": "working"},
            format="json",
        )
        assert response.status_code == 201, response.content
        assert response.data["task"] == str(task.id)
        assert response.data["is_running"] is True

        response = client.get(f"{PLANNER_API}/time-entries/running_timer/")
        assert response.status_code == 200, response.content
        assert response.data["task"] == str(task.id)

        response = client.post(f"{PLANNER_API}/time-entries/stop_timer/")
        assert response.status_code == 200, response.content
        assert response.data["is_running"] is False
        assert response.data["duration"] is not None

    def test_create_manual_time_entry(self, user):
        task = Task.objects.create(owner=user, title="Manual")
        client = _api_client(user)
        start = timezone.now() - timedelta(hours=2)
        response = client.post(
            f"{PLANNER_API}/time-entries/",
            {
                "task_id": str(task.id),
                "start_time": _iso(start),
                "duration": 60,
            },
            format="json",
        )
        assert response.status_code == 201, response.content
        assert response.data["task"] == str(task.id)

    def test_time_block_create_complete_update_list(self, user):
        task = Task.objects.create(owner=user, title="Blocked")
        client = _api_client(user)
        start = timezone.now() + timedelta(days=2)

        response = client.post(
            f"{PLANNER_API}/time-blocks/",
            {
                "task_id": str(task.id),
                "start": _iso(start),
                "end": _iso(start + timedelta(hours=1)),
                "timezone": "UTC",
            },
            format="json",
        )
        assert response.status_code == 201, response.content
        assert response.data["task"] == str(task.id)
        block_id = response.data["id"]

        response = client.post(f"{PLANNER_API}/time-blocks/{block_id}/complete/")
        assert response.status_code == 200, response.content
        assert response.data["is_completed"] is True

        response = client.patch(
            f"{PLANNER_API}/time-blocks/{block_id}/",
            {"task": str(task.id), "is_completed": False},
            format="json",
        )
        assert response.status_code == 200, response.content
        # Regression: the PATCH response must carry the block id so
        # the frontend can match it back to the updated time block.
        assert response.data["id"] == block_id
        assert response.data["is_completed"] is False

        response = client.get(f"{PLANNER_API}/time-blocks/")
        assert response.status_code == 200, response.content
        assert block_id in [i["id"] for i in response.data["items"]]

    def test_task_dependency_create_and_list(self, user):
        first = Task.objects.create(owner=user, title="First")
        second = Task.objects.create(owner=user, title="Second")
        client = _api_client(user)

        response = client.post(
            f"{PLANNER_API}/task-dependencies/",
            {
                "predecessor": str(first.id),
                "successor": str(second.id),
                "dependency_type": "finish_to_start",
                "lag": 30,
            },
            format="json",
        )
        assert response.status_code == 201, response.content
        assert response.data["predecessor"] == str(first.id)
        assert response.data["successor"] == str(second.id)
        assert response.data["predecessor_title"] == "First"
        assert response.data["successor_title"] == "Second"
        dep = TaskDependency.objects.get(id=response.data["id"])
        assert dep.owner_id == user.id
        assert dep.lag == timedelta(minutes=30)

        response = client.get(f"{PLANNER_API}/tasks/{second.id}/dependencies/")
        assert response.status_code == 200, response.content
        assert str(dep.id) in [d["id"] for d in response.data]

    def test_task_dependency_invalid_type_is_400(self, user):
        first = Task.objects.create(owner=user, title="First")
        second = Task.objects.create(owner=user, title="Second")
        client = _api_client(user)
        response = client.post(
            f"{PLANNER_API}/task-dependencies/",
            {
                "predecessor_id": str(first.id),
                "successor_id": str(second.id),
                "dependency_type": "bogus",
            },
            format="json",
        )
        assert response.status_code == 400, response.content


@pytest.mark.django_db
class TestPlannerScheduleAPI:
    def _seed_day(self, user):
        from datetime import timezone as dt_timezone

        day = timezone.now().date()
        base = timezone.datetime.combine(
            day, timezone.datetime.min.time(), tzinfo=dt_timezone.utc
        )
        task = Task.objects.create(
            owner=user, title="Scheduled", status="todo",
            due_date=base + timedelta(hours=9),
            estimated_duration=timedelta(minutes=25),
        )
        event = CalendarEvent.objects.create(
            owner=user, title="Event", event_type="work",
            start=base + timedelta(hours=10),
            end=base + timedelta(hours=11),
        )
        block = TimeBlock.objects.create(
            owner=user, task=task,
            start=base + timedelta(hours=13),
            end=base + timedelta(hours=14),
        )
        return day, task, event, block

    def test_today_schedule_with_items(self, user):
        day, task, event, block = self._seed_day(user)
        client = _api_client(user)
        response = client.get(
            f"{PLANNER_API}/schedule/today/", {"date": day.isoformat()}
        )
        assert response.status_code == 200, response.content
        assert str(task.id) in [t["id"] for t in response.data["tasks"]]
        assert str(event.id) in [e["id"] for e in response.data["events"]]
        assert str(block.id) in [b["id"] for b in response.data["time_blocks"]]
        seeded = [t for t in response.data["tasks"] if t["id"] == str(task.id)][0]
        assert seeded["estimated_duration"] == 25

    def test_weekly_schedule_with_items(self, user):
        day, task, event, block = self._seed_day(user)
        monday = day - timedelta(days=day.weekday())
        client = _api_client(user)
        response = client.get(
            f"{PLANNER_API}/schedule/weekly/",
            {"week_start": monday.isoformat()},
        )
        assert response.status_code == 200, response.content
        assert len(response.data["days"]) == 7
        task_ids = [t["id"] for d in response.data["days"] for t in d["tasks"]]
        event_ids = [e["id"] for d in response.data["days"] for e in d["events"]]
        block_ids = [
            b["id"] for d in response.data["days"] for b in d["time_blocks"]
        ]
        assert str(task.id) in task_ids
        assert str(event.id) in event_ids
        assert str(block.id) in block_ids

    def test_available_time_slots(self, user):
        client = _api_client(user)
        start = timezone.now() + timedelta(days=3)
        response = client.get(
            f"{PLANNER_API}/schedule/available/",
            {
                "start": _iso(start),
                "end": _iso(start + timedelta(hours=4)),
                "duration": 60,
            },
        )
        assert response.status_code == 200, response.content
        assert len(response.data) >= 1
        assert response.data[0]["duration_minutes"] == 60


@pytest.mark.django_db
class TestPlannerAuditRegression:
    """Regression tests from the Slice A audit (500 families + isolation)."""

    def _client(self, user):
        from rest_framework.test import APIClient

        client = APIClient()
        client.force_authenticate(user=user)
        return client

    def _other_user(self):
        from django.contrib.auth import get_user_model

        return get_user_model().objects.create_user(
            email="other@example.com", password="password123"
        )

    def test_tasks_list_invalid_ordering_and_filters_are_400(self, user):
        client = self._client(user)
        for url in (
            "/api/v1/planner/tasks/?ordering=nope",
            "/api/v1/planner/tasks/?project_id=not-a-uuid",
            "/api/v1/planner/tasks/?status=bogus",
            "/api/v1/planner/tasks/?page=abc",
        ):
            response = client.get(url)
            assert response.status_code == 400, (url, response.content)

    def test_task_create_with_other_owner_relations_is_404(self, user):
        from modules.core.infrastructure.models import (
            Category as CoreCategory, Tag as CoreTag,
        )
        from modules.projects.infrastructure.models import Project

        other = self._other_user()
        project = Project.objects.create(owner=other, name="Theirs")
        category = CoreCategory.objects.create(owner=other, name="Theirs")
        tag = CoreTag.objects.create(owner=other, name="theirs")
        client = self._client(user)
        for payload in (
            {"title": "T", "project": str(project.id)},
            {"title": "T", "category": str(category.id)},
            {"title": "T", "tags": [str(tag.id)]},
        ):
            response = client.post("/api/v1/planner/tasks/", payload, format="json")
            assert response.status_code == 404, (payload, response.content)

    def test_calendar_recurring_event_expands_and_invalid_rrule_is_400(self, user):
        client = self._client(user)
        start = timezone.now().replace(hour=9, minute=0, second=0, microsecond=0)
        response = client.post(
            "/api/v1/planner/calendar/",
            {
                "title": "Standup",
                "start": start.isoformat(),
                "end": (start + timedelta(minutes=30)).isoformat(),
                "recurrence_rule": "FREQ=DAILY;COUNT=3",
            },
            format="json",
        )
        assert response.status_code == 201, response.content
        range_start = (start - timedelta(days=1)).isoformat().replace("+00:00", "Z")
        range_end = (start + timedelta(days=7)).isoformat().replace("+00:00", "Z")
        response = client.get(
            "/api/v1/planner/calendar/"
            f"?start={range_start}&end={range_end}"
        )
        assert response.status_code == 200, response.content
        assert response.data["total"] == 3

        response = client.post(
            "/api/v1/planner/calendar/",
            {
                "title": "Broken",
                "start": start.isoformat(),
                "end": (start + timedelta(minutes=30)).isoformat(),
                "recurrence_rule": "FREQ=NOPE;;;",
            },
            format="json",
        )
        assert response.status_code == 400, response.content

    def test_calendar_event_other_owner_task_is_404(self, user):
        other = self._other_user()
        task = Task.objects.create(owner=other, title="Theirs")
        start = timezone.now()
        response = self._client(user).post(
            "/api/v1/planner/calendar/",
            {
                "title": "Event",
                "start": start.isoformat(),
                "end": (start + timedelta(hours=1)).isoformat(),
                "task": str(task.id),
            },
            format="json",
        )
        assert response.status_code == 404, response.content

    def test_timer_already_running_and_dependency_duplicate_are_409(self, user):
        client = self._client(user)
        response = client.post(
            "/api/v1/planner/time-entries/start_timer/", {}, format="json"
        )
        assert response.status_code == 201, response.content
        response = client.post(
            "/api/v1/planner/time-entries/start_timer/", {}, format="json"
        )
        assert response.status_code == 409, response.content

        first = Task.objects.create(owner=user, title="First")
        second = Task.objects.create(owner=user, title="Second")
        payload = {
            "predecessor": str(first.id),
            "successor": str(second.id),
        }
        response = client.post(
            "/api/v1/planner/task-dependencies/", payload, format="json"
        )
        assert response.status_code == 201, response.content
        response = client.post(
            "/api/v1/planner/task-dependencies/", payload, format="json"
        )
        assert response.status_code == 409, response.content

    def test_schedule_invalid_timezone_and_duration_are_400(self, user):
        client = self._client(user)
        response = client.get("/api/v1/planner/schedule/today/?timezone=Nope/Zone")
        assert response.status_code == 400, response.content
        start = timezone.now().isoformat()
        end = (timezone.now() + timedelta(days=1)).isoformat()
        response = client.get(
            f"/api/v1/planner/schedule/available/?duration=0&start={start}&end={end}"
        )
        assert response.status_code == 400, response.content
