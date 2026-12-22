"""Projects application services."""
from __future__ import annotations
from datetime import datetime
from typing import Optional, List
import uuid
from django.db import transaction
from shared.application.services import ApplicationService
from shared.domain.exceptions import NotFoundError, ValidationError
from modules.projects.domain.exceptions import (
    ProjectNotFoundError,
    ProjectNodeNotFoundError,
    InvalidProjectTransitionError,
    CircularProjectNodeError,
)
from modules.projects.domain.entities import Project, ProjectNode, Milestone
from modules.projects.domain.enums import ProjectStatus, MilestoneStatus
from modules.projects.application.commands import *
from modules.projects.application.queries import *
from modules.projects.application.dto import *
from modules.projects.infrastructure.repositories import (
    ProjectRepository, ProjectNodeRepository, MilestoneRepository
)


class ProjectService(ApplicationService):
    """Project management service."""

    def __init__(self):
        super().__init__()
        self.project_repo = ProjectRepository()
        self.node_repo = ProjectNodeRepository()
        self.milestone_repo = MilestoneRepository()

    def create_project(self, command: CreateProjectCommand) -> ProjectDTO:
        project = Project(
            owner_id=command.owner_id,
            name=command.title,
            description=command.description,
            status=command.status,
            priority=command.priority,
            start_date=command.start_date,
            target_date=command.target_date,
            budget=command.budget,
            budget_currency=command.budget_currency,
            color=command.color,
            icon=command.icon,
            workflow_stages=command.workflow_stages,
        )

        project = self.project_repo.create(project)
        self.publish_domain_events(project)

        return self._project_to_dto(project)

    def update_project(self, command: UpdateProjectCommand) -> ProjectDTO:
        project = self.project_repo.get_by_id(command.project_id, command.owner_id)
        if not project:
            raise ProjectNotFoundError("Project not found")

        # The command/API name is ``title``; the model field is ``name``.
        # ``project`` is a model instance, so apply updates directly.
        updates = {}
        if command.title is not None:
            updates["name"] = command.title
        for field in ["description", "status", "priority", "start_date",
                      "target_date", "budget", "budget_currency", "color", "icon",
                      "workflow_stages"]:
            value = getattr(command, field)
            if value is not None:
                updates[field] = value

        for key, value in updates.items():
            setattr(project, key, value)
        self.project_repo.update(project)
        self.publish_domain_events(project)

        return self._project_to_dto(project)

    def complete_project(self, command: CompleteProjectCommand) -> ProjectDTO:
        project = self.project_repo.get_by_id(command.project_id, command.owner_id)
        if not project:
            raise ProjectNotFoundError("Project not found")

        project.complete()
        self.project_repo.update(project)
        self.publish_domain_events(project)

        return self._project_to_dto(project)

    def cancel_project(self, command: CancelProjectCommand) -> ProjectDTO:
        project = self.project_repo.get_by_id(command.project_id, command.owner_id)
        if not project:
            raise ProjectNotFoundError("Project not found")

        project.cancel()
        self.project_repo.update(project)
        self.publish_domain_events(project)

        return self._project_to_dto(project)

    def get_project(self, query: GetProjectQuery) -> ProjectDTO:
        project = self.project_repo.get_by_id(
            query.project_id, query.owner_id, query.include_deleted
        )
        if not project:
            raise ProjectNotFoundError("Project not found")

        dto = self._project_to_dto(project)
        if query.include_nodes:
            dto.node_count = self.node_repo.count_for_project(query.owner_id, query.project_id)
        if query.include_milestones:
            dto.milestone_count = self.milestone_repo.count_for_project(query.owner_id, query.project_id)

        return dto

    def list_projects(self, query: ListProjectsQuery) -> ProjectListResponse:
        qs = self.project_repo.for_owner(query.owner_id)

        if query.status:
            qs = qs.filter(status__in=[s.value for s in query.status])
        if query.priority:
            qs = qs.filter(priority__in=[p.value for p in query.priority])
        if query.search:
            qs = qs.filter(
                models.Q(title__icontains=query.search) |
                models.Q(description__icontains=query.search)
            )

        qs = qs.order_by(*query.ordering)
        items, total = self.project_repo.paginate(qs, query.params)

        return ProjectListResponse(
            items=[self._project_to_dto(p) for p in items],
            total=total,
            page=query.params.page,
            page_size=query.params.page_size,
            total_pages=(total + query.params.page_size - 1) // query.params.page_size,
        )

    def create_node(self, command: CreateProjectNodeCommand) -> ProjectNodeDTO:
        # Validate project exists
        project = self.project_repo.get_by_id(command.project_id, command.owner_id)
        if not project:
            raise ProjectNotFoundError("Project not found")

        # Validate parent if provided
        if command.parent_id:
            parent = self.node_repo.get_by_id(command.parent_id, command.owner_id)
            if not parent:
                raise ProjectNodeNotFoundError("Parent node not found")
            # command.project_id may be a str (from JSON) while
            # parent.project_id is a UUID; compare as strings.
            if str(parent.project_id) != str(command.project_id):
                raise ValidationError("Parent node belongs to different project")

        node = ProjectNode(
            owner_id=command.owner_id,
            project_id=command.project_id,
            parent_id=command.parent_id,
            name=command.name,
            description=command.description,
            color=command.color,
            icon=command.icon,
            is_active=command.is_active,
            sort_order=command.sort_order,
            workflow_stage=command.workflow_stage,
        )

        node = self.node_repo.create(node)
        project.add_node(node.id)
        self.project_repo.update(project)
        self.publish_domain_events(node)

        return self._node_to_dto(node)

    def update_node(self, command: UpdateProjectNodeCommand) -> ProjectNodeDTO:
        node = self.node_repo.get_by_id(command.node_id, command.owner_id)
        if not node:
            raise ProjectNodeNotFoundError("Node not found")

        updates = {}
        for field in ["name", "description", "color", "icon", "is_active", "sort_order", "workflow_stage"]:
            value = getattr(command, field)
            if value is not None:
                updates[field] = value

        if command.parent_id is not None:
            parent = self.node_repo.get_by_id(command.parent_id, command.owner_id)
            if not parent:
                raise ProjectNodeNotFoundError("Parent node not found")
            if parent.project_id != node.project_id:
                raise ValidationError("Parent node belongs to different project")
            node.parent_id = command.parent_id

        for key, value in updates.items():
            setattr(node, key, value)

        self.node_repo.update(node)
        self.publish_domain_events(node)

        return self._node_to_dto(node)

    def move_node(self, command: MoveProjectNodeCommand) -> ProjectNodeDTO:
        node = self.node_repo.get_by_id(command.node_id, command.owner_id)
        if not node:
            raise ProjectNodeNotFoundError("Node not found")

        # ``node`` is a model instance; validate and move it directly.
        if command.new_parent_id:
            if str(command.new_parent_id) == str(node.id):
                raise CircularProjectNodeError("Node cannot be its own parent")
            parent = self.node_repo.get_by_id(
                command.new_parent_id, command.owner_id
            )
            if not parent:
                raise ProjectNodeNotFoundError("Parent node not found")
            if parent.project_id != node.project_id:
                raise ValidationError("Parent node belongs to different project")
            ancestor = parent
            while ancestor is not None and ancestor.parent_id:
                if str(ancestor.parent_id) == str(node.id):
                    raise CircularProjectNodeError(
                        "Node cannot be moved under its own descendant"
                    )
                ancestor = self.node_repo.get_by_id(
                    ancestor.parent_id, command.owner_id
                )
        node.parent_id = command.new_parent_id
        self.node_repo.update(node)
        self.publish_domain_events(node)

        return self._node_to_dto(node)

    def delete_node(self, command: DeleteProjectNodeCommand) -> None:
        node = self.node_repo.get_by_id(command.node_id, command.owner_id)
        if not node:
            raise ProjectNodeNotFoundError("Node not found")

        # Check for children
        children = self.node_repo.get_children(command.owner_id, command.node_id)
        if children:
            raise ValidationError("Cannot delete node with children. Move or delete children first.")

        # Remove from project
        project = self.project_repo.get_by_id(node.project_id, command.owner_id)
        if project:
            project.remove_node(node.id)
            self.project_repo.update(project)

        self.node_repo.delete(node)
        self.publish_domain_events(node)

    def get_node(self, query: GetProjectNodeQuery) -> ProjectNodeDTO:
        node = self.node_repo.get_by_id(query.node_id, query.owner_id)
        if not node:
            raise ProjectNodeNotFoundError("Node not found")

        dto = self._node_to_dto(node)

        if query.include_children:
            children = self.node_repo.get_children(query.owner_id, query.node_id)
            dto.children = [self._node_to_dto(c) for c in children]

        if query.include_ancestors:
            # Could build ancestor path
            pass

        return dto

    def list_nodes(self, query: ListProjectNodesQuery) -> ProjectNodeListResponse:
        qs = self.node_repo.for_owner(query.owner_id)

        if query.project_id:
            qs = qs.filter(project_id=query.project_id)
        if query.parent_id:
            qs = qs.filter(parent_id=query.parent_id)
        if query.is_active is not None:
            qs = qs.filter(is_active=query.is_active)
        if query.workflow_stage:
            qs = qs.filter(workflow_stage=query.workflow_stage)
        if query.search:
            qs = qs.filter(
                models.Q(name__icontains=query.search) |
                models.Q(description__icontains=query.search)
            )

        qs = qs.order_by(*query.ordering)
        items, total = self.node_repo.paginate(qs, query.params)

        return ProjectNodeListResponse(
            items=[self._node_to_dto(n) for n in items],
            total=total,
            page=query.params.page,
            page_size=query.params.page_size,
            total_pages=(total + query.params.page_size - 1) // query.params.page_size,
        )

    def get_project_tree(self, query: GetProjectTreeQuery) -> ProjectTreeDTO:
        project = self.project_repo.get_by_id(query.project_id, query.owner_id)
        if not project:
            raise ProjectNotFoundError("Project not found")

        # Get all nodes for project
        all_nodes = self.node_repo.get_for_project(query.owner_id, query.project_id)
        nodes_by_id = {n.id: self._node_to_dto(n) for n in all_nodes}

        # Build tree
        root_nodes = []
        for node in all_nodes:
            dto = nodes_by_id[node.id]
            if node.parent_id:
                parent_dto = nodes_by_id.get(node.parent_id)
                if parent_dto:
                    parent_dto.children.append(dto)
            else:
                root_nodes.append(dto)

        return ProjectTreeDTO(
            project=self._project_to_dto(project),
            root_nodes=root_nodes,
        )

    def reorder_nodes(self, command: ReorderProjectNodesCommand) -> ReorderNodesResponse:
        updated = 0
        for item in command.node_orders:
            node = self.node_repo.get_by_id(item["node_id"], command.owner_id)
            if node and str(node.project_id) == str(command.project_id):
                node.sort_order = item["sort_order"]
                self.node_repo.update(node)
                updated += 1

        return ReorderNodesResponse(updated_count=updated)

    def create_milestone(self, command: CreateMilestoneCommand) -> MilestoneDTO:
        project = self.project_repo.get_by_id(command.project_id, command.owner_id)
        if not project:
            raise ProjectNotFoundError("Project not found")

        if command.project_node_id:
            node = self.node_repo.get_by_id(command.project_node_id, command.owner_id)
            # command.project_id may be a str (from JSON) while
            # node.project_id is a UUID; compare as strings.
            if not node or str(node.project_id) != str(command.project_id):
                raise ProjectNodeNotFoundError("Project node not found")

        milestone = Milestone(
            owner_id=command.owner_id,
            project_id=command.project_id,
            project_node_id=command.project_node_id,
            title=command.title,
            description=command.description,
            due_date=command.due_date,
        )

        milestone = self.milestone_repo.create(milestone)
        self.publish_domain_events(milestone)

        return self._milestone_to_dto(milestone)

    def update_milestone(self, command: UpdateMilestoneCommand) -> MilestoneDTO:
        milestone = self.milestone_repo.get_by_id(command.milestone_id, command.owner_id)
        if not milestone:
            raise NotFoundError("Milestone not found")

        if command.project_node_id is not None:
            if command.project_node_id:
                node = self.node_repo.get_by_id(command.project_node_id, command.owner_id)
                if not node or node.project_id != milestone.project_id:
                    raise ProjectNodeNotFoundError("Project node not found")
            milestone.project_node_id = command.project_node_id

        updates = {}
        for field in ["title", "description", "status", "due_date"]:
            value = getattr(command, field)
            if value is not None:
                updates[field] = value

        for key, value in updates.items():
            setattr(milestone, key, value)

        self.milestone_repo.update(milestone)

        return self._milestone_to_dto(milestone)

    def complete_milestone(self, command: CompleteMilestoneCommand) -> MilestoneDTO:
        milestone = self.milestone_repo.get_by_id(command.milestone_id, command.owner_id)
        if not milestone:
            raise NotFoundError("Milestone not found")

        milestone.complete()
        self.milestone_repo.update(milestone)

        return self._milestone_to_dto(milestone)

    def cancel_milestone(self, command: CancelMilestoneCommand) -> MilestoneDTO:
        milestone = self.milestone_repo.get_by_id(command.milestone_id, command.owner_id)
        if not milestone:
            raise NotFoundError("Milestone not found")

        milestone.cancel()
        self.milestone_repo.update(milestone)

        return self._milestone_to_dto(milestone)

    def list_milestones(self, query: ListMilestonesQuery) -> MilestoneListResponse:
        qs = self.milestone_repo.for_owner(query.owner_id)

        if query.project_id:
            qs = qs.filter(project_id=query.project_id)
        if query.project_node_id:
            qs = qs.filter(project_node_id=query.project_node_id)
        if query.status:
            qs = qs.filter(status__in=[s.value for s in query.status])
        if query.overdue_only:
            from shared.utilities.timezone import utc_now
            qs = qs.filter(due_date__lt=utc_now()).exclude(
                status__in=[MilestoneStatus.COMPLETED.value, MilestoneStatus.CANCELLED.value]
            )

        qs = qs.order_by(*query.ordering)
        items, total = self.milestone_repo.paginate(qs, query.params)

        return MilestoneListResponse(
            items=[self._milestone_to_dto(m) for m in items],
            total=total,
            page=query.params.page,
            page_size=query.params.page_size,
            total_pages=(total + query.params.page_size - 1) // query.params.page_size,
        )

    def get_project_progress(self, query: GetProjectProgressQuery) -> ProjectProgressDTO:
        project = self.project_repo.get_by_id(query.project_id, query.owner_id)
        if not project:
            raise ProjectNotFoundError("Project not found")

        nodes = self.node_repo.get_for_project(query.owner_id, query.project_id)
        milestones = self.milestone_repo.get_for_project(query.owner_id, query.project_id)

        total_nodes = len(nodes)
        completed_nodes = sum(1 for n in nodes if n.workflow_stage == "done")
        in_progress_nodes = sum(1 for n in nodes if n.workflow_stage == "in_progress")

        total_milestones = len(milestones)
        completed_milestones = sum(1 for m in milestones if m.status == MilestoneStatus.COMPLETED)

        overall_progress = 0.0
        if total_nodes > 0:
            overall_progress = (completed_nodes / total_nodes) * 100

        return ProjectProgressDTO(
            project_id=query.project_id,
            total_nodes=total_nodes,
            completed_nodes=completed_nodes,
            in_progress_nodes=in_progress_nodes,
            total_milestones=total_milestones,
            completed_milestones=completed_milestones,
            overall_progress=overall_progress,
        )

    def _project_to_dto(self, project) -> ProjectDTO:
        owner_id = getattr(project, 'owner_id', None)
        if owner_id is None and hasattr(project, 'owner'):
            owner_id = project.owner.id if project.owner else None

        return ProjectDTO(
            id=project.id,
            owner_id=owner_id,
            title=project.name,
            description=project.description,
            status=project.status,
            priority=project.priority,
            start_date=project.start_date,
            target_date=project.target_date,
            completed_at=project.completed_at,
            budget=project.budget,
            budget_currency=project.budget_currency,
            color=project.color,
            icon=project.icon,
            workflow_stages=project.workflow_stages,
            created_at=project.created_at,
            updated_at=project.updated_at,
            node_count=project.nodes.count() if hasattr(project, "nodes") else 0,
            milestone_count=(
                project.milestones.count() if hasattr(project, "milestones") else 0
            ),
        )

    def _node_to_dto(self, node) -> ProjectNodeDTO:
        owner_id = getattr(node, 'owner_id', None)
        if owner_id is None and hasattr(node, 'owner'):
            owner_id = node.owner.id if node.owner else None

        return ProjectNodeDTO(
            id=node.id,
            owner_id=owner_id,
            project_id=node.project_id,
            parent_id=node.parent_id,
            name=node.name,
            description=node.description,
            color=node.color,
            icon=node.icon,
            is_active=node.is_active,
            sort_order=node.sort_order,
            workflow_stage=node.workflow_stage,
            created_at=node.created_at,
            updated_at=node.updated_at,
        )

    def _milestone_to_dto(self, milestone) -> MilestoneDTO:
        owner_id = getattr(milestone, 'owner_id', None)
        if owner_id is None and hasattr(milestone, 'owner'):
            owner_id = milestone.owner.id if milestone.owner else None

        return MilestoneDTO(
            id=milestone.id,
            owner_id=owner_id,
            project_id=milestone.project_id,
            project_node_id=milestone.project_node_id,
            title=milestone.title,
            description=milestone.description,
            status=milestone.status,
            due_date=milestone.due_date,
            completed_at=milestone.completed_at,
            created_at=milestone.created_at,
            updated_at=milestone.updated_at,
        )


# Need to import models at the top
from django.db import models