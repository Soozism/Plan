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

        command = CreateTimeEntryCommand(
            owner_id=user.id,
            task_id=task.id,
            description="Manual entry",
            start_time=timezone.now() - timedelta(hours=2),
            end_time=timezone.now() - timedelta(hours=1),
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
