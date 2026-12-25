"""Goals application DTOs."""
from __future__ import annotations
from datetime import date, datetime
from decimal import Decimal
from typing import Any, Dict, Optional, List
import uuid
from pydantic import ConfigDict
from shared.application.dto import BaseDTO, PaginatedResponse
from shared.domain.value_objects import Money, Currency
from modules.goals.domain.enums import GoalType, KeyResultType, MilestoneStatus


class GoalDTO(BaseDTO):
    model_config = ConfigDict(from_attributes=True, use_enum_values=False)

    id: uuid.UUID
    owner_id: uuid.UUID
    title: str
    description: str
    goal_type: GoalType
    status: str
    start_date: Optional[date]
    target_date: Optional[date]
    completed_at: Optional[datetime]
    parent_goal_id: Optional[uuid.UUID]
    project_id: Optional[uuid.UUID]
    area_id: Optional[uuid.UUID] = None
    area_name: Optional[str] = None
    area_color: Optional[str] = None
    category_id: Optional[uuid.UUID] = None
    tag_ids: List[uuid.UUID] = []
    rollup: Dict[str, Any] = {}
    outcome: str = ""
    score: Optional[float] = None
    health: str = ""
    strict: Dict[str, Any] = {}
    people: list = []
    money: Dict[str, Any] = {}
    created_at: datetime
    updated_at: datetime


class GoalListResponse(PaginatedResponse[GoalDTO]):
    pass


class GoalDetailDTO(GoalDTO):
    key_results: List["KeyResultDTO"] = []
    milestones: List["MilestoneDTO"] = []
    progress: Optional["GoalProgressDTO"] = None


class KeyResultDTO(BaseDTO):
    model_config = ConfigDict(from_attributes=True, use_enum_values=False)

    id: uuid.UUID
    owner_id: uuid.UUID
    goal_id: uuid.UUID
    title: str
    description: str
    key_result_type: KeyResultType
    initial_value: Decimal
    current_value: Decimal
    target_value: Decimal
    unit: str
    weight: int
    source_type: str = "manual"
    source_id: Optional[uuid.UUID] = None
    computed_current: Optional[Decimal] = None
    progress: float = 0.0
    progress_percent: float = 0.0
    created_at: datetime
    updated_at: datetime


class KeyResultListResponse(PaginatedResponse[KeyResultDTO]):
    pass


class KeyResultProgressDTO(BaseDTO):
    model_config = ConfigDict(from_attributes=True, use_enum_values=False)

    percentage: Decimal
    achieved: bool
    current_value: Decimal
    target_value: Decimal


class MilestoneDTO(BaseDTO):
    model_config = ConfigDict(from_attributes=True, use_enum_values=False)

    id: uuid.UUID
    owner_id: uuid.UUID
    goal_id: uuid.UUID
    title: str
    description: str
    status: MilestoneStatus
    due_date: Optional[date]
    completed_at: Optional[datetime]
    created_at: datetime
    updated_at: datetime


class MilestoneListResponse(PaginatedResponse[MilestoneDTO]):
    pass


class GoalProgressDTO(BaseDTO):
    model_config = ConfigDict(from_attributes=True, use_enum_values=False)

    completed: int
    total: int
    percentage: Decimal
    is_complete: bool


class GoalSummaryDTO(BaseDTO):
    model_config = ConfigDict(from_attributes=True, use_enum_values=False)

    goal: GoalDTO
    key_results: List[KeyResultDTO] = []
    milestones: List[MilestoneDTO] = []
    progress: GoalProgressDTO