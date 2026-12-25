"""Goals application commands."""
from __future__ import annotations
from dataclasses import dataclass, field
from typing import List
from datetime import date, datetime
from decimal import Decimal
from typing import Optional
import uuid
from shared.application.commands import Command
from modules.goals.domain.enums import GoalType, KeyResultType, MilestoneStatus

def _coerce_enum(enum_cls, value):
    """Accept an enum member or its raw wire string (serializer/query param).

    Serializers (ChoiceField) and query params deliver raw strings while
    the services expect enum members (``.value``); without this every
    such call 500s with ``'str' object has no attribute 'value'``.
    Invalid values raise ValueError, which the API layer maps to 400.
    """
    if value is None or isinstance(value, enum_cls):
        return value
    return enum_cls(value)



@dataclass
class CreateGoalCommand(Command):
    owner_id: uuid.UUID
    title: str
    goal_type: GoalType = GoalType.LONG_TERM
    description: str = ""
    start_date: Optional[date] = None
    target_date: Optional[date] = None
    parent_goal_id: Optional[uuid.UUID] = None
    project_id: Optional[uuid.UUID] = None
    area_id: Optional[uuid.UUID] = None
    category_id: Optional[uuid.UUID] = None
    tag_ids: Optional[List[uuid.UUID]] = None
    outcome: str = ""
    score: Optional[Decimal] = None
    health: str = ""
    key_results: Optional[list] = None
    strict: bool = False

    def __post_init__(self):
        self.goal_type = _coerce_enum(GoalType, self.goal_type)


@dataclass
class UpdateGoalCommand(Command):
    goal_id: uuid.UUID
    owner_id: uuid.UUID
    title: Optional[str] = None
    description: Optional[str] = None
    goal_type: Optional[GoalType] = None
    start_date: Optional[date] = None
    target_date: Optional[date] = None
    parent_goal_id: Optional[uuid.UUID] = None
    project_id: Optional[uuid.UUID] = None
    area_id: Optional[uuid.UUID] = None
    category_id: Optional[uuid.UUID] = None
    tag_ids: Optional[List[uuid.UUID]] = None
    outcome: Optional[str] = None
    score: Optional[Decimal] = None
    health: Optional[str] = None
    strict: bool = False
    fields_set: set = field(default_factory=set)

    def __post_init__(self):
        self.goal_type = _coerce_enum(GoalType, self.goal_type)


@dataclass
class StartGoalCommand(Command):
    goal_id: uuid.UUID
    owner_id: uuid.UUID


@dataclass
class CompleteGoalCommand(Command):
    goal_id: uuid.UUID
    owner_id: uuid.UUID


@dataclass
class PauseGoalCommand(Command):
    goal_id: uuid.UUID
    owner_id: uuid.UUID


@dataclass
class CancelGoalCommand(Command):
    goal_id: uuid.UUID
    owner_id: uuid.UUID


@dataclass
class DeleteGoalCommand(Command):
    goal_id: uuid.UUID
    owner_id: uuid.UUID
    cascade: bool = False


@dataclass
class CreateKeyResultCommand(Command):
    owner_id: uuid.UUID
    goal_id: uuid.UUID
    title: str
    key_result_type: KeyResultType
    target_value: Decimal
    initial_value: Decimal = Decimal("0")
    unit: str = ""
    weight: int = 1
    description: str = ""
    source_type: str = "manual"
    source_id: Optional[uuid.UUID] = None
    current_value: Optional[Decimal] = None

    def __post_init__(self):
        self.key_result_type = _coerce_enum(KeyResultType, self.key_result_type)


@dataclass
class UpdateKeyResultCommand(Command):
    key_result_id: uuid.UUID
    owner_id: uuid.UUID
    title: Optional[str] = None
    description: Optional[str] = None
    target_value: Optional[Decimal] = None
    unit: Optional[str] = None
    weight: Optional[int] = None
    source_type: Optional[str] = None
    source_id: Optional[uuid.UUID] = None
    fields_set: set = field(default_factory=set)


@dataclass
class UpdateKeyResultProgressCommand(Command):
    key_result_id: uuid.UUID
    owner_id: uuid.UUID
    current_value: Decimal


@dataclass
class DeleteKeyResultCommand(Command):
    key_result_id: uuid.UUID
    owner_id: uuid.UUID


@dataclass
class CreateMilestoneCommand(Command):
    owner_id: uuid.UUID
    goal_id: uuid.UUID
    title: str
    due_date: Optional[date] = None
    description: str = ""


@dataclass
class UpdateMilestoneCommand(Command):
    milestone_id: uuid.UUID
    owner_id: uuid.UUID
    title: Optional[str] = None
    description: Optional[str] = None
    due_date: Optional[date] = None


@dataclass
class CompleteMilestoneCommand(Command):
    milestone_id: uuid.UUID
    owner_id: uuid.UUID


@dataclass
class DeleteMilestoneCommand(Command):
    milestone_id: uuid.UUID
    owner_id: uuid.UUID


@dataclass
class RecalculateGoalProgressCommand(Command):
    goal_id: uuid.UUID
    owner_id: uuid.UUID