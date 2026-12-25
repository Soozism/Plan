"""Projects domain entities."""
from __future__ import annotations
from dataclasses import dataclass, field
from datetime import datetime, timedelta
from typing import Optional, List
import uuid
from shared.domain.entities import AggregateRoot, Entity, ValueObject, DomainEvent
from modules.projects.domain.enums import ProjectStatus, ProjectPriority, MilestoneStatus


@dataclass
class ProjectCreated(DomainEvent):
    project_id: uuid.UUID
    name: str
    owner_id: uuid.UUID


@dataclass
class ProjectUpdated(DomainEvent):
    project_id: uuid.UUID
    changes: dict


@dataclass
class ProjectCompleted(DomainEvent):
    project_id: uuid.UUID
    completed_at: datetime


@dataclass
class ProjectNodeCreated(DomainEvent):
    node_id: uuid.UUID
    project_id: uuid.UUID
    parent_id: Optional[uuid.UUID]
    name: str


@dataclass
class ProjectNodeMoved(DomainEvent):
    node_id: uuid.UUID
    old_parent_id: Optional[uuid.UUID]
    new_parent_id: Optional[uuid.UUID]


@dataclass
class MilestoneCreated(DomainEvent):
    milestone_id: uuid.UUID
    project_id: uuid.UUID
    title: str


class Project(AggregateRoot):
    """Project aggregate root."""

    def __init__(
        self,
        id: uuid.UUID | None = None,
        owner_id: uuid.UUID | None = None,
        name: str = "",
        description: str = "",
        outcome: str = "",
        status: ProjectStatus = ProjectStatus.IDEA,
        priority: ProjectPriority = ProjectPriority.MEDIUM,
        start_date: Optional[datetime] = None,
        target_date: Optional[datetime] = None,
        budget: Optional[float] = None,
        budget_currency: str = "IRR",
        color: str = "#6366f1",
        icon: str = "",
        workflow_stages: List[str] = None,
    ):
        super().__init__(id)
        self.owner_id = owner_id
        self.name = name
        self.description = description
        self.outcome = outcome
        self.status = status
        self.priority = priority
        self.start_date = start_date
        self.target_date = target_date
        self.completed_at: Optional[datetime] = None
        self.budget = budget
        self.budget_currency = budget_currency
        self.color = color
        self.icon = icon
        self.workflow_stages = workflow_stages or [
            "backlog", "todo", "in_progress", "review", "done"
        ]
        self.node_ids: List[uuid.UUID] = []

    def update(self, **kwargs) -> None:
        allowed_fields = {
            "name", "description", "status", "priority", "start_date",
            "target_date", "budget", "budget_currency", "color", "icon",
            "workflow_stages",
        }
        changes = {}
        for key, value in kwargs.items():
            if key in allowed_fields and getattr(self, key) != value:
                changes[key] = {"old": getattr(self, key), "new": value}
                setattr(self, key, value)

        if changes:
            self.increment_version()
            self.add_domain_event(ProjectUpdated(
                project_id=self.id,
                changes=changes,
            ))

    def complete(self) -> None:
        if self.status == ProjectStatus.COMPLETED:
            raise InvalidProjectTransitionError("Project is already completed")
        if self.status == ProjectStatus.CANCELLED:
            raise InvalidProjectTransitionError("Cannot complete a cancelled project")

        self.status = ProjectStatus.COMPLETED
        self.completed_at = datetime.now()
        self.increment_version()
        self.add_domain_event(ProjectCompleted(
            project_id=self.id,
            completed_at=self.completed_at,
        ))

    def cancel(self) -> None:
        if self.status == ProjectStatus.COMPLETED:
            raise InvalidProjectTransitionError("Cannot cancel a completed project")
        if self.status == ProjectStatus.CANCELLED:
            raise InvalidProjectTransitionError("Project is already cancelled")

        self.status = ProjectStatus.CANCELLED
        self.increment_version()
        self.add_domain_event(ProjectUpdated(
            project_id=self.id,
            changes={"status": ProjectStatus.CANCELLED.value},
        ))

    def add_node(self, node_id: uuid.UUID) -> None:
        if node_id not in self.node_ids:
            self.node_ids.append(node_id)
            self.increment_version()

    def remove_node(self, node_id: uuid.UUID) -> None:
        if node_id in self.node_ids:
            self.node_ids.remove(node_id)
            self.increment_version()

    def validate_transition(self, new_status: ProjectStatus) -> bool:
        invalid_transitions = {
            ProjectStatus.COMPLETED: [ProjectStatus.IDEA, ProjectStatus.RESEARCH],
            ProjectStatus.CANCELLED: [ProjectStatus.COMPLETED],
        }
        if self.status in invalid_transitions and new_status in invalid_transitions[self.status]:
            return False
        return True


class ProjectNode(Entity):
    """Project node entity for hierarchical structure."""

    def __init__(
        self,
        id: uuid.UUID | None = None,
        owner_id: uuid.UUID | None = None,
        project_id: uuid.UUID | None = None,
        parent_id: Optional[uuid.UUID] = None,
        name: str = "",
        description: str = "",
        color: str = "#6366f1",
        icon: str = "",
        is_active: bool = True,
        sort_order: int = 0,
        workflow_stage: str = "backlog",
    ):
        super().__init__(id)
        self.owner_id = owner_id
        self.project_id = project_id
        self.parent_id = parent_id
        self.name = name
        self.description = description
        self.color = color
        self.icon = icon
        self.is_active = is_active
        self.sort_order = sort_order
        self.workflow_stage = workflow_stage
        self.child_ids: List[uuid.UUID] = []

    def move(self, new_parent_id: Optional[uuid.UUID]) -> None:
        old_parent_id = self.parent_id
        if new_parent_id == self.id:
            raise CircularProjectNodeError("Node cannot be its own parent")
        # Additional cycle detection would be done in application service
        self.parent_id = new_parent_id
        self.increment_version()
        self.add_domain_event(ProjectNodeMoved(
            node_id=self.id,
            old_parent_id=old_parent_id,
            new_parent_id=new_parent_id,
        ))

    def add_child(self, child_id: uuid.UUID) -> None:
        if child_id not in self.child_ids:
            self.child_ids.append(child_id)
            self.increment_version()

    def remove_child(self, child_id: uuid.UUID) -> None:
        if child_id in self.child_ids:
            self.child_ids.remove(child_id)
            self.increment_version()

    def reorder(self, new_sort_order: int) -> None:
        self.sort_order = new_sort_order
        self.increment_version()

    def change_stage(self, new_stage: str) -> None:
        self.workflow_stage = new_stage
        self.increment_version()


class Milestone(Entity):
    """Milestone entity."""

    def __init__(
        self,
        id: uuid.UUID | None = None,
        owner_id: uuid.UUID | None = None,
        project_id: uuid.UUID | None = None,
        project_node_id: Optional[uuid.UUID] = None,
        title: str = "",
        description: str = "",
        status: MilestoneStatus = MilestoneStatus.NOT_STARTED,
        due_date: Optional[datetime] = None,
        completed_at: Optional[datetime] = None,
    ):
        super().__init__(id)
        self.owner_id = owner_id
        self.project_id = project_id
        self.project_node_id = project_node_id
        self.title = title
        self.description = description
        self.status = status
        self.due_date = due_date
        self.completed_at = completed_at

    def complete(self) -> None:
        if self.status == MilestoneStatus.COMPLETED:
            return
        self.status = MilestoneStatus.COMPLETED
        self.completed_at = datetime.now()
        self.increment_version()

    def cancel(self) -> None:
        self.status = MilestoneStatus.CANCELLED
        self.increment_version()

    def is_overdue(self) -> bool:
        if self.due_date and self.status not in (MilestoneStatus.COMPLETED, MilestoneStatus.CANCELLED):
            return datetime.now() > self.due_date
        return False