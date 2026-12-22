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


class GoalViewSet(viewsets.ModelViewSet):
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
        )
        response = self.service.list_goals(query)
        serializer = self.get_serializer(response.items, many=True)
        return Response({
            "items": serializer.data,
            "total": response.total,
            "page": response.page,
            "page_size": response.page_size,
            "total_pages": response.total_pages,
        })

    def retrieve(self, request, *args, **kwargs):
        goal = self.get_object()
        serializer = self.get_serializer(goal)
        return Response(serializer.data)

    def create(self, request, *args, **kwargs):
        serializer = self.create_serializer_class(data=request.data)
        serializer.is_valid(raise_exception=True)

        command = CreateGoalCommand(
            owner_id=request.user.id,
            **serializer.validated_data,
        )
        try:
            goal = self.service.create_goal(command)
            output_serializer = self.get_serializer(goal)
            return Response(output_serializer.data, status=status.HTTP_201_CREATED)
        except (CircularGoalReferenceError, ValidationError) as e:
            return Response({"error": str(e)}, status=status.HTTP_400_BAD_REQUEST)

    def update(self, request, *args, **kwargs):
        goal = self.get_object()
        serializer = self.update_serializer_class(data=request.data)
        serializer.is_valid(raise_exception=True)

        command = UpdateGoalCommand(
            goal_id=goal.id,
            owner_id=request.user.id,
            **serializer.validated_data,
        )
        try:
            updated = self.service.update_goal(command)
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
    def summary(self, request, pk=None):
        goal = self.get_object()
        query = GetGoalSummaryQuery(goal_id=goal.id, owner_id=request.user.id)
        summary = self.service.get_goal_summary(query)
        serializer = GoalSummarySerializer(summary)
        return Response(serializer.data)


class KeyResultViewSet(viewsets.ModelViewSet):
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
        serializer = self.get_serializer(response.items, many=True)
        return Response({
            "items": serializer.data,
            "total": response.total,
        })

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


class MilestoneViewSet(viewsets.ModelViewSet):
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
        serializer = self.get_serializer(response.items, many=True)
        return Response({
            "items": serializer.data,
            "total": response.total,
        })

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