"""Habits API views."""
from __future__ import annotations
from rest_framework import viewsets, status
from rest_framework.decorators import action
from rest_framework.response import Response
from django.utils import timezone
from shared.domain.exceptions import ValidationError
from modules.habits.interfaces.api.serializers import *
from modules.habits.application.services import HabitService
from modules.habits.application.commands import *
from modules.habits.application.queries import *
from modules.habits.domain.exceptions import (
    HabitNotFoundError,
    HabitStatusError,
    HabitScheduleError,
    HabitCompletionError,
    DuplicateCompletionError,
    HabitNotDueError,
)



class DomainErrorMixin:
    """Map domain/input errors to 4xx instead of unhandled 500s.

    Services raise DomainError subclasses, invalid enum/date/UUID query
    params raise ValueError/Django ValidationError, and unique-constraint
    clashes raise IntegrityError; none of these were handled, so they
    surfaced as 500s.
    """

    def handle_exception(self, exc):
        from decimal import InvalidOperation

        from django.core.exceptions import ValidationError as DjangoValidationError
        from django.db import IntegrityError

        from shared.domain.exceptions import ConflictError, DomainError, NotFoundError

        if isinstance(exc, NotFoundError):
            return Response({"error": str(exc)}, status=status.HTTP_404_NOT_FOUND)
        if isinstance(exc, ConflictError):
            return Response({"error": str(exc)}, status=status.HTTP_409_CONFLICT)
        if isinstance(exc, DomainError):
            return Response({"error": str(exc)}, status=status.HTTP_400_BAD_REQUEST)
        if isinstance(exc, IntegrityError):
            return Response(
                {"error": "The request conflicts with existing data."},
                status=status.HTTP_409_CONFLICT,
            )
        if isinstance(exc, (ValueError, DjangoValidationError, InvalidOperation)):
            return Response({"error": str(exc)}, status=status.HTTP_400_BAD_REQUEST)
        return super().handle_exception(exc)


def _list_response(request, serializer_factory, items):
    """Standard list envelope honouring ?ordering=, ?page=, ?page_size=.

    Custom list() methods bypass DRF pagination/ordering entirely, so
    those params were silently ignored. Without params the full list is
    returned (what the frontend expects); ordering on an unknown field
    is a 400, not a 500.
    """
    items = list(items)
    ordering = request.query_params.get("ordering")
    if ordering:
        field = ordering.lstrip("-")
        if items and not hasattr(items[0], field):
            raise ValueError(f"Cannot order by '{field}'")
        def sort_key(item):
            value = getattr(item, field, None)
            return (value is None, getattr(value, "value", value))
        items.sort(key=sort_key, reverse=ordering.startswith("-"))
    total = len(items)
    page_param = request.query_params.get("page")
    page_size_param = request.query_params.get("page_size")
    if page_param is None and page_size_param is None:
        page, page_size, page_items = 1, total, items
    else:
        page = int(page_param) if page_param is not None else 1
        page_size = int(page_size_param) if page_size_param is not None else 20
        if page < 1 or page_size < 1:
            raise ValueError("page and page_size must be positive")
        page_size = min(page_size, 100)
        start = (page - 1) * page_size
        page_items = items[start:start + page_size]
    total_pages = (total + page_size - 1) // page_size if page_size else 1
    return Response({
        "items": serializer_factory(page_items, many=True).data,
        "total": total,
        "page": page,
        "page_size": page_size,
        "total_pages": total_pages,
        "has_next": page < total_pages,
        "has_previous": page > 1,
    })


class HabitViewSet(DomainErrorMixin, viewsets.ModelViewSet):
    """Habit viewset."""

    serializer_class = HabitSerializer
    create_serializer_class = CreateHabitSerializer
    update_serializer_class = UpdateHabitSerializer

    def __init__(self, **kwargs):
        super().__init__(**kwargs)
        self.service = HabitService()

    def get_queryset(self):
        from modules.habits.infrastructure.models import Habit
        return Habit.objects.filter(owner=self.request.user, is_deleted=False)

    def list(self, request, *args, **kwargs):
        query = ListHabitsQuery(
            owner_id=request.user.id,
            status=request.query_params.get("status"),
            schedule_type=request.query_params.get("schedule_type"),
            start_date=request.query_params.get("start_date"),
            end_date=request.query_params.get("end_date"),
            area_id=(request.query_params.get("area_id")
                     or request.query_params.get("area")),
        )
        response = self.service.list_habits(query)
        return _list_response(request, self.get_serializer, response.items)

    def retrieve(self, request, *args, **kwargs):
        habit = self.get_object()
        # Serialize the application DTO (nested schedule/goal/statistics),
        # same shape as list/create; the flat model instance has no such
        # attributes and crashes HabitSerializer.
        dto = self.service.get_habit(
            GetHabitQuery(habit_id=habit.id, owner_id=request.user.id)
        )
        serializer = self.get_serializer(dto)
        return Response(serializer.data)

    def create(self, request, *args, **kwargs):
        serializer = self.create_serializer_class(data=request.data)
        serializer.is_valid(raise_exception=True)

        command = CreateHabitCommand(
            owner_id=request.user.id,
            **serializer.validated_data,
        )
        try:
            habit = self.service.create_habit(command)
            output_serializer = self.get_serializer(habit)
            return Response(output_serializer.data, status=status.HTTP_201_CREATED)
        except HabitScheduleError as e:
            return Response({"error": str(e)}, status=status.HTTP_400_BAD_REQUEST)

    def update(self, request, *args, **kwargs):
        habit = self.get_object()
        serializer = self.update_serializer_class(data=request.data, partial=True)
        serializer.is_valid(raise_exception=True)

        command = UpdateHabitCommand(
            habit_id=habit.id,
            owner_id=request.user.id,
            fields_set=set(serializer.validated_data.keys()),
            **serializer.validated_data,
        )
        try:
            updated = self.service.update_habit(command)
            output_serializer = self.get_serializer(updated)
            return Response(output_serializer.data)
        except HabitScheduleError as e:
            return Response({"error": str(e)}, status=status.HTTP_400_BAD_REQUEST)

    def destroy(self, request, *args, **kwargs):
        habit = self.get_object()
        cascade = request.query_params.get("cascade") == "true"

        command = DeleteHabitCommand(
            habit_id=habit.id,
            owner_id=request.user.id,
            cascade=cascade,
        )
        try:
            self.service.delete_habit(command)
            return Response(status=status.HTTP_204_NO_CONTENT)
        except ValidationError as e:
            return Response({"error": str(e)}, status=status.HTTP_400_BAD_REQUEST)

    @action(detail=True, methods=["post"])
    def complete(self, request, pk=None):
        habit = self.get_object()
        serializer = CompleteHabitSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)

        command = CompleteHabitCommand(
            habit_id=habit.id,
            owner_id=request.user.id,
            **serializer.validated_data,
        )
        try:
            completion = self.service.complete_habit(command)
            output_serializer = HabitCompletionSerializer(completion)
            return Response(output_serializer.data, status=status.HTTP_201_CREATED)
        except (HabitStatusError, HabitNotDueError, DuplicateCompletionError) as e:
            return Response({"error": str(e)}, status=status.HTTP_400_BAD_REQUEST)

    @action(detail=True, methods=["post"])
    def skip(self, request, pk=None):
        habit = self.get_object()
        serializer = SkipHabitSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)

        command = SkipHabitCommand(
            habit_id=habit.id,
            owner_id=request.user.id,
            **serializer.validated_data,
        )
        try:
            completion = self.service.skip_habit(command)
            output_serializer = HabitCompletionSerializer(completion)
            return Response(output_serializer.data, status=status.HTTP_201_CREATED)
        except (HabitStatusError, HabitNotDueError, DuplicateCompletionError) as e:
            return Response({"error": str(e)}, status=status.HTTP_400_BAD_REQUEST)

    @action(detail=True, methods=["post"])
    def activate(self, request, pk=None):
        habit = self.get_object()
        command = ActivateHabitCommand(habit_id=habit.id, owner_id=request.user.id)
        try:
            activated = self.service.activate_habit(command)
            serializer = self.get_serializer(activated)
            return Response(serializer.data)
        except HabitStatusError as e:
            return Response({"error": str(e)}, status=status.HTTP_400_BAD_REQUEST)

    @action(detail=True, methods=["post"])
    def pause(self, request, pk=None):
        habit = self.get_object()
        command = PauseHabitCommand(habit_id=habit.id, owner_id=request.user.id)
        try:
            paused = self.service.pause_habit(command)
            serializer = self.get_serializer(paused)
            return Response(serializer.data)
        except HabitStatusError as e:
            return Response({"error": str(e)}, status=status.HTTP_400_BAD_REQUEST)

    @action(detail=True, methods=["post"])
    def archive(self, request, pk=None):
        habit = self.get_object()
        command = ArchiveHabitCommand(habit_id=habit.id, owner_id=request.user.id)
        archived = self.service.archive_habit(command)
        serializer = self.get_serializer(archived)
        return Response(serializer.data)

    @action(detail=True, methods=["post"])
    def unarchive(self, request, pk=None):
        habit = self.get_object()
        command = UnarchiveHabitCommand(habit_id=habit.id, owner_id=request.user.id)
        unarchived = self.service.unarchive_habit(command)
        serializer = self.get_serializer(unarchived)
        return Response(serializer.data)

    @action(detail=True, methods=["get"])
    def heatmap(self, request, pk=None):
        """GET /habits/habits/{id}/heatmap/?year_jalali=1405 (21)."""
        from modules.relations.application.phase2 import habit_heatmap
        habit = self.get_object()
        raw = (request.query_params.get("year_jalali")
               or request.query_params.get("jalali_year")
               or request.query_params.get("year"))
        try:
            year = int(raw) if raw else None
        except ValueError:
            return Response({"error": "year_jalali must be an integer"},
                            status=status.HTTP_400_BAD_REQUEST)
        return Response(habit_heatmap(request.user, habit, jalali_year=year))

    @action(detail=True, methods=["post"])
    def freeze(self, request, pk=None):
        return self._freeze_rest(request, pk, freeze=True)

    @action(detail=True, methods=["post"])
    def rest(self, request, pk=None):
        return self._freeze_rest(request, pk, freeze=False)

    def _freeze_rest(self, request, pk, freeze):
        from datetime import date as _date
        from modules.habits.infrastructure.models import (
            HabitCompletionRecord)
        habit = self.get_object()
        raw = request.data.get("date") or request.data.get("completion_date")
        try:
            day = _date.fromisoformat(raw) if raw else _date.today()
        except ValueError:
            return Response({"error": "date must be YYYY-MM-DD"},
                            status=status.HTTP_400_BAD_REQUEST)
        record, _ = HabitCompletionRecord.objects.update_or_create(
            owner=request.user, habit=habit, completion_date=day,
            defaults={"status": "skipped", "is_freeze": freeze,
                      "is_rest": not freeze,
                      "notes": request.data.get("notes", "")})
        return Response({
            "habit_id": str(habit.id), "date": day.isoformat(),
            "status": "freeze" if freeze else "rest",
            "is_freeze": record.is_freeze, "is_rest": record.is_rest,
        }, status=status.HTTP_201_CREATED)

    @action(detail=False, methods=["get"])
    def waitlist(self, request):
        habits = self.get_queryset().filter(waitlisted=True)
        return Response([{
            "id": str(h.id), "title": h.title, "status": h.status,
            "waitlisted": True, "kind": h.kind,
        } for h in habits])

    @action(detail=True, methods=["get"])
    def statistics(self, request, pk=None):
        habit = self.get_object()
        query = GetHabitStatisticsQuery(habit_id=habit.id, owner_id=request.user.id)
        statistics = self.service.get_habit_statistics(query)
        serializer = HabitStatisticsSerializer(statistics)
        return Response(serializer.data)

    @action(detail=True, methods=["get"])
    def completions(self, request, pk=None):
        habit = self.get_object()
        start_date = request.query_params.get("start_date")
        end_date = request.query_params.get("end_date")

        query = GetHabitCompletionsQuery(
            habit_id=habit.id,
            owner_id=request.user.id,
            start_date=start_date,
            end_date=end_date,
        )
        response = self.service.get_habit_completions(query)
        return _list_response(request, HabitCompletionSerializer, response.items)

    @action(detail=False, methods=["get"])
    def due_today(self, request):
        date_param = request.query_params.get("date")
        try:
            query = GetDueHabitsQuery(
                owner_id=request.user.id,
                date=date_param,
            )
        except ValueError:
            return Response(
                {"error": "date must be YYYY-MM-DD"},
                status=status.HTTP_400_BAD_REQUEST,
            )
        summary = self.service.get_due_habits(query)
        serializer = HabitSummaryListSerializer(summary)
        return Response(serializer.data)

    @action(detail=False, methods=["get"])
    def summary(self, request):
        # Aggregate across all of the requester's habits (not per-habit);
        # optional ?date=YYYY-MM-DD selects the due/completed day.
        date_param = request.query_params.get("date")
        try:
            query = GetHabitsSummaryQuery(owner_id=request.user.id, date=date_param)
        except ValueError:
            return Response(
                {"error": "date must be YYYY-MM-DD"},
                status=status.HTTP_400_BAD_REQUEST,
            )
        summary = self.service.get_habits_summary(query)
        serializer = HabitsSummarySerializer(summary)
        return Response(serializer.data)

    @action(detail=False, methods=["get"])
    def streaks(self, request):
        min_streak = request.query_params.get("min_streak")
        query = GetHabitStreaksQuery(
            owner_id=request.user.id,
            min_streak=int(min_streak) if min_streak else None,
        )
        streaks = self.service.get_habit_streaks(query)
        serializer = HabitStreakSerializer(streaks, many=True)
        return Response(serializer.data)

    @action(detail=True, methods=["post"])
    def update_stats(self, request, pk=None):
        habit = self.get_object()
        command = UpdateHabitStatisticsCommand(habit_id=habit.id, owner_id=request.user.id)
        stats = self.service.update_statistics(command)
        serializer = HabitStatisticsSerializer(stats)
        return Response(serializer.data)