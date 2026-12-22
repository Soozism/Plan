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


class HabitViewSet(viewsets.ModelViewSet):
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
        )
        response = self.service.list_habits(query)
        serializer = self.get_serializer(response.items, many=True)
        return Response({
            "items": serializer.data,
            "total": response.total,
            "page": response.page,
            "page_size": response.page_size,
            "total_pages": response.total_pages,
        })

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
        except (HabitNotDueError, DuplicateCompletionError) as e:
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
        serializer = HabitCompletionSerializer(response.items, many=True)
        return Response({
            "items": serializer.data,
            "total": response.total,
        })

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