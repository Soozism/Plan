"""Projects application DTOs."""
from __future__ import annotations
from datetime import datetime
from typing import Optional, List
import uuid
from pydantic import BaseModel, Field
from typing import Any, Dict
from shared.application.dto import BaseDTO, PaginatedResponse
from modules.projects.domain.enums import ProjectStatus, ProjectPriority, MilestoneStatus


class ProjectDTO(BaseDTO):
    id: uuid.UUID
    owner_id: uuid.UUID
    title: str
    description: str
    outcome: str = ""
    status: ProjectStatus
    priority: ProjectPriority
    start_date: Optional[datetime] = None
    target_date: Optional[datetime] = None
    completed_at: Optional[datetime] = None
    budget: Optional[float] = None
    budget_currency: str = "IRR"
    color: str = "#6366f1"
    icon: str = ""
    workflow_stages: List[str] = Field(default_factory=list)
    node_count: int = 0
    milestone_count: int = 0
    area_id: Optional[uuid.UUID] = None
    area_name: Optional[str] = None
    area_color: Optional[str] = None
    category_id: Optional[uuid.UUID] = None
    tag_ids: List[uuid.UUID] = Field(default_factory=list)
    rollup: Dict[str, Any] = Field(default_factory=dict)
    created_at: datetime
    updated_at: datetime


class ProjectNodeDTO(BaseDTO):
    id: uuid.UUID
    owner_id: uuid.UUID
    project_id: uuid.UUID
    parent_id: Optional[uuid.UUID] = None
    name: str
    description: str = ""
    color: str = "#6366f1"
    icon: str = ""
    is_active: bool = True
    sort_order: int = 0
    workflow_stage: str = "backlog"
    children: List["ProjectNodeDTO"] = Field(default_factory=list)
    created_at: datetime
    updated_at: datetime


class ProjectTreeDTO(BaseDTO):
    project: ProjectDTO
    root_nodes: List[ProjectNodeDTO]


class MilestoneDTO(BaseDTO):
    id: uuid.UUID
    owner_id: uuid.UUID
    project_id: uuid.UUID
    project_node_id: Optional[uuid.UUID] = None
    title: str
    description: str = ""
    status: MilestoneStatus
    due_date: Optional[datetime] = None
    completed_at: Optional[datetime] = None
    created_at: datetime
    updated_at: datetime


class ProjectProgressDTO(BaseDTO):
    project_id: uuid.UUID
    total_nodes: int
    completed_nodes: int
    in_progress_nodes: int
    total_milestones: int
    completed_milestones: int
    overall_progress: float
    total_tasks: int = 0
    completed_tasks: int = 0
    in_progress_tasks: int = 0


class ProjectFinancialSummaryDTO(BaseDTO):
    project_id: uuid.UUID
    total_income: float
    total_expenses: float
    net_amount: float
    budget: Optional[float] = None
    budget_currency: str = "IRR"
    budget_utilization: Optional[float] = None


class ProjectListResponse(PaginatedResponse[ProjectDTO]):
    pass


class ProjectNodeListResponse(PaginatedResponse[ProjectNodeDTO]):
    pass


class MilestoneListResponse(PaginatedResponse[MilestoneDTO]):
    pass


class ReorderNodesResponse(BaseDTO):
    updated_count: int