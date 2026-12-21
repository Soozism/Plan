"""Goals domain value objects."""
from __future__ import annotations
from dataclasses import dataclass
from datetime import date, datetime
from decimal import Decimal
from typing import Self
from shared.domain.entities import ValueObject
from shared.domain.value_objects import Currency, Money
from modules.goals.domain.enums import GoalType, KeyResultType, MilestoneStatus


@dataclass(frozen=True, slots=True)
class GoalProgress(ValueObject):
    """Goal progress value object."""

    completed_key_results: int
    total_key_results: int
    percentage: Decimal

    @classmethod
    def calculate(cls, completed: int, total: int) -> Self:
        if total == 0:
            return cls(completed_key_results=0, total_key_results=0, percentage=Decimal("0"))
        percentage = (Decimal(str(completed)) / Decimal(str(total)) * Decimal("100")).quantize(Decimal("0.01"))
        return cls(completed_key_results=completed, total_key_results=total, percentage=percentage)

    @property
    def is_complete(self) -> bool:
        return self.percentage >= Decimal("100")


@dataclass(frozen=True, slots=True)
class KeyResultProgress(ValueObject):
    """Key Result progress value object."""

    initial_value: Decimal
    current_value: Decimal
    target_value: Decimal
    key_result_type: KeyResultType

    @property
    def percentage(self) -> Decimal:
        if self.target_value == self.initial_value:
            return Decimal("100") if self.current_value >= self.target_value else Decimal("0")
        progress = (self.current_value - self.initial_value) / (self.target_value - self.initial_value) * Decimal("100")
        return progress.quantize(Decimal("0.01"))

    @property
    def is_achieved(self) -> bool:
        if self.key_result_type == KeyResultType.BOOLEAN:
            return self.current_value > 0
        return self.current_value >= self.target_value


@dataclass(frozen=True, slots=True)
class MilestoneProgress(ValueObject):
    """Milestone progress value object."""

    completed_tasks: int
    total_tasks: int
    percentage: Decimal

    @classmethod
    def calculate(cls, completed: int, total: int) -> Self:
        if total == 0:
            return cls(completed_tasks=0, total_tasks=0, percentage=Decimal("0"))
        percentage = (Decimal(str(completed)) / Decimal(str(total)) * Decimal("100")).quantize(Decimal("0.01"))
        return cls(completed_tasks=completed, total_tasks=total, percentage=percentage)

    @property
    def is_complete(self) -> bool:
        return self.completed_tasks >= self.total_tasks and self.total_tasks > 0