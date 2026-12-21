"""Goals domain entities."""
from __future__ import annotations
from dataclasses import dataclass, field
from datetime import date, datetime
from decimal import Decimal
from typing import Self, Optional
from uuid import UUID, uuid4
from shared.domain.entities import Entity, AggregateRoot
from modules.goals.domain.enums import GoalType, KeyResultType, MilestoneStatus
from modules.goals.domain.value_objects import GoalProgress, KeyResultProgress, MilestoneProgress


@dataclass
class Goal(AggregateRoot):
    """Goal aggregate root."""

    owner_id: UUID
    title: str
    description: str = ""
    goal_type: GoalType = GoalType.LONG_TERM
    status: str = "not_started"
    start_date: date | None = None
    target_date: date | None = None
    completed_at: datetime | None = None
    parent_goal_id: UUID | None = None
    project_id: UUID | None = None
    key_results: list["KeyResult"] = field(default_factory=list)
    milestones: list["Milestone"] = field(default_factory=list)

    @classmethod
    def create(
        cls,
        owner_id: UUID,
        title: str,
        goal_type: GoalType = GoalType.LONG_TERM,
        description: str = "",
        start_date: date | None = None,
        target_date: date | None = None,
        parent_goal_id: UUID | None = None,
        project_id: UUID | None = None,
    ) -> Self:
        return cls(
            id=uuid4(),
            owner_id=owner_id,
            title=title,
            description=description,
            goal_type=goal_type,
            status="not_started",
            start_date=start_date,
            target_date=target_date,
            parent_goal_id=parent_goal_id,
            project_id=project_id,
        )

    def start(self) -> None:
        if self.status != "not_started":
            raise ValueError(f"Cannot start goal with status {self.status}")
        self.status = "in_progress"
        if self.start_date is None:
            self.start_date = date.today()
        self._record_event("goal_started", {"goal_id": str(self.id)})

    def complete(self) -> None:
        if self.status in ("completed", "cancelled"):
            raise ValueError(f"Cannot complete goal with status {self.status}")
        self.status = "completed"
        self.completed_at = datetime.utcnow()
        self._record_event("goal_completed", {"goal_id": str(self.id)})

    def pause(self) -> None:
        if self.status != "in_progress":
            raise ValueError(f"Cannot pause goal with status {self.status}")
        self.status = "on_hold"
        self._record_event("goal_paused", {"goal_id": str(self.id)})

    def cancel(self) -> None:
        if self.status in ("completed", "cancelled"):
            raise ValueError(f"Cannot cancel goal with status {self.status}")
        self.status = "cancelled"
        self._record_event("goal_cancelled", {"goal_id": str(self.id)})

    def add_key_result(self, key_result: "KeyResult") -> None:
        self.key_results.append(key_result)

    def remove_key_result(self, key_result_id: UUID) -> None:
        self.key_results = [kr for kr in self.key_results if kr.id != key_result_id]

    def add_milestone(self, milestone: "Milestone") -> None:
        self.milestones.append(milestone)

    def remove_milestone(self, milestone_id: UUID) -> None:
        self.milestones = [m for m in self.milestones if m.id != milestone_id]

    def calculate_progress(self) -> GoalProgress:
        completed = sum(1 for kr in self.key_results if kr.is_achieved)
        total = len(self.key_results)
        return GoalProgress.calculate(completed, total)

    def update_from_key_results(self) -> None:
        progress = self.calculate_progress()
        if progress.is_complete and self.status != "completed":
            self.complete()


@dataclass
class KeyResult(Entity):
    """Key Result entity."""

    goal_id: UUID
    title: str
    description: str = ""
    key_result_type: KeyResultType = KeyResultType.NUMBER
    initial_value: Decimal = Decimal("0")
    current_value: Decimal = Decimal("0")
    target_value: Decimal = Decimal("0")
    unit: str = ""
    weight: int = 1

    @classmethod
    def create(
        cls,
        goal_id: UUID,
        title: str,
        key_result_type: KeyResultType,
        target_value: Decimal,
        initial_value: Decimal = Decimal("0"),
        unit: str = "",
        weight: int = 1,
        description: str = "",
    ) -> Self:
        return cls(
            id=uuid4(),
            goal_id=goal_id,
            title=title,
            description=description,
            key_result_type=key_result_type,
            initial_value=initial_value,
            current_value=initial_value,
            target_value=target_value,
            unit=unit,
            weight=weight,
        )

    def update_progress(self, value: Decimal) -> None:
        self.current_value = value
        self._record_event("key_result_updated", {"key_result_id": str(self.id), "value": str(value)})

    def calculate_progress(self) -> KeyResultProgress:
        return KeyResultProgress(
            initial_value=self.initial_value,
            current_value=self.current_value,
            target_value=self.target_value,
            key_result_type=self.key_result_type,
        )

    @property
    def is_achieved(self) -> bool:
        return self.calculate_progress().is_achieved


@dataclass
class Milestone(Entity):
    """Milestone entity."""

    goal_id: UUID
    title: str
    description: str = ""
    status: MilestoneStatus = MilestoneStatus.PENDING
    due_date: date | None = None
    completed_at: datetime | None = None
    task_ids: list[UUID] = field(default_factory=list)

    @classmethod
    def create(
        cls,
        goal_id: UUID,
        title: str,
        due_date: date | None = None,
        description: str = "",
    ) -> Self:
        return cls(
            id=uuid4(),
            goal_id=goal_id,
            title=title,
            description=description,
            status=MilestoneStatus.PENDING,
            due_date=due_date,
        )

    def complete(self) -> None:
        if self.status == MilestoneStatus.COMPLETED:
            return
        self.status = MilestoneStatus.COMPLETED
        self.completed_at = datetime.utcnow()
        self._record_event("milestone_completed", {"milestone_id": str(self.id)})

    def add_task(self, task_id: UUID) -> None:
        if task_id not in self.task_ids:
            self.task_ids.append(task_id)

    def remove_task(self, task_id: UUID) -> None:
        self.task_ids = [tid for tid in self.task_ids if tid != task_id]

    def calculate_progress(self) -> MilestoneProgress:
        # Task completion would be checked via Planner module
        # For now, return basic progress
        return MilestoneProgress(0, len(self.task_ids), Decimal("0"))

    @property
    def is_overdue(self) -> bool:
        if self.due_date and self.status != MilestoneStatus.COMPLETED:
            return date.today() > self.due_date
        return False

    def update_status(self) -> None:
        if self.is_overdue and self.status == MilestoneStatus.PENDING:
            self.status = MilestoneStatus.OVERDUE
        elif self.status == MilestoneStatus.OVERDUE and not self.is_overdue:
            self.status = MilestoneStatus.PENDING