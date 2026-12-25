"""Projects API views."""
import uuid

from rest_framework import viewsets, status, mixins
from rest_framework.decorators import action
from rest_framework.exceptions import ValidationError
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
from shared.domain.exceptions import NotFoundError
from shared.pagination import PaginationParams, parse_ordering, parse_pagination_params


def _parse_uuid(raw, name):
    if raw is None or raw == "":
        return None
    try:
        return uuid.UUID(str(raw))
    except (ValueError, AttributeError, TypeError):
        raise ValidationError({name: ["A valid UUID is required."]})


def _parse_bool(query_params, name):
    raw = query_params.get(name)
    if raw is None:
        return None
    if raw.lower() in ("true", "1", "yes"):
        return True
    if raw.lower() in ("false", "0", "no"):
        return False
    raise ValidationError({name: ["Must be true or false."]})


def _parse_enum_list(enum_cls, query_params, name):
    values = []
    for raw in query_params.getlist(name):
        for part in str(raw).split(","):
            part = part.strip()
            if not part:
                continue
            try:
                values.append(enum_cls(part))
            except ValueError:
                raise ValidationError({name: [f"Invalid value: {part}"]})
    return values or None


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
        query = ListProjectsQuery(
            owner_id=request.user.id,
            params=parse_pagination_params(request.query_params),
            status=_parse_enum_list(ProjectStatus, request.query_params, "status"),
            priority=_parse_enum_list(
                ProjectPriority, request.query_params, "priority"
            ),
            search=request.query_params.get("search"),
            area_id=(request.query_params.get("area_id")
                     or request.query_params.get("area")),
            ordering=parse_ordering(
                request.query_params,
                allowed_fields={
                    "name", "status", "priority", "start_date", "target_date",
                    "budget", "created_at", "updated_at",
                },
                default=["-created_at"],
                aliases={"title": "name"},
            ),
        )

        response = self.service.list_projects(query)
        return Response(response.to_dict())

    def create(self, request, *args, **kwargs):
        serializer = ProjectCreateSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        data = serializer.validated_data
        command = CreateProjectCommand(
            owner_id=request.user.id,
            title=data["title"],
            description=data.get("description", ""),
            outcome=data.get("outcome", "") or "",
            status=ProjectStatus(data.get("status", ProjectStatus.IDEA.value)),
            priority=ProjectPriority(
                data.get("priority", ProjectPriority.MEDIUM.value)
            ),
            start_date=data.get("start_date"),
            target_date=data.get("target_date"),
            budget=data.get("budget"),
            budget_currency=data.get("budget_currency", "IRR"),
            color=data.get("color", "#6366f1"),
            icon=data.get("icon", ""),
            workflow_stages=data.get("workflow_stages") or [
                "backlog", "todo", "in_progress", "review", "done"
            ],
            area_id=data.get("area_id"),
            category_id=data.get("category_id"),
            tag_ids=data.get("tag_ids"),
        )

        project_dto = self.service.create_project(command)
        serializer = ProjectSerializer(project_dto)
        return Response(serializer.data, status=status.HTTP_201_CREATED)

    def update(self, request, *args, **kwargs):
        project_id = kwargs.get("pk")
        serializer = ProjectUpdateSerializer(data=request.data, partial=True)
        serializer.is_valid(raise_exception=True)
        data = serializer.validated_data
        command = UpdateProjectCommand(
            project_id=project_id,
            owner_id=request.user.id,
            title=data.get("title"),
            description=data.get("description"),
            outcome=data.get("outcome"),
            status=ProjectStatus(data["status"]) if data.get("status") else None,
            priority=ProjectPriority(data["priority"]) if data.get("priority") else None,
            start_date=data.get("start_date"),
            target_date=data.get("target_date"),
            budget=data.get("budget"),
            budget_currency=data.get("budget_currency"),
            color=data.get("color"),
            icon=data.get("icon"),
            workflow_stages=data.get("workflow_stages"),
            area_id=data.get("area_id"),
            category_id=data.get("category_id"),
            tag_ids=data.get("tag_ids"),
            fields_set=frozenset(data.keys()),
        )

        project_dto = self.service.update_project(command)
        serializer = ProjectSerializer(project_dto)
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
    def overview(self, request, pk=None):
        """Feature 38: tasks/goals/people/money/notes/attachments."""
        from modules.relations.application.rollups import project_overview
        project = self.service.project_repo.get_by_id(pk, request.user.id)
        return Response(project_overview(request.user, project))

    @action(detail=True, methods=["get"])
    def hub(self, request, pk=None):
        """Project hub: budget vs actual, tasks by status, milestones,
        linked goals/people/notes/attachments (superset of overview)."""
        from modules.relations.application.rollups import project_hub
        project = self.service.project_repo.get_by_id(pk, request.user.id)
        return Response(project_hub(request.user, project))

    @action(detail=True, methods=["get"])
    def rollup(self, request, pk=None):
        from modules.relations.application.rollups import project_rollup
        project = self.service.project_repo.get_by_id(pk, request.user.id)
        return Response({
            "project_id": str(project.id),
            "rollup": project_rollup(request.user, project),
        })

    @action(detail=True, methods=["get"])
    def financial_summary(self, request, pk=None):
        """Real totals from transactions linked to the project."""
        from modules.relations.application.rollups import project_money
        project = self.service.project_repo.get_by_id(pk, request.user.id)
        if not project:
            raise NotFoundError("Project not found")
        spent, income, _ = project_money(request.user, project)
        return Response({
            "project_id": str(project.id),
            "total_income": float(income),
            "total_expenses": float(spent),
            "net_amount": float(income - spent),
            "budget": float(project.budget) if project.budget is not None else None,
            "budget_currency": project.budget_currency,
            "budget_utilization": (
                float(spent / project.budget * 100)
                if project.budget else None),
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
        query = ListProjectNodesQuery(
            owner_id=request.user.id,
            project_id=_parse_uuid(
                request.query_params.get("project_id"), "project_id"
            ),
            parent_id=_parse_uuid(
                request.query_params.get("parent_id"), "parent_id"
            ),
            params=parse_pagination_params(request.query_params, default_page_size=50),
            is_active=_parse_bool(request.query_params, "is_active"),
            workflow_stage=request.query_params.get("workflow_stage"),
            search=request.query_params.get("search"),
            ordering=parse_ordering(
                request.query_params,
                allowed_fields={
                    "name", "sort_order", "workflow_stage", "is_active",
                    "created_at", "updated_at",
                },
                default=["sort_order", "name"],
            ),
        )

        response = self.service.list_nodes(query)
        return Response(response.to_dict())

    def create(self, request, *args, **kwargs):
        serializer = ProjectNodeCreateSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        data = serializer.validated_data
        command = CreateProjectNodeCommand(
            owner_id=request.user.id,
            project_id=data["project"].id,
            parent_id=data["parent"].id if data.get("parent") else None,
            name=data["name"],
            description=data.get("description", ""),
            color=data.get("color", "#6366f1"),
            icon=data.get("icon", ""),
            is_active=data.get("is_active", True),
            sort_order=data.get("sort_order", 0),
            workflow_stage=data.get("workflow_stage", "backlog"),
        )

        node_dto = self.service.create_node(command)
        serializer = ProjectNodeSerializer(node_dto)
        return Response(serializer.data, status=status.HTTP_201_CREATED)

    def update(self, request, *args, **kwargs):
        node_id = kwargs.get("pk")
        serializer = ProjectNodeUpdateSerializer(data=request.data, partial=True)
        serializer.is_valid(raise_exception=True)
        data = serializer.validated_data
        fields_set = set(data.keys())
        if "parent" in fields_set:
            fields_set.discard("parent")
            fields_set.add("parent_id")
        command = UpdateProjectNodeCommand(
            node_id=node_id,
            owner_id=request.user.id,
            name=data.get("name"),
            description=data.get("description"),
            color=data.get("color"),
            icon=data.get("icon"),
            is_active=data.get("is_active"),
            sort_order=data.get("sort_order"),
            workflow_stage=data.get("workflow_stage"),
            parent_id=data["parent"].id if data.get("parent") else None,
            fields_set=frozenset(fields_set),
        )

        node_dto = self.service.update_node(command)
        serializer = ProjectNodeSerializer(node_dto)
        return Response(serializer.data)

    def destroy(self, request, *args, **kwargs):
        # Route through the service so "cannot delete a node with
        # children" is enforced (default destroy soft-deleted anyway).
        command = DeleteProjectNodeCommand(
            node_id=kwargs.get("pk"), owner_id=request.user.id
        )
        self.service.delete_node(command)
        return Response(status=status.HTTP_204_NO_CONTENT)

    @action(detail=True, methods=["post"])
    def move(self, request, pk=None):
        """Move a node to a new parent."""
        command = MoveProjectNodeCommand(
            node_id=pk,
            owner_id=request.user.id,
            new_parent_id=_parse_uuid(
                request.data.get("new_parent_id"), "new_parent_id"
            ),
        )

        node_dto = self.service.move_node(command)
        serializer = self.get_serializer(node_dto)
        return Response(serializer.data)

    @action(detail=False, methods=["post"])
    def reorder(self, request):
        """Reorder multiple nodes."""
        project_id = _parse_uuid(request.data.get("project_id"), "project_id")
        if project_id is None:
            raise ValidationError({"project_id": ["This field is required."]})
        command = ReorderProjectNodesCommand(
            owner_id=request.user.id,
            project_id=project_id,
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
        query = ListMilestonesQuery(
            owner_id=request.user.id,
            project_id=_parse_uuid(
                request.query_params.get("project_id"), "project_id"
            ),
            project_node_id=_parse_uuid(
                request.query_params.get("project_node_id"), "project_node_id"
            ),
            params=parse_pagination_params(request.query_params),
            status=_parse_enum_list(MilestoneStatus, request.query_params, "status"),
            overdue_only=bool(_parse_bool(request.query_params, "overdue_only")),
            ordering=parse_ordering(
                request.query_params,
                allowed_fields={
                    "title", "status", "due_date", "created_at", "updated_at",
                },
                default=["due_date"],
            ),
        )

        response = self.service.list_milestones(query)
        return Response(response.to_dict())

    def create(self, request, *args, **kwargs):
        serializer = MilestoneCreateSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        data = serializer.validated_data
        command = CreateMilestoneCommand(
            owner_id=request.user.id,
            project_id=data["project"].id,
            project_node_id=(
                data["project_node"].id if data.get("project_node") else None
            ),
            title=data["title"],
            description=data.get("description", ""),
            due_date=data.get("due_date"),
        )

        milestone_dto = self.service.create_milestone(command)
        serializer = MilestoneSerializer(milestone_dto)
        return Response(serializer.data, status=status.HTTP_201_CREATED)

    def update(self, request, *args, **kwargs):
        milestone_id = kwargs.get("pk")
        serializer = MilestoneUpdateSerializer(data=request.data, partial=True)
        serializer.is_valid(raise_exception=True)
        data = serializer.validated_data
        fields_set = set(data.keys())
        if "project_node" in fields_set:
            fields_set.discard("project_node")
            fields_set.add("project_node_id")
        command = UpdateMilestoneCommand(
            milestone_id=milestone_id,
            owner_id=request.user.id,
            title=data.get("title"),
            description=data.get("description"),
            status=MilestoneStatus(data["status"]) if data.get("status") else None,
            due_date=data.get("due_date"),
            project_node_id=(
                data["project_node"].id if data.get("project_node") else None
            ),
            fields_set=frozenset(fields_set),
        )

        milestone_dto = self.service.update_milestone(command)
        serializer = MilestoneSerializer(milestone_dto)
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