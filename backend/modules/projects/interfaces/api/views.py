"""Projects API views."""
from rest_framework import viewsets, status, mixins
from rest_framework.decorators import action
from rest_framework.response import Response
from rest_framework.permissions import IsAuthenticated
from django.db import models
from modules.projects.infrastructure.models import Project, ProjectNode, Milestone
from modules.projects.interfaces.api.serializers import (
    ProjectSerializer, ProjectCreateSerializer, ProjectUpdateSerializer,
    ProjectNodeSerializer, ProjectNodeCreateSerializer, ProjectNodeUpdateSerializer,
    MilestoneSerializer, MilestoneCreateSerializer, MilestoneUpdateSerializer,
    ProjectTreeSerializer, ProjectProgressSerializer, ProjectFinancialSummarySerializer,
)
from modules.projects.application.services import ProjectService
from modules.projects.application.commands import *
from modules.projects.application.queries import *
from modules.projects.domain.enums import ProjectStatus, ProjectPriority, MilestoneStatus
from shared.pagination import PaginationParams


class ProjectViewSet(viewsets.ModelViewSet):
    """Project management API."""
    permission_classes = [IsAuthenticated]
    serializer_class = ProjectSerializer

    def __init__(self, **kwargs):
        super().__init__(**kwargs)
        self.service = ProjectService()

    def get_queryset(self):
        return Project.objects.for_owner(self.request.user)

    def get_serializer_class(self):
        if self.action == "create":
            return ProjectCreateSerializer
        elif self.action in ["update", "partial_update"]:
            return ProjectUpdateSerializer
        return ProjectSerializer

    def list(self, request, *args, **kwargs):
        params = PaginationParams(
            page=int(request.query_params.get("page", 1)),
            page_size=int(request.query_params.get("page_size", 20)),
        )

        query = ListProjectsQuery(
            owner_id=request.user.id,
            params=params,
            status=request.query_params.getlist("status"),
            priority=request.query_params.getlist("priority"),
            search=request.query_params.get("search"),
            ordering=request.query_params.getlist("ordering") or ["-created_at"],
        )

        response = self.service.list_projects(query)
        return Response(response.to_dict())

    def create(self, request, *args, **kwargs):
        command = CreateProjectCommand(
            owner_id=request.user.id,
            title=request.data.get("title", ""),
            description=request.data.get("description", ""),
            status=ProjectStatus(request.data.get("status", "idea")),
            priority=ProjectPriority(request.data.get("priority", "medium")),
            start_date=request.data.get("start_date"),
            target_date=request.data.get("target_date"),
            budget=request.data.get("budget"),
            budget_currency=request.data.get("budget_currency", "USD"),
            color=request.data.get("color", "#6366f1"),
            icon=request.data.get("icon", ""),
            workflow_stages=request.data.get("workflow_stages"),
        )

        project_dto = self.service.create_project(command)
        serializer = self.get_serializer(project_dto)
        return Response(serializer.data, status=status.HTTP_201_CREATED)

    def update(self, request, *args, **kwargs):
        project_id = kwargs.get("pk")
        command = UpdateProjectCommand(
            project_id=project_id,
            owner_id=request.user.id,
            title=request.data.get("title"),
            description=request.data.get("description"),
            status=ProjectStatus(request.data["status"]) if request.data.get("status") else None,
            priority=ProjectPriority(request.data["priority"]) if request.data.get("priority") else None,
            start_date=request.data.get("start_date"),
            target_date=request.data.get("target_date"),
            budget=request.data.get("budget"),
            budget_currency=request.data.get("budget_currency"),
            color=request.data.get("color"),
            icon=request.data.get("icon"),
            workflow_stages=request.data.get("workflow_stages"),
        )

        project_dto = self.service.update_project(command)
        serializer = self.get_serializer(project_dto)
        return Response(serializer.data)

    @action(detail=True, methods=["post"])
    def complete(self, request, pk=None):
        """Complete a project."""
        command = CompleteProjectCommand(project_id=pk, owner_id=request.user.id)
        project_dto = self.service.complete_project(command)
        serializer = self.get_serializer(project_dto)
        return Response(serializer.data)

    @action(detail=True, methods=["post"])
    def cancel(self, request, pk=None):
        """Cancel a project."""
        command = CancelProjectCommand(project_id=pk, owner_id=request.user.id)
        project_dto = self.service.cancel_project(command)
        serializer = self.get_serializer(project_dto)
        return Response(serializer.data)

    @action(detail=True, methods=["get"])
    def tree(self, request, pk=None):
        """Get project tree with all nodes."""
        query = GetProjectTreeQuery(owner_id=request.user.id, project_id=pk)
        tree = self.service.get_project_tree(query)
        serializer = ProjectTreeSerializer(tree)
        return Response(serializer.data)

    @action(detail=True, methods=["get"])
    def progress(self, request, pk=None):
        """Get project progress."""
        query = GetProjectProgressQuery(project_id=pk, owner_id=request.user.id)
        progress = self.service.get_project_progress(query)
        serializer = ProjectProgressSerializer(progress)
        return Response(serializer.data)

    @action(detail=True, methods=["get"])
    def financial_summary(self, request, pk=None):
        """Get project financial summary."""
        query = GetProjectFinancialSummaryQuery(project_id=pk, owner_id=request.user.id)
        # This would need a finance integration
        return Response({
            "project_id": pk,
            "total_income": 0,
            "total_expenses": 0,
            "net_amount": 0,
            "budget": None,
            "budget_currency": "USD",
            "budget_utilization": None,
        })


class ProjectNodeViewSet(viewsets.ModelViewSet):
    """Project node API."""
    permission_classes = [IsAuthenticated]
    serializer_class = ProjectNodeSerializer

    def __init__(self, **kwargs):
        super().__init__(**kwargs)
        self.service = ProjectService()

    def get_queryset(self):
        return ProjectNode.objects.for_owner(self.request.user).select_related("project", "parent")

    def get_serializer_class(self):
        if self.action == "create":
            return ProjectNodeCreateSerializer
        elif self.action in ["update", "partial_update"]:
            return ProjectNodeUpdateSerializer
        return ProjectNodeSerializer

    def list(self, request, *args, **kwargs):
        params = PaginationParams(
            page=int(request.query_params.get("page", 1)),
            page_size=int(request.query_params.get("page_size", 50)),
        )

        query = ListProjectNodesQuery(
            owner_id=request.user.id,
            project_id=request.query_params.get("project_id"),
            parent_id=request.query_params.get("parent_id"),
            params=params,
            is_active=request.query_params.get("is_active"),
            workflow_stage=request.query_params.get("workflow_stage"),
            search=request.query_params.get("search"),
            ordering=request.query_params.getlist("ordering") or ["sort_order", "name"],
        )

        response = self.service.list_nodes(query)
        return Response(response.to_dict())

    def create(self, request, *args, **kwargs):
        command = CreateProjectNodeCommand(
            owner_id=request.user.id,
            project_id=request.data.get("project"),
            parent_id=request.data.get("parent"),
            name=request.data.get("name", ""),
            description=request.data.get("description", ""),
            color=request.data.get("color", "#6366f1"),
            icon=request.data.get("icon", ""),
            is_active=request.data.get("is_active", True),
            sort_order=request.data.get("sort_order", 0),
            workflow_stage=request.data.get("workflow_stage", "backlog"),
        )

        node_dto = self.service.create_node(command)
        serializer = self.get_serializer(node_dto)
        return Response(serializer.data, status=status.HTTP_201_CREATED)

    def update(self, request, *args, **kwargs):
        node_id = kwargs.get("pk")
        command = UpdateProjectNodeCommand(
            node_id=node_id,
            owner_id=request.user.id,
            name=request.data.get("name"),
            description=request.data.get("description"),
            color=request.data.get("color"),
            icon=request.data.get("icon"),
            is_active=request.data.get("is_active"),
            sort_order=request.data.get("sort_order"),
            workflow_stage=request.data.get("workflow_stage"),
            parent_id=request.data.get("parent"),
        )

        node_dto = self.service.update_node(command)
        serializer = self.get_serializer(node_dto)
        return Response(serializer.data)

    @action(detail=True, methods=["post"])
    def move(self, request, pk=None):
        """Move a node to a new parent."""
        command = MoveProjectNodeCommand(
            node_id=pk,
            owner_id=request.user.id,
            new_parent_id=request.data.get("new_parent_id"),
        )

        node_dto = self.service.move_node(command)
        serializer = self.get_serializer(node_dto)
        return Response(serializer.data)

    @action(detail=False, methods=["post"])
    def reorder(self, request):
        """Reorder multiple nodes."""
        command = ReorderProjectNodesCommand(
            owner_id=request.user.id,
            project_id=request.data.get("project_id"),
            node_orders=request.data.get("node_orders", []),
        )

        response = self.service.reorder_nodes(command)
        return Response({"updated_count": response.updated_count})


class MilestoneViewSet(viewsets.ModelViewSet):
    """Milestone API."""
    permission_classes = [IsAuthenticated]
    serializer_class = MilestoneSerializer

    def __init__(self, **kwargs):
        super().__init__(**kwargs)
        self.service = ProjectService()

    def get_queryset(self):
        return Milestone.objects.for_owner(self.request.user).select_related("project", "project_node")

    def get_serializer_class(self):
        if self.action == "create":
            return MilestoneCreateSerializer
        elif self.action in ["update", "partial_update"]:
            return MilestoneUpdateSerializer
        return MilestoneSerializer

    def list(self, request, *args, **kwargs):
        params = PaginationParams(
            page=int(request.query_params.get("page", 1)),
            page_size=int(request.query_params.get("page_size", 20)),
        )

        query = ListMilestonesQuery(
            owner_id=request.user.id,
            project_id=request.query_params.get("project_id"),
            project_node_id=request.query_params.get("project_node_id"),
            params=params,
            status=request.query_params.getlist("status"),
            overdue_only=request.query_params.get("overdue_only") == "true",
            ordering=request.query_params.getlist("ordering") or ["due_date"],
        )

        response = self.service.list_milestones(query)
        return Response(response.to_dict())

    def create(self, request, *args, **kwargs):
        command = CreateMilestoneCommand(
            owner_id=request.user.id,
            project_id=request.data.get("project"),
            project_node_id=request.data.get("project_node"),
            title=request.data.get("title", ""),
            description=request.data.get("description", ""),
            due_date=request.data.get("due_date"),
        )

        milestone_dto = self.service.create_milestone(command)
        serializer = self.get_serializer(milestone_dto)
        return Response(serializer.data, status=status.HTTP_201_CREATED)

    def update(self, request, *args, **kwargs):
        milestone_id = kwargs.get("pk")
        command = UpdateMilestoneCommand(
            milestone_id=milestone_id,
            owner_id=request.user.id,
            title=request.data.get("title"),
            description=request.data.get("description"),
            status=MilestoneStatus(request.data["status"]) if request.data.get("status") else None,
            due_date=request.data.get("due_date"),
            project_node_id=request.data.get("project_node"),
        )

        milestone_dto = self.service.update_milestone(command)
        serializer = self.get_serializer(milestone_dto)
        return Response(serializer.data)

    @action(detail=True, methods=["post"])
    def complete(self, request, pk=None):
        """Complete a milestone."""
        command = CompleteMilestoneCommand(milestone_id=pk, owner_id=request.user.id)
        milestone_dto = self.service.complete_milestone(command)
        serializer = self.get_serializer(milestone_dto)
        return Response(serializer.data)

    @action(detail=True, methods=["post"])
    def cancel(self, request, pk=None):
        """Cancel a milestone."""
        command = CancelMilestoneCommand(milestone_id=pk, owner_id=request.user.id)
        milestone_dto = self.service.cancel_milestone(command)
        serializer = self.get_serializer(milestone_dto)
        return Response(serializer.data)