"""
Planner API views.

Write payloads go through the ``*InputSerializer`` classes (both bare
and ``*_id`` relation keys, enum validation -> 400 instead of an
unhandled ``ValueError`` -> 500, ``estimated_duration`` in minutes) and
responses are rendered with the read serializers, which accept the
DTOs the services return as well as model instances.
"""
import uuid
from datetime import timedelta, date

from django.db.models import Q
from django.utils import timezone
from django.utils.dateparse import parse_datetime
from rest_framework import viewsets, status
from rest_framework.decorators import action
from rest_framework.exceptions import ValidationError
from rest_framework.permissions import IsAuthenticated
from rest_framework.response import Response

from modules.planner.domain.enums import (
    TaskStatus, TaskPriority, EventType, DependencyType,
)
from modules.planner.infrastructure.models import (
    Task, TaskDependency, CalendarEvent, TimeEntry, TimeBlock,
)
from modules.planner.interfaces.api.serializers import (
    TaskSerializer, TaskInputSerializer,
    TaskDependencySerializer, TaskDependencyInputSerializer,
    CalendarEventSerializer, CalendarEventInputSerializer,
    TimeEntrySerializer, TimeEntryInputSerializer, TimerStartInputSerializer,
    TimeBlockSerializer, TimeBlockInputSerializer,
    TodayScheduleSerializer, WeeklyScheduleSerializer,
    AvailableTimeSerializer,
)
from modules.planner.application.services import (
    TaskService, CalendarService, TimeTrackingService, SchedulingService,
)
from modules.planner.application.commands import (
    CreateTaskCommand, UpdateTaskCommand, CompleteTaskCommand,
    CancelTaskCommand, ArchiveTaskCommand, ReopenTaskCommand,
    CreateTaskDependencyCommand, CreateCalendarEventCommand,
    UpdateCalendarEventCommand, CreateTimeBlockCommand,
    UpdateTimeBlockCommand, CompleteTimeBlockCommand,
    StartTimerCommand, StopTimerCommand, CreateTimeEntryCommand,
)
from modules.planner.application.queries import (
    ListTasksQuery, GetTaskDependenciesQuery, GetCalendarEventsQuery,
    GetTimeEntriesQuery, GetTodayScheduleQuery, GetWeeklyScheduleQuery,
    FindAvailableTimeQuery, GetOverdueTasksQuery,
)
from shared.pagination import PaginationParams, parse_ordering, parse_pagination_params


def _query_uuid(request, *names):
    for name in names:
        raw = request.query_params.get(name)
        if raw:
            try:
                return uuid.UUID(str(raw))
            except (ValueError, AttributeError, TypeError):
                raise ValidationError({name: "A valid UUID is required."})
    return None


def _query_uuid_list(request, *names):
    values = []
    for name in names:
        for raw in request.query_params.getlist(name):
            for part in str(raw).split(","):
                part = part.strip()
                if not part:
                    continue
                try:
                    values.append(uuid.UUID(part))
                except (ValueError, AttributeError, TypeError):
                    raise ValidationError({name: "A valid UUID is required."})
        if values:
            break
    return values or None


def _query_enum_list(request, enum_cls, name):
    values = []
    for raw in request.query_params.getlist(name):
        for part in str(raw).split(","):
            part = part.strip()
            if not part:
                continue
            try:
                values.append(enum_cls(part))
            except ValueError:
                raise ValidationError({name: f"Invalid value: {part}"})
    return values or None


def _query_bool(request, name, default=None):
    raw = request.query_params.get(name)
    if raw is None:
        return default
    if raw.lower() in ("true", "1", "yes"):
        return True
    if raw.lower() in ("false", "0", "no"):
        return False
    raise ValidationError({name: "Must be true or false."})


def _validated(serializer_class, data):
    serializer = serializer_class(data=data)
    serializer.is_valid(raise_exception=True)
    return serializer.validated_data


def _paginated(response, serializer_class):
    """Paginated envelope with read-serializer items (frontend shape)."""
    data = response.to_dict()
    data["items"] = serializer_class(response.items, many=True).data
    return Response(data)


def _query_datetime(request, name, required=False):
    raw = request.query_params.get(name)
    if not raw:
        if required:
            raise ValidationError({name: "This query parameter is required."})
        return None
    parsed = parse_datetime(raw)
    if parsed is None:
        raise ValidationError({name: "Enter a valid ISO 8601 datetime."})
    if timezone.is_naive(parsed):
        parsed = timezone.make_aware(parsed, timezone.get_current_timezone())
    return parsed


def _query_date(request, name):
    raw = request.query_params.get(name)
    if not raw:
        return None
    try:
        return date.fromisoformat(raw)
    except ValueError:
        raise ValidationError({name: "Enter a valid ISO 8601 date."})


class TaskViewSet(viewsets.ModelViewSet):
    """Task management API."""

    permission_classes = [IsAuthenticated]
    serializer_class = TaskSerializer

    def __init__(self, **kwargs):
        super().__init__(**kwargs)
        self.service = TaskService()

    def get_queryset(self):
        return Task.objects.filter(owner=self.request.user, is_deleted=False).select_related(
            "project", "project_node", "goal", "parent_task", "category", "area"
        ).prefetch_related("tags")

    def list(self, request, *args, **kwargs):
        query = ListTasksQuery(
            owner_id=request.user.id,
            params=parse_pagination_params(request.query_params),
            status=_query_enum_list(request, TaskStatus, "status"),
            priority=_query_enum_list(request, TaskPriority, "priority"),
            project_id=_query_uuid(request, "project_id", "project"),
            project_node_id=_query_uuid(request, "project_node_id"),
            goal_id=_query_uuid(request, "goal_id", "goal"),
            tag_ids=_query_uuid_list(request, "tag_ids", "tags"),
            category_id=_query_uuid(request, "category_id", "category"),
            area_id=_query_uuid(request, "area_id", "area"),
            overdue_only=bool(_query_bool(request, "overdue_only", False)),
            due_before=_query_datetime(request, "due_before"),
            due_after=_query_datetime(request, "due_after"),
            search=request.query_params.get("search"),
            horizon=([h.strip() for h in
                      request.query_params.get("horizon", "").split(",")
                      if h.strip()] or None),
            milestone_id=_query_uuid(request, "milestone_id", "milestone"),
            ordering=parse_ordering(
                request.query_params,
                allowed_fields={
                    "title", "status", "priority", "start_date", "due_date",
                    "estimated_duration", "created_at", "updated_at",
                },
                default=["-priority", "due_date", "-created_at"],
            ),
        )
        return _paginated(self.service.list_tasks(query), TaskSerializer)

    def create(self, request, *args, **kwargs):
        data = _validated(TaskInputSerializer, request.data)
        command = CreateTaskCommand(
            owner_id=request.user.id,
            title=data.get("title", ""),
            description=data.get("description", ""),
            status=TaskStatus(data.get("status", TaskStatus.INBOX.value)),
            priority=TaskPriority(data.get("priority", TaskPriority.MEDIUM.value)),
            start_date=data.get("start_date"),
            due_date=data.get("due_date"),
            estimated_duration=data.get("estimated_duration"),
            project_id=data.get("project_id"),
            project_node_id=data.get("project_node_id"),
            goal_id=data.get("goal_id"),
            parent_task_id=data.get("parent_task_id"),
            tag_ids=data.get("tag_ids") or [],
            category_id=data.get("category_id"),
            area_id=data.get("area_id"),
            habit_id=data.get("habit_id"),
            contact_ids=data.get("contact_ids"),
            note_ids=data.get("note_ids"),
            horizon=data.get("horizon"),
            milestone_id=data.get("milestone_id"),
            board_order=data.get("board_order"),
        )
        task_dto = self.service.create_task(command)
        return Response(
            TaskSerializer(task_dto).data, status=status.HTTP_201_CREATED
        )

    def update(self, request, *args, **kwargs):
        data = _validated(TaskInputSerializer, request.data)
        command = UpdateTaskCommand(
            task_id=kwargs.get("pk"),
            owner_id=request.user.id,
            title=data.get("title"),
            description=data.get("description"),
            status=TaskStatus(data["status"]) if data.get("status") else None,
            priority=(
                TaskPriority(data["priority"]) if data.get("priority") else None
            ),
            start_date=data.get("start_date"),
            due_date=data.get("due_date"),
            estimated_duration=data.get("estimated_duration"),
            project_id=data.get("project_id"),
            project_node_id=data.get("project_node_id"),
            goal_id=data.get("goal_id"),
            parent_task_id=data.get("parent_task_id"),
            tag_ids=data.get("tag_ids"),
            category_id=data.get("category_id"),
            area_id=data.get("area_id"),
            habit_id=data.get("habit_id"),
            contact_ids=data.get("contact_ids"),
            note_ids=data.get("note_ids"),
            horizon=data.get("horizon"),
            milestone_id=data.get("milestone_id"),
            board_order=data.get("board_order"),
            # Keys present with an explicit null clear the field;
            # absent keys leave it untouched (partial update).
            fields_set=set(data.keys()),
        )
        task_dto = self.service.update_task(command)
        return Response(TaskSerializer(task_dto).data)

    @action(detail=True, methods=["post"])
    def move(self, request, pk=None):
        """Drag move/resize; conflicts + capacity in response (19)."""
        from modules.relations.application import phase3
        return Response(phase3.move_block(request.user, pk, request.data))

    @action(detail=True, methods=["post"])
    def complete(self, request, pk=None):
        """Complete a task."""
        task_dto = self.service.complete_task(
            CompleteTaskCommand(task_id=pk, owner_id=request.user.id)
        )
        return Response(TaskSerializer(task_dto).data)

    @action(detail=True, methods=["post"])
    def cancel(self, request, pk=None):
        """Cancel a task."""
        task_dto = self.service.cancel_task(
            CancelTaskCommand(task_id=pk, owner_id=request.user.id)
        )
        return Response(TaskSerializer(task_dto).data)

    @action(detail=True, methods=["post"])
    def archive(self, request, pk=None):
        """Archive a task."""
        task_dto = self.service.archive_task(
            ArchiveTaskCommand(task_id=pk, owner_id=request.user.id)
        )
        return Response(TaskSerializer(task_dto).data)

    @action(detail=True, methods=["post"])
    def reopen(self, request, pk=None):
        """Reopen a completed task."""
        task_dto = self.service.reopen_task(
            ReopenTaskCommand(task_id=pk, owner_id=request.user.id)
        )
        return Response(TaskSerializer(task_dto).data)

    @action(detail=True, methods=["get"])
    def dependencies(self, request, pk=None):
        """Get task dependencies."""
        query = GetTaskDependenciesQuery(
            task_id=pk,
            owner_id=request.user.id,
            direction=request.query_params.get("direction", "both"),
        )
        deps = self.service.get_dependencies(query)
        return Response(TaskDependencySerializer(deps, many=True).data)

    @action(detail=False, methods=["get"])
    def overdue(self, request):
        """Get overdue tasks."""
        query = GetOverdueTasksQuery(
            owner_id=request.user.id,
            params=parse_pagination_params(request.query_params),
        )
        return _paginated(self.service.get_overdue_tasks(query), TaskSerializer)

    @action(detail=False, methods=["get"])
    def today(self, request):
        """Get today's tasks."""
        today = date.today()
        start = timezone.make_aware(
            timezone.datetime.combine(today, timezone.datetime.min.time())
        )
        end = start + timedelta(days=1)
        tasks = self.get_queryset().filter(
            Q(due_date__gte=start, due_date__lt=end)
            | Q(start_date__gte=start, start_date__lt=end)
            | Q(horizon__in=["today", "evening"])
        ).exclude(status__in=["done", "cancelled"]).distinct()
        # Blocked tasks are excluded from today's suggestions (9),
        # unless ?include_blocked=true.
        if request.query_params.get("include_blocked") not in ("true", "1"):
            from modules.relations.application.phase2 import blocked_by
            tasks = [t for t in tasks if not blocked_by(request.user, t)]
        return Response(TaskSerializer(tasks, many=True).data)

    @action(detail=False, methods=["get"], url_path="next-actions")
    def next_actions(self, request):
        """Open unblocked next actions (feature 9)."""
        from modules.relations.application.phase2 import next_actions
        return Response(TaskSerializer(
            next_actions(request.user), many=True).data)

    @action(detail=False, methods=["get"], url_path="horizons")
    def horizons(self, request):
        """Tasks grouped by Things horizon (feature 28)."""
        from modules.relations.application.phase2 import HORIZONS, card_for
        grouped = {h: [] for h in HORIZONS}
        for task in self.get_queryset().exclude(
                status__in=["cancelled"])[:500]:
            grouped.setdefault(task.horizon or "inbox", []).append(
                card_for(request.user, "task", task))
        return Response({"horizons": grouped,
                         "counts": {k: len(v) for k, v in grouped.items()}})


class TaskDependencyViewSet(viewsets.ModelViewSet):
    """Task dependency API."""

    permission_classes = [IsAuthenticated]
    serializer_class = TaskDependencySerializer

    def __init__(self, **kwargs):
        super().__init__(**kwargs)
        self.service = TaskService()

    def get_queryset(self):
        return TaskDependency.objects.filter(
            owner=self.request.user
        ).select_related("predecessor", "successor")

    def create(self, request, *args, **kwargs):
        data = _validated(TaskDependencyInputSerializer, request.data)
        command = CreateTaskDependencyCommand(
            owner_id=request.user.id,
            predecessor_id=data["predecessor_id"],
            successor_id=data["successor_id"],
            dependency_type=DependencyType(
                data.get("dependency_type", DependencyType.FINISH_TO_START.value)
            ),
            lag=data.get("lag") or timedelta(0),
        )
        dep_dto = self.service.create_dependency(command)
        return Response(
            TaskDependencySerializer(dep_dto).data,
            status=status.HTTP_201_CREATED,
        )


class CalendarEventViewSet(viewsets.ModelViewSet):
    """Calendar event API."""

    permission_classes = [IsAuthenticated]
    serializer_class = CalendarEventSerializer

    def __init__(self, **kwargs):
        super().__init__(**kwargs)
        self.service = CalendarService()

    def get_queryset(self):
        return CalendarEvent.objects.filter(owner=self.request.user, is_deleted=False).select_related(
            "task", "habit", "area"
        ).prefetch_related("contacts")

    def list(self, request, *args, **kwargs):
        start = _query_datetime(request, "start", required=True)
        end = _query_datetime(request, "end", required=True)
        if end <= start:
            raise ValidationError({"end": "end must be after start."})
        query = GetCalendarEventsQuery(
            owner_id=request.user.id,
            start_date=start,
            end_date=end,
            event_types=_query_enum_list(request, EventType, "event_types"),
            include_recurring=bool(
                _query_bool(request, "include_recurring", True)
            ),
            area_id=_query_uuid(request, "area_id", "area"),
        )
        return _paginated(self.service.get_events(query), CalendarEventSerializer)

    def create(self, request, *args, **kwargs):
        data = _validated(CalendarEventInputSerializer, request.data)
        if not data.get("start") or not data.get("end"):
            raise ValidationError("start and end are required.")
        command = CreateCalendarEventCommand(
            owner_id=request.user.id,
            title=data.get("title", ""),
            description=data.get("description", ""),
            event_type=EventType(data.get("event_type", EventType.PERSONAL.value)),
            start=data["start"],
            end=data["end"],
            timezone=data.get("timezone", "UTC"),
            all_day=data.get("all_day", False),
            location=data.get("location", ""),
            contact_ids=data.get("contact_ids") or [],
            status=data.get("status", "confirmed"),
            recurrence_rule=data.get("recurrence_rule"),
            recurrence_exceptions=data.get("recurrence_exceptions", []),
            reminder_minutes=data.get("reminder_minutes", []),
            task_id=data.get("task_id"),
            habit_id=data.get("habit_id"),
            area_id=data.get("area_id"),
        )
        event_dto = self.service.create_event(command)
        return Response(
            CalendarEventSerializer(event_dto).data,
            status=status.HTTP_201_CREATED,
        )

    def update(self, request, *args, **kwargs):
        data = _validated(CalendarEventInputSerializer, request.data)
        command = UpdateCalendarEventCommand(
            event_id=kwargs.get("pk"),
            owner_id=request.user.id,
            title=data.get("title"),
            description=data.get("description"),
            event_type=(
                EventType(data["event_type"]) if data.get("event_type") else None
            ),
            start=data.get("start"),
            end=data.get("end"),
            timezone=data.get("timezone"),
            all_day=data.get("all_day"),
            location=data.get("location"),
            contact_ids=data.get("contact_ids"),
            status=data.get("status"),
            recurrence_rule=data.get("recurrence_rule"),
            recurrence_exceptions=data.get("recurrence_exceptions"),
            reminder_minutes=data.get("reminder_minutes"),
            task_id=data.get("task_id"),
            habit_id=data.get("habit_id"),
            area_id=data.get("area_id"),
            fields_set=set(data.keys()),
        )
        event_dto = self.service.update_event(command)
        return Response(CalendarEventSerializer(event_dto).data)


class TimeEntryViewSet(viewsets.ModelViewSet):
    """Time tracking API."""

    permission_classes = [IsAuthenticated]
    serializer_class = TimeEntrySerializer

    def __init__(self, **kwargs):
        super().__init__(**kwargs)
        self.service = TimeTrackingService()

    def get_queryset(self):
        return TimeEntry.objects.filter(owner=self.request.user, is_deleted=False).select_related("task")

    def list(self, request, *args, **kwargs):
        query = GetTimeEntriesQuery(
            owner_id=request.user.id,
            params=parse_pagination_params(request.query_params),
            task_id=_query_uuid(request, "task_id", "task"),
            start_date=_query_date(request, "start_date"),
            end_date=_query_date(request, "end_date"),
        )
        return _paginated(self.service.get_entries(query), TimeEntrySerializer)

    def create(self, request, *args, **kwargs):
        data = _validated(TimeEntryInputSerializer, request.data)
        command = CreateTimeEntryCommand(
            owner_id=request.user.id,
            task_id=data.get("task_id"),
            description=data.get("description", ""),
            start_time=data.get("start_time") or timezone.now(),
            end_time=data.get("end_time"),
            duration=data.get("duration"),
        )
        entry_dto = self.service.create_time_entry(command)
        return Response(
            TimeEntrySerializer(entry_dto).data, status=status.HTTP_201_CREATED
        )

    @action(detail=False, methods=["post"])
    def start_timer(self, request):
        """Start a timer."""
        data = _validated(TimerStartInputSerializer, request.data or {})
        command = StartTimerCommand(
            owner_id=request.user.id,
            task_id=data.get("task_id"),
            description=data.get("description", ""),
        )
        entry_dto = self.service.start_timer(command)
        return Response(
            TimeEntrySerializer(entry_dto).data, status=status.HTTP_201_CREATED
        )

    @action(detail=False, methods=["post"])
    def stop_timer(self, request):
        """Stop the running timer."""
        entry_dto = self.service.stop_timer(
            StopTimerCommand(owner_id=request.user.id)
        )
        return Response(TimeEntrySerializer(entry_dto).data)

    @action(detail=False, methods=["get"])
    def running_timer(self, request):
        """Get currently running timer."""
        entry = TimeEntry.objects.filter(
            owner=request.user, is_running=True, is_deleted=False
        ).select_related("task").first()
        if entry:
            return Response(TimeEntrySerializer(entry).data)
        return Response(
            {"detail": "No running timer"}, status=status.HTTP_404_NOT_FOUND
        )


class TimeBlockViewSet(viewsets.ModelViewSet):
    """Time blocking API."""

    permission_classes = [IsAuthenticated]
    serializer_class = TimeBlockSerializer

    def __init__(self, **kwargs):
        super().__init__(**kwargs)
        self.service = SchedulingService()

    def get_queryset(self):
        return TimeBlock.objects.filter(owner=self.request.user, is_deleted=False).select_related("task")

    def list(self, request, *args, **kwargs):
        blocks = self.get_queryset().order_by("start")
        items = TimeBlockSerializer(blocks, many=True).data
        return Response({
            "items": items,
            "total": len(items),
            "page": 1,
            "page_size": max(len(items), 1),
            "total_pages": 1,
            "has_next": False,
            "has_previous": False,
        })

    def create(self, request, *args, **kwargs):
        data = _validated(TimeBlockInputSerializer, request.data)
        # Phase 3 (19): titled/kind blocks and force-create go through
        # the phase-3 helper (conflict list + capacity in response).
        if data.get("title") or data.get("kind") or data.get("force") \
                or data.get("allow_conflict") or not data.get("task_id"):
            from modules.relations.application import phase3
            payload = phase3.create_block(request.user, {
                **request.data,
                "task_id": str(data["task_id"]) if data.get("task_id")
                else None,
                "start": data.get("start"), "end": data.get("end")})
            return Response(payload, status=status.HTTP_201_CREATED)
        if not data.get("task_id") or not data.get("start") or not data.get("end"):
            raise ValidationError("task, start and end are required.")
        command = CreateTimeBlockCommand(
            owner_id=request.user.id,
            task_id=data["task_id"],
            start=data["start"],
            end=data["end"],
            timezone=data.get("timezone", "UTC"),
        )
        block_dto = self.service.create_time_block(command)
        return Response(
            TimeBlockSerializer(block_dto).data, status=status.HTTP_201_CREATED
        )

    def update(self, request, *args, **kwargs):
        data = _validated(TimeBlockInputSerializer, request.data)
        # Phase 3 (19): drag move/resize with title/kind/force.
        if data.get("title") is not None or data.get("kind") \
                or data.get("force") or data.get("allow_conflict"):
            from modules.relations.application import phase3
            payload = phase3.move_block(request.user, kwargs.get("pk"), {
                **request.data, "start": data.get("start"),
                "end": data.get("end")})
            block = TimeBlock.objects.get(id=kwargs.get("pk"),
                                          owner=request.user)
            changed = []
            for field in ("is_completed", "is_cancelled"):
                if data.get(field) is not None:
                    setattr(block, field, data[field]); changed.append(field)
            if changed:
                block.save(update_fields=changed + ["updated_at"])
                payload.update({f: getattr(block, f) for f in changed})
            return Response(payload)
        command = UpdateTimeBlockCommand(
            block_id=kwargs.get("pk"),
            owner_id=request.user.id,
            start=data.get("start"),
            end=data.get("end"),
            task_id=data.get("task_id"),
            is_completed=data.get("is_completed"),
            is_cancelled=data.get("is_cancelled"),
        )
        block_dto = self.service.update_time_block(command)
        return Response(TimeBlockSerializer(block_dto).data)

    @action(detail=True, methods=["post"])
    def complete(self, request, pk=None):
        """Complete a time block."""
        block_dto = self.service.complete_time_block(
            CompleteTimeBlockCommand(block_id=pk, owner_id=request.user.id)
        )
        return Response(TimeBlockSerializer(block_dto).data)


class ScheduleViewSet(viewsets.GenericViewSet):
    """Schedule and availability API."""

    permission_classes = [IsAuthenticated]

    def __init__(self, **kwargs):
        super().__init__(**kwargs)
        self.service = SchedulingService()

    @action(detail=False, methods=["get"])
    def today(self, request):
        """Get today's schedule."""
        query = GetTodayScheduleQuery(
            owner_id=request.user.id,
            date=_query_date(request, "date"),
            timezone=request.query_params.get("timezone"),
        )
        schedule = self.service.get_today_schedule(query)
        return Response(TodayScheduleSerializer(schedule).data)

    @action(detail=False, methods=["get"])
    def weekly(self, request):
        """Get weekly schedule."""
        query = GetWeeklyScheduleQuery(
            owner_id=request.user.id,
            week_start=_query_date(request, "week_start"),
            timezone=request.query_params.get("timezone"),
        )
        schedule = self.service.get_weekly_schedule(query)
        return Response(WeeklyScheduleSerializer(schedule).data)

    @action(detail=False, methods=["get"])
    def available(self, request):
        """Find available time slots."""
        try:
            duration = int(request.query_params.get("duration", 60))
        except ValueError:
            raise ValidationError({"duration": "Enter a valid integer."})
        if not 1 <= duration <= 1440:
            raise ValidationError({"duration": "Must be between 1 and 1440."})
        query = FindAvailableTimeQuery(
            owner_id=request.user.id,
            duration=duration,
            start_date=_query_datetime(request, "start", required=True),
            end_date=_query_datetime(request, "end", required=True),
            timezone=request.query_params.get("timezone"),
            exclude_task_id=_query_uuid(request, "exclude_task_id"),
        )
        slots = self.service.find_available_time(query)
        return Response(AvailableTimeSerializer(slots, many=True).data)



class WeekBoardViewSet(viewsets.GenericViewSet):
    """GET /planner/week-board/?date=YYYY-MM-DD (Saturday..Friday).

    Response: {week_start, week_end, jalali_week_start/end, days[7]
    {date, jalali, weekday, tasks, habits, events, promises,
    budget_alerts, overdue_contacts, counts}, overdue_contacts,
    budget_alerts, next_actions, settings}.
    """
    permission_classes = [IsAuthenticated]

    def list(self, request):
        from modules.relations.application.phase2 import week_board
        anchor = _query_date(request, "date")
        return Response(week_board(request.user, anchor))
