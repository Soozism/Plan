"""Goals application commands."""
from __future__ import annotations
from dataclasses import dataclass
from datetime import date, datetime
from decimal import Decimal
from typing import Optional
import uuid
from shared.application.commands import Command
from modules.goals.domain.enums import GoalType, KeyResultType, MilestoneStatus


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


@dataclass
class UpdateKeyResultCommand(Command):
    key_result_id: uuid.UUID
    owner_id: uuid.UUID
    title: Optional[str] = None
    description: Optional[str] = None
    target_value: Optional[Decimal] = None
    unit: Optional[str] = None
    weight: Optional[int] = None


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