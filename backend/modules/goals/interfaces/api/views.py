"""Goals API views."""
from __future__ import annotations
from rest_framework import viewsets, status
from rest_framework.decorators import action
from rest_framework.response import Response
from django.utils import timezone
from modules.goals.interfaces.api.serializers import *
from modules.goals.application.services import GoalService, KeyResultService, MilestoneService
from modules.goals.application.commands import *
from modules.goals.application.queries import *
from modules.goals.domain.exceptions import (
    GoalNotFoundError,
    KeyResultNotFoundError,
    MilestoneNotFoundError,
    GoalStatusTransitionError,
    CircularGoalReferenceError,
    ValidationError,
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


class GoalViewSet(DomainErrorMixin, viewsets.ModelViewSet):
    """Goal viewset."""

    serializer_class = GoalSerializer
    create_serializer_class = CreateGoalSerializer
    update_serializer_class = UpdateGoalSerializer

    def __init__(self, **kwargs):
        super().__init__(**kwargs)
        self.service = GoalService()

    def get_queryset(self):
        from modules.goals.infrastructure.models import Goal
        return Goal.objects.filter(owner=self.request.user, is_deleted=False)

    def list(self, request, *args, **kwargs):
        query = ListGoalsQuery(
            owner_id=request.user.id,
            status=request.query_params.get("status"),
            goal_type=request.query_params.get("goal_type"),
            parent_goal_id=request.query_params.get("parent_goal_id"),
            project_id=request.query_params.get("project_id"),
            include_sub_goals=request.query_params.get("include_sub_goals") == "true",
            area_id=(request.query_params.get("area_id")
                     or request.query_params.get("area")),
        )
        response = self.service.list_goals(query)
        return _list_response(request, self.get_serializer, response.items)

    def retrieve(self, request, *args, **kwargs):
        goal = self.get_object()
        serializer = self.get_serializer(goal)
        return Response(serializer.data)

    def create(self, request, *args, **kwargs):
        serializer = self.create_serializer_class(data=request.data)
        serializer.is_valid(raise_exception=True)

        data = dict(serializer.validated_data)
        phase3_fields = {k: data.pop(k) for k in
                         ("horizon", "jalali_year", "jalali_quarter")
                         if k in data}
        command = CreateGoalCommand(owner_id=request.user.id, **data)
        try:
            goal = self.service.create_goal(command)
            if phase3_fields:
                from modules.goals.infrastructure.models import Goal
                row = Goal.objects.get(id=goal.id, owner=request.user)
                for field, value in phase3_fields.items():
                    setattr(row, field, value)
                row.save(update_fields=list(phase3_fields) + ["updated_at"])
                goal = row
            output_serializer = self.get_serializer(goal)
            return Response(output_serializer.data, status=status.HTTP_201_CREATED)
        except (CircularGoalReferenceError, ValidationError) as e:
            return Response({"error": str(e)}, status=status.HTTP_400_BAD_REQUEST)

    def update(self, request, *args, **kwargs):
        goal = self.get_object()
        serializer = self.update_serializer_class(data=request.data)
        serializer.is_valid(raise_exception=True)

        data = dict(serializer.validated_data)
        phase3_fields = {k: data.pop(k) for k in
                         ("horizon", "jalali_year", "jalali_quarter")
                         if k in data}
        command = UpdateGoalCommand(
            goal_id=goal.id, owner_id=request.user.id,
            fields_set=set(data.keys()), **data)
        try:
            updated = self.service.update_goal(command)
            if phase3_fields:
                for field, value in phase3_fields.items():
                    setattr(goal, field, value)
                goal.save(update_fields=list(phase3_fields) + ["updated_at"])
                updated = goal
            output_serializer = self.get_serializer(updated)
            return Response(output_serializer.data)
        except (CircularGoalReferenceError, ValidationError) as e:
            return Response({"error": str(e)}, status=status.HTTP_400_BAD_REQUEST)

    def destroy(self, request, *args, **kwargs):
        goal = self.get_object()
        cascade = request.query_params.get("cascade") == "true"

        command = DeleteGoalCommand(
            goal_id=goal.id,
            owner_id=request.user.id,
            cascade=cascade,
        )
        try:
            self.service.delete_goal(command)
            return Response(status=status.HTTP_204_NO_CONTENT)
        except ValidationError as e:
            return Response({"error": str(e)}, status=status.HTTP_400_BAD_REQUEST)

    @action(detail=True, methods=["post"])
    def start(self, request, pk=None):
        goal = self.get_object()
        command = StartGoalCommand(goal_id=goal.id, owner_id=request.user.id)
        try:
            started = self.service.start_goal(command)
            serializer = self.get_serializer(started)
            return Response(serializer.data)
        except GoalStatusTransitionError as e:
            return Response({"error": str(e)}, status=status.HTTP_400_BAD_REQUEST)

    @action(detail=True, methods=["post"])
    def complete(self, request, pk=None):
        goal = self.get_object()
        command = CompleteGoalCommand(goal_id=goal.id, owner_id=request.user.id)
        try:
            completed = self.service.complete_goal(command)
            serializer = self.get_serializer(completed)
            return Response(serializer.data)
        except GoalStatusTransitionError as e:
            return Response({"error": str(e)}, status=status.HTTP_400_BAD_REQUEST)

    @action(detail=True, methods=["post"])
    def pause(self, request, pk=None):
        goal = self.get_object()
        command = PauseGoalCommand(goal_id=goal.id, owner_id=request.user.id)
        try:
            paused = self.service.pause_goal(command)
            serializer = self.get_serializer(paused)
            return Response(serializer.data)
        except GoalStatusTransitionError as e:
            return Response({"error": str(e)}, status=status.HTTP_400_BAD_REQUEST)

    @action(detail=True, methods=["post"])
    def cancel(self, request, pk=None):
        goal = self.get_object()
        command = CancelGoalCommand(goal_id=goal.id, owner_id=request.user.id)
        try:
            cancelled = self.service.cancel_goal(command)
            serializer = self.get_serializer(cancelled)
            return Response(serializer.data)
        except GoalStatusTransitionError as e:
            return Response({"error": str(e)}, status=status.HTTP_400_BAD_REQUEST)

    @action(detail=True, methods=["get"])
    def rollup(self, request, pk=None):
        from modules.relations.application.rollups import goal_rollup
        goal = self.get_object()
        return Response({"goal_id": str(goal.id),
                         "rollup": goal_rollup(request.user, goal)})

    @action(detail=True, methods=["get"])
    def summary(self, request, pk=None):
        goal = self.get_object()
        query = GetGoalSummaryQuery(goal_id=goal.id, owner_id=request.user.id)
        summary = self.service.get_goal_summary(query)
        serializer = GoalSummarySerializer(summary)
        return Response(serializer.data)


class KeyResultViewSet(DomainErrorMixin, viewsets.ModelViewSet):
    """Key Result viewset."""

    serializer_class = KeyResultSerializer
    create_serializer_class = CreateKeyResultSerializer
    update_serializer_class = UpdateKeyResultSerializer

    def __init__(self, **kwargs):
        super().__init__(**kwargs)
        self.service = KeyResultService()

    def get_queryset(self):
        from modules.goals.infrastructure.models import KeyResult
        return KeyResult.objects.filter(owner=self.request.user, is_deleted=False).select_related("goal")

    def list(self, request, *args, **kwargs):
        query = ListKeyResultsQuery(
            owner_id=request.user.id,
            goal_id=request.query_params.get("goal_id"),
        )
        response = self.service.list_key_results(query)
        return _list_response(request, self.get_serializer, response.items)

    def create(self, request, *args, **kwargs):
        serializer = self.create_serializer_class(data=request.data)
        serializer.is_valid(raise_exception=True)

        command = CreateKeyResultCommand(
            owner_id=request.user.id,
            **serializer.validated_data,
        )
        try:
            kr = self.service.create_key_result(command)
            output_serializer = self.get_serializer(kr)
            return Response(output_serializer.data, status=status.HTTP_201_CREATED)
        except ValidationError as e:
            return Response({"error": str(e)}, status=status.HTTP_400_BAD_REQUEST)

    def retrieve(self, request, *args, **kwargs):
        kr = self.get_object()
        serializer = self.get_serializer(kr)
        return Response(serializer.data)

    def update(self, request, *args, **kwargs):
        kr = self.get_object()
        serializer = self.update_serializer_class(data=request.data, partial=True)
        serializer.is_valid(raise_exception=True)

        command = UpdateKeyResultCommand(
            key_result_id=kr.id,
            owner_id=request.user.id,
            fields_set=set(serializer.validated_data.keys()),
            **serializer.validated_data,
        )
        updated = self.service.update_key_result(command)
        output_serializer = self.get_serializer(updated)
        return Response(output_serializer.data)

    def destroy(self, request, *args, **kwargs):
        kr = self.get_object()
        command = DeleteKeyResultCommand(key_result_id=kr.id, owner_id=request.user.id)
        self.service.delete_key_result(command)
        return Response(status=status.HTTP_204_NO_CONTENT)

    @action(detail=True, methods=["post"])
    def progress(self, request, pk=None):
        kr = self.get_object()
        serializer = UpdateKeyResultProgressSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)

        command = UpdateKeyResultProgressCommand(
            key_result_id=kr.id,
            owner_id=request.user.id,
            **serializer.validated_data,
        )
        try:
            updated = self.service.update_progress(command)
            output_serializer = self.get_serializer(updated)
            return Response(output_serializer.data)
        except ValidationError as e:
            return Response({"error": str(e)}, status=status.HTTP_400_BAD_REQUEST)


class MilestoneViewSet(DomainErrorMixin, viewsets.ModelViewSet):
    """Milestone viewset."""

    serializer_class = MilestoneSerializer
    create_serializer_class = CreateMilestoneSerializer
    update_serializer_class = UpdateMilestoneSerializer

    def __init__(self, **kwargs):
        super().__init__(**kwargs)
        self.service = MilestoneService()

    def get_queryset(self):
        from modules.goals.infrastructure.models import Milestone
        return Milestone.objects.filter(owner=self.request.user, is_deleted=False).select_related("goal")

    def list(self, request, *args, **kwargs):
        query = ListMilestonesQuery(
            owner_id=request.user.id,
            goal_id=request.query_params.get("goal_id"),
            status=request.query_params.get("status"),
            upcoming_days=request.query_params.get("upcoming_days"),
        )
        response = self.service.list_milestones(query)
        return _list_response(request, self.get_serializer, response.items)

    def create(self, request, *args, **kwargs):
        serializer = self.create_serializer_class(data=request.data)
        serializer.is_valid(raise_exception=True)

        command = CreateMilestoneCommand(
            owner_id=request.user.id,
            **serializer.validated_data,
        )
        try:
            milestone = self.service.create_milestone(command)
            output_serializer = self.get_serializer(milestone)
            return Response(output_serializer.data, status=status.HTTP_201_CREATED)
        except ValidationError as e:
            return Response({"error": str(e)}, status=status.HTTP_400_BAD_REQUEST)

    def retrieve(self, request, *args, **kwargs):
        milestone = self.get_object()
        serializer = self.get_serializer(milestone)
        return Response(serializer.data)

    def update(self, request, *args, **kwargs):
        milestone = self.get_object()
        serializer = self.update_serializer_class(data=request.data, partial=True)
        serializer.is_valid(raise_exception=True)

        command = UpdateMilestoneCommand(
            milestone_id=milestone.id,
            owner_id=request.user.id,
            **serializer.validated_data,
        )
        updated = self.service.update_milestone(command)
        output_serializer = self.get_serializer(updated)
        return Response(output_serializer.data)

    def destroy(self, request, *args, **kwargs):
        milestone = self.get_object()
        command = DeleteMilestoneCommand(milestone_id=milestone.id, owner_id=request.user.id)
        self.service.delete_milestone(command)
        return Response(status=status.HTTP_204_NO_CONTENT)

    @action(detail=True, methods=["post"])
    def complete(self, request, pk=None):
        milestone = self.get_object()
        command = CompleteMilestoneCommand(milestone_id=milestone.id, owner_id=request.user.id)
        completed = self.service.complete_milestone(command)
        serializer = self.get_serializer(completed)
        return Response(serializer.data)