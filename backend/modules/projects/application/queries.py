"""Projects application queries."""
from __future__ import annotations
from dataclasses import dataclass, field
from datetime import datetime
from typing import Optional, List
import uuid
from shared.application.queries import Query
from shared.pagination import PaginationParams
from modules.projects.domain.enums import ProjectStatus, ProjectPriority, MilestoneStatus


@dataclass
class GetProjectQuery(Query):
    project_id: uuid.UUID
    owner_id: uuid.UUID
    include_deleted: bool = False
    include_nodes: bool = True
    include_milestones: bool = True


@dataclass
class ListProjectsQuery(Query):
    owner_id: uuid.UUID
    params: PaginationParams = field(default_factory=PaginationParams)
    status: Optional[List[ProjectStatus]] = None
    priority: Optional[List[ProjectPriority]] = None
    search: Optional[str] = None
    area_id: Optional[uuid.UUID] = None
    ordering: List[str] = field(default_factory=lambda: ["-created_at"])


@dataclass
class GetProjectNodeQuery(Query):
    node_id: uuid.UUID
    owner_id: uuid.UUID
    include_children: bool = True
    include_ancestors: bool = False


@dataclass
class ListProjectNodesQuery(Query):
    owner_id: uuid.UUID
    project_id: Optional[uuid.UUID] = None
    parent_id: Optional[uuid.UUID] = None
    params: PaginationParams = field(default_factory=PaginationParams)
    is_active: Optional[bool] = None
    workflow_stage: Optional[str] = None
    search: Optional[str] = None
    ordering: List[str] = field(default_factory=lambda: ["sort_order", "name"])


@dataclass
class GetProjectTreeQuery(Query):
    owner_id: uuid.UUID
    project_id: uuid.UUID


@dataclass
class GetMilestoneQuery(Query):
    milestone_id: uuid.UUID
    owner_id: uuid.UUID


@dataclass
class ListMilestonesQuery(Query):
    owner_id: uuid.UUID
    project_id: Optional[uuid.UUID] = None
    project_node_id: Optional[uuid.UUID] = None
    params: PaginationParams = field(default_factory=PaginationParams)
    status: Optional[List[MilestoneStatus]] = None
    overdue_only: bool = False
    ordering: List[str] = field(default_factory=lambda: ["due_date"])


@dataclass
class GetProjectProgressQuery(Query):
    project_id: uuid.UUID
    owner_id: uuid.UUID


@dataclass
class GetProjectFinancialSummaryQuery(Query):
    project_id: uuid.UUID
    owner_id: uuid.UUID