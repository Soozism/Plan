"""
Planner API views.
"""
from rest_framework import viewsets, status, mixins
from rest_framework.decorators import action
from rest_framework.response import Response
from rest_framework.permissions import IsAuthenticated
from django.db.models import Q
from django.utils import timezone
from datetime import timedelta, date
import uuid
from modules.planner.infrastructure.models import Task, TaskDependency, CalendarEvent, TimeEntry, TimeBlock
from modules.planner.interfaces.api.serializers import (
    TaskSerializer, TaskCreateSerializer, TaskUpdateSerializer,
    TaskDependencySerializer, TaskDependencyCreateSerializer,
    CalendarEventSerializer, CalendarEventCreateSerializer,
    TimeEntrySerializer, TimeEntryCreateSerializer,
    TimeBlockSerializer, TimeBlockCreateSerializer, TimeBlockUpdateSerializer,
    TodayScheduleSerializer, WeeklyScheduleSerializer,
    AvailableTimeSerializer,
)
from modules.planner.application.services import (
    TaskService, CalendarService, TimeTrackingService, SchedulingService,
)
from modules.planner.application.commands import *
from modules.planner.application.queries import *
from shared.pagination import PaginationParams


class TaskViewSet(viewsets.ModelViewSet):
    """Task management API."""
    permission_classes = [IsAuthenticated]
    serializer_class = TaskSerializer

    def __init__(self, **kwargs):
        super().__init__(**kwargs)
        self.service = TaskService()

    def get_queryset(self):
        return Task.objects.for_owner(self.request.user).select_related(
            "project", "project_node", "goal", "parent_task", "category"
        ).prefetch_related("tags")

    def get_serializer_class(self):
        if self.action == "create":
            return TaskCreateSerializer
        elif self.action in ["update", "partial_update"]:
            return TaskUpdateSerializer
        return TaskSerializer

    def list(self, request, *args, **kwargs):
        params = PaginationParams(
            page=int(request.query_params.get("page", 1)),
            page_size=int(request.query_params.get("page_size", 20)),
        )

        query = ListTasksQuery(
            owner_id=request.user.id,
            params=params,
            status=request.query_params.getlist("status"),
            priority=request.query_params.getlist("priority"),
            project_id=request.query_params.get("project_id"),
            project_node_id=request.query_params.get("project_node_id"),
            goal_id=request.query_params.get("goal_id"),
            tag_ids=request.query_params.getlist("tag_ids"),
            category_id=request.query_params.get("category_id"),
            overdue_only=request.query_params.get("overdue_only") == "true",
            due_before=request.query_params.get("due_before"),
            due_after=request.query_params.get("due_after"),
            search=request.query_params.get("search"),
            ordering=request.query_params.getlist("ordering") or ["-priority", "due_date", "-created_at"],
        )

        response = self.service.list_tasks(query)
        return Response(response.to_dict())

    def create(self, request, *args, **kwargs):
        command = CreateTaskCommand(
            owner_id=request.user.id,
            title=request.data.get("title", ""),
            description=request.data.get("description", ""),
            status=TaskStatus(request.data.get("status", "inbox")),
            priority=TaskPriority(request.data.get("priority", "medium")),
            start_date=request.data.get("start_date"),
            due_date=request.data.get("due_date"),
            estimated_duration=request.data.get("estimated_duration"),
            project_id=request.data.get("project_id"),
            project_node_id=request.data.get("project_node_id"),
            goal_id=request.data.get("goal_id"),
            parent_task_id=request.data.get("parent_task_id"),
            tag_ids=request.data.get("tag_ids", []),
            category_id=request.data.get("category_id"),
        )

        task_dto = self.service.create_task(command)
        serializer = self.get_serializer(task_dto)
        return Response(serializer.data, status=status.HTTP_201_CREATED)

    def update(self, request, *args, **kwargs):
        task_id = kwargs.get("pk")
        command = UpdateTaskCommand(
            task_id=task_id,
            owner_id=request.user.id,
            title=request.data.get("title"),
            description=request.data.get("description"),
            status=TaskStatus(request.data["status"]) if request.data.get("status") else None,
            priority=TaskPriority(request.data["priority"]) if request.data.get("priority") else None,
            start_date=request.data.get("start_date"),
            due_date=request.data.get("due_date"),
            estimated_duration=request.data.get("estimated_duration"),
            project_id=request.data.get("project_id"),
            project_node_id=request.data.get("project_node_id"),
            goal_id=request.data.get("goal_id"),
            parent_task_id=request.data.get("parent_task_id"),
            tag_ids=request.data.get("tag_ids"),
            category_id=request.data.get("category_id"),
        )

        task_dto = self.service.update_task(command)
        serializer = self.get_serializer(task_dto)
        return Response(serializer.data)

    @action(detail=True, methods=["post"])
    def complete(self, request, pk=None):
        """Complete a task."""
        command = CompleteTaskCommand(task_id=pk, owner_id=request.user.id)
        task_dto = self.service.complete_task(command)
        serializer = self.get_serializer(task_dto)
        return Response(serializer.data)

    @action(detail=True, methods=["post"])
    def cancel(self, request, pk=None):
        """Cancel a task."""
        command = CancelTaskCommand(task_id=pk, owner_id=request.user.id)
        task_dto = self.service.cancel_task(command)
        serializer = self.get_serializer(task_dto)
        return Response(serializer.data)

    @action(detail=True, methods=["post"])
    def archive(self, request, pk=None):
        """Archive a task."""
        command = ArchiveTaskCommand(task_id=pk, owner_id=request.user.id)
        task_dto = self.service.archive_task(command)
        serializer = self.get_serializer(task_dto)
        return Response(serializer.data)

    @action(detail=True, methods=["post"])
    def reopen(self, request, pk=None):
        """Reopen a completed task."""
        command = ReopenTaskCommand(task_id=pk, owner_id=request.user.id)
        task_dto = self.service.reopen_task(command)
        serializer = self.get_serializer(task_dto)
        return Response(serializer.data)

    @action(detail=True, methods=["get"])
    def dependencies(self, request, pk=None):
        """Get task dependencies."""
        query = GetTaskDependenciesQuery(
            task_id=pk,
            owner_id=request.user.id,
            direction=request.query_params.get("direction", "both"),
        )
        deps = self.service.get_dependencies(query)
        serializer = TaskDependencySerializer(deps, many=True)
        return Response(serializer.data)

    @action(detail=False, methods=["get"])
    def overdue(self, request):
        """Get overdue tasks."""
        params = PaginationParams(
            page=int(request.query_params.get("page", 1)),
            page_size=int(request.query_params.get("page_size", 20)),
        )
        query = GetOverdueTasksQuery(owner_id=request.user.id, params=params)
        response = self.service.get_overdue_tasks(query)
        return Response(response.to_dict())

    @action(detail=False, methods=["get"])
    def today(self, request):
        """Get today's tasks."""
        today = date.today()
        start = timezone.make_aware(timezone.datetime.combine(today, timezone.datetime.min.time()))
        end = start + timedelta(days=1)

        tasks = self.get_queryset().filter(
            Q(due_date__gte=start, due_date__lt=end) |
            Q(start_date__gte=start, start_date__lt=end)
        ).exclude(status__in=["done", "cancelled"])

        serializer = self.get_serializer(tasks, many=True)
        return Response(serializer.data)


class TaskDependencyViewSet(viewsets.ModelViewSet):
    """Task dependency API."""
    permission_classes = [IsAuthenticated]
    serializer_class = TaskDependencySerializer

    def __init__(self, **kwargs):
        super().__init__(**kwargs)
        self.service = TaskService()

    def get_queryset(self):
        return TaskDependency.objects.filter(owner=self.request.user).select_related("predecessor", "successor")

    def get_serializer_class(self):
        if self.action == "create":
            return TaskDependencyCreateSerializer
        return TaskDependencySerializer

    def create(self, request, *args, **kwargs):
        command = CreateTaskDependencyCommand(
            owner_id=request.user.id,
            predecessor_id=request.data.get("predecessor"),
            successor_id=request.data.get("successor"),
            dependency_type=DependencyType(request.data.get("dependency_type", "finish_to_start")),
            lag=request.data.get("lag", timedelta(0)),
        )

        dep_dto = self.service.create_dependency(command)
        serializer = self.get_serializer(dep_dto)
        return Response(serializer.data, status=status.HTTP_201_CREATED)


class CalendarEventViewSet(viewsets.ModelViewSet):
    """Calendar event API."""
    permission_classes = [IsAuthenticated]
    serializer_class = CalendarEventSerializer

    def __init__(self, **kwargs):
        super().__init__(**kwargs)
        self.service = CalendarService()

    def get_queryset(self):
        return CalendarEvent.objects.for_owner(self.request.user).select_related(
            "task", "habit"
        ).prefetch_related("contacts", "tags")

    def get_serializer_class(self):
        if self.action in ["create", "update", "partial_update"]:
            return CalendarEventCreateSerializer
        return CalendarEventSerializer

    def list(self, request, *args, **kwargs):
        start = request.query_params.get("start")
        end = request.query_params.get("end")

        if not start or not end:
            return Response(
                {"error": "start and end query parameters are required"},
                status=status.HTTP_400_BAD_REQUEST,
            )

        query = GetCalendarEventsQuery(
            owner_id=request.user.id,
            start_date=start,
            end_date=end,
            event_types=request.query_params.getlist("event_types"),
            include_recurring=request.query_params.get("include_recurring", "true") == "true",
        )

        response = self.service.get_events(query)
        return Response(response.to_dict())

    def create(self, request, *args, **kwargs):
        command = CreateCalendarEventCommand(
            owner_id=request.user.id,
            title=request.data.get("title", ""),
            description=request.data.get("description", ""),
            event_type=EventType(request.data.get("event_type", "personal")),
            start=request.data.get("start"),
            end=request.data.get("end"),
            timezone=request.data.get("timezone", "UTC"),
            all_day=request.data.get("all_day", False),
            location=request.data.get("location", ""),
            contact_ids=request.data.get("contact_ids", []),
            recurrence_rule=request.data.get("recurrence_rule"),
            recurrence_exceptions=request.data.get("recurrence_exceptions", []),
            reminder_minutes=request.data.get("reminder_minutes", []),
            task_id=request.data.get("task_id"),
            habit_id=request.data.get("habit_id"),
        )

        event_dto = self.service.create_event(command)
        serializer = self.get_serializer(event_dto)
        return Response(serializer.data, status=status.HTTP_201_CREATED)


class TimeEntryViewSet(viewsets.ModelViewSet):
    """Time tracking API."""
    permission_classes = [IsAuthenticated]
    serializer_class = TimeEntrySerializer

    def __init__(self, **kwargs):
        super().__init__(**kwargs)
        self.service = TimeTrackingService()

    def get_queryset(self):
        return TimeEntry.objects.for_owner(self.request.user).select_related("task")

    def get_serializer_class(self):
        if self.action in ["create", "update", "partial_update"]:
            return TimeEntryCreateSerializer
        return TimeEntrySerializer

    def list(self, request, *args, **kwargs):
        params = PaginationParams(
            page=int(request.query_params.get("page", 1)),
            page_size=int(request.query_params.get("page_size", 20)),
        )

        query = GetTimeEntriesQuery(
            owner_id=request.user.id,
            params=params,
            task_id=request.query_params.get("task_id"),
            start_date=request.query_params.get("start_date"),
            end_date=request.query_params.get("end_date"),
        )

        response = self.service.get_entries(query)
        return Response(response.to_dict())

    @action(detail=False, methods=["post"])
    def start_timer(self, request):
        """Start a timer."""
        command = StartTimerCommand(
            owner_id=request.user.id,
            task_id=request.data.get("task_id"),
            description=request.data.get("description", ""),
        )

        entry_dto = self.service.start_timer(command)
        serializer = self.get_serializer(entry_dto)
        return Response(serializer.data, status=status.HTTP_201_CREATED)

    @action(detail=False, methods=["post"])
    def stop_timer(self, request):
        """Stop the running timer."""
        command = StopTimerCommand(owner_id=request.user.id)
        entry_dto = self.service.stop_timer(command)
        serializer = self.get_serializer(entry_dto)
        return Response(serializer.data)

    @action(detail=False, methods=["get"])
    def running_timer(self, request):
        """Get currently running timer."""
        entry = TimeEntry.objects.filter(owner=request.user, is_running=True).first()
        if entry:
            serializer = self.get_serializer(entry)
            return Response(serializer.data)
        return Response({"detail": "No running timer"}, status=status.HTTP_404_NOT_FOUND)


class TimeBlockViewSet(viewsets.ModelViewSet):
    """Time blocking API."""
    permission_classes = [IsAuthenticated]
    serializer_class = TimeBlockSerializer

    def __init__(self, **kwargs):
        super().__init__(**kwargs)
        self.service = SchedulingService()

    def get_queryset(self):
        return TimeBlock.objects.for_owner(self.request.user).select_related("task")

    def get_serializer_class(self):
        if self.action == "create":
            return TimeBlockCreateSerializer
        elif self.action in ["update", "partial_update"]:
            return TimeBlockUpdateSerializer
        return TimeBlockSerializer

    def create(self, request, *args, **kwargs):
        command = CreateTimeBlockCommand(
            owner_id=request.user.id,
            task_id=request.data.get("task_id"),
            start=request.data.get("start"),
            end=request.data.get("end"),
            timezone=request.data.get("timezone", "UTC"),
        )

        block_dto = self.service.create_time_block(command)
        serializer = self.get_serializer(block_dto)
        return Response(serializer.data, status=status.HTTP_201_CREATED)

    @action(detail=True, methods=["post"])
    def complete(self, request, pk=None):
        """Complete a time block."""
        command = CompleteTimeBlockCommand(block_id=pk, owner_id=request.user.id)
        block_dto = self.service.complete_time_block(command)
        serializer = self.get_serializer(block_dto)
        return Response(serializer.data)


class ScheduleViewSet(viewsets.GenericViewSet):
    """Schedule and availability API."""
    permission_classes = [IsAuthenticated]

    def __init__(self, **kwargs):
        super().__init__(**kwargs)
        self.service = SchedulingService()

    @action(detail=False, methods=["get"])
    def today(self, request):
        """Get today's schedule."""
        target_date = request.query_params.get("date")
        if target_date:
            target_date = date.fromisoformat(target_date)

        query = GetTodayScheduleQuery(
            owner_id=request.user.id,
            date=target_date,
            timezone=request.query_params.get("timezone", "UTC"),
        )

        schedule = self.service.get_today_schedule(query)
        serializer = TodayScheduleSerializer(schedule)
        return Response(serializer.data)

    @action(detail=False, methods=["get"])
    def weekly(self, request):
        """Get weekly schedule."""
        week_start = request.query_params.get("week_start")
        if week_start:
            week_start = date.fromisoformat(week_start)

        query = GetWeeklyScheduleQuery(
            owner_id=request.user.id,
            week_start=week_start,
            timezone=request.query_params.get("timezone", "UTC"),
        )

        schedule = self.service.get_weekly_schedule(query)
        serializer = WeeklyScheduleSerializer(schedule)
        return Response(serializer.data)

    @action(detail=False, methods=["get"])
    def available(self, request):
        """Find available time slots."""
        duration = int(request.query_params.get("duration", 60))
        start = request.query_params.get("start")
        end = request.query_params.get("end")

        if not start or not end:
            return Response(
                {"error": "start and end query parameters are required"},
                status=status.HTTP_400_BAD_REQUEST,
            )

        query = FindAvailableTimeQuery(
            owner_id=request.user.id,
            duration=duration,
            start_date=start,
            end_date=end,
            timezone=request.query_params.get("timezone", "UTC"),
            exclude_task_id=request.query_params.get("exclude_task_id"),
        )

        slots = self.service.find_available_time(query)
        serializer = AvailableTimeSerializer(slots, many=True)
        return Response(serializer.data)
