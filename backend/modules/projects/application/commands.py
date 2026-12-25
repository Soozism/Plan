"""Projects application commands."""
from __future__ import annotations
from dataclasses import dataclass, field
from datetime import datetime, timedelta
from typing import Optional, List
import uuid
from shared.application.commands import Command
from modules.projects.domain.enums import ProjectStatus, ProjectPriority, MilestoneStatus


@dataclass
class CreateProjectCommand(Command):
    owner_id: uuid.UUID
    title: str
    description: str = ""
    outcome: str = ""
    status: ProjectStatus = ProjectStatus.IDEA
    priority: ProjectPriority = ProjectPriority.MEDIUM
    start_date: Optional[datetime] = None
    target_date: Optional[datetime] = None
    budget: Optional[float] = None
    budget_currency: str = "IRR"
    color: str = "#6366f1"
    icon: str = ""
    workflow_stages: List[str] = field(default_factory=lambda: ["backlog", "todo", "in_progress", "review", "done"])
    area_id: Optional[uuid.UUID] = None
    category_id: Optional[uuid.UUID] = None
    tag_ids: Optional[List[uuid.UUID]] = None


@dataclass
class UpdateProjectCommand(Command):
    project_id: uuid.UUID
    owner_id: uuid.UUID
    title: Optional[str] = None
    description: Optional[str] = None
    outcome: Optional[str] = None
    status: Optional[ProjectStatus] = None
    priority: Optional[ProjectPriority] = None
    start_date: Optional[datetime] = None
    target_date: Optional[datetime] = None
    budget: Optional[float] = None
    budget_currency: Optional[str] = None
    color: Optional[str] = None
    icon: Optional[str] = None
    workflow_stages: Optional[List[str]] = None
    area_id: Optional[uuid.UUID] = None
    category_id: Optional[uuid.UUID] = None
    tag_ids: Optional[List[uuid.UUID]] = None
    fields_set: frozenset = frozenset()


@dataclass
class CompleteProjectCommand(Command):
    project_id: uuid.UUID
    owner_id: uuid.UUID


@dataclass
class CancelProjectCommand(Command):
    project_id: uuid.UUID
    owner_id: uuid.UUID


@dataclass
class CreateProjectNodeCommand(Command):
    owner_id: uuid.UUID
    project_id: uuid.UUID
    parent_id: Optional[uuid.UUID] = None
    name: str = ""
    description: str = ""
    color: str = "#6366f1"
    icon: str = ""
    is_active: bool = True
    sort_order: int = 0
    workflow_stage: str = "backlog"


@dataclass
class UpdateProjectNodeCommand(Command):
    node_id: uuid.UUID
    owner_id: uuid.UUID
    name: Optional[str] = None
    description: Optional[str] = None
    color: Optional[str] = None
    icon: Optional[str] = None
    is_active: Optional[bool] = None
    sort_order: Optional[int] = None
    workflow_stage: Optional[str] = None
    parent_id: Optional[uuid.UUID] = None
    fields_set: frozenset = frozenset()


@dataclass
class MoveProjectNodeCommand(Command):
    node_id: uuid.UUID
    owner_id: uuid.UUID
    new_parent_id: Optional[uuid.UUID] = None


@dataclass
class DeleteProjectNodeCommand(Command):
    node_id: uuid.UUID
    owner_id: uuid.UUID


@dataclass
class CreateMilestoneCommand(Command):
    owner_id: uuid.UUID
    project_id: uuid.UUID
    project_node_id: Optional[uuid.UUID] = None
    title: str = ""
    description: str = ""
    due_date: Optional[datetime] = None


@dataclass
class UpdateMilestoneCommand(Command):
    milestone_id: uuid.UUID
    owner_id: uuid.UUID
    title: Optional[str] = None
    description: Optional[str] = None
    status: Optional[MilestoneStatus] = None
    due_date: Optional[datetime] = None
    project_node_id: Optional[uuid.UUID] = None
    fields_set: frozenset = frozenset()


@dataclass
class CompleteMilestoneCommand(Command):
    milestone_id: uuid.UUID
    owner_id: uuid.UUID


@dataclass
class CancelMilestoneCommand(Command):
    milestone_id: uuid.UUID
    owner_id: uuid.UUID


@dataclass
class ReorderProjectNodesCommand(Command):
    owner_id: uuid.UUID
    project_id: uuid.UUID
    node_orders: List[dict]  # [{"node_id": uuid, "sort_order": int}]