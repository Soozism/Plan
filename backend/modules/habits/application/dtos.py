"""Habits application DTOs."""
from __future__ import annotations
from datetime import date, datetime, time
from decimal import Decimal
from typing import Optional, List
import uuid
from pydantic import Field
from shared.application.dto import BaseDTO, PaginatedResponse
from shared.domain.enums import HabitStatus
from modules.habits.domain.enums import (
    HabitFrequency,
    HabitScheduleType,
    HabitGoalType,
    CompletionStatus,
)


class HabitScheduleDTO(BaseDTO):
    schedule_type: HabitScheduleType
    frequency: HabitFrequency = HabitFrequency.DAILY
    interval: int = 1
    weekdays: List[int] = Field(default_factory=list)
    month_days: List[int] = Field(default_factory=list)
    rrule: str = ""
    reminder_time: Optional[time] = None


class HabitGoalDTO(BaseDTO):
    goal_type: HabitGoalType
    target_value: int
    target_date: Optional[date] = None
    current_streak: int = 0
    longest_streak: int = 0
    total_completions: int = 0

    @property
    def is_achieved(self) -> bool:
        if self.goal_type == "streak":
            return self.current_streak >= self.target_value
        elif self.goal_type == "target_count":
            return self.total_completions >= self.target_value
        return False


class HabitStatisticsDTO(BaseDTO):
    total_completions: int = 0
    total_scheduled: int = 0
    current_streak: int = 0
    longest_streak: int = 0
    completion_rate: Decimal = Decimal("0")
    last_completed: Optional[date] = None
    first_completed: Optional[date] = None

    @property
    def consistency_percentage(self) -> Decimal:
        if self.total_scheduled == 0:
            return Decimal("0")
        return (Decimal(str(self.total_completions)) / Decimal(str(self.total_scheduled)) * Decimal("100")).quantize(Decimal("0.01"))


class HabitCompletionDTO(BaseDTO):
    id: uuid.UUID
    habit_id: uuid.UUID
    completion_date: date
    status: CompletionStatus
    completed_at: Optional[datetime]
    notes: str
    is_freeze: bool = False
    is_rest: bool = False
    created_at: datetime
    updated_at: datetime


class HabitCompletionListResponse(PaginatedResponse[HabitCompletionDTO]):
    pass


class HabitDTO(BaseDTO):
    id: uuid.UUID
    owner_id: uuid.UUID
    title: str
    description: str
    status: HabitStatus
    schedule: HabitScheduleDTO
    goal: Optional[HabitGoalDTO] = None
    statistics: HabitStatisticsDTO
    start_date: date
    end_date: Optional[date] = None
    area_id: Optional[uuid.UUID] = None
    area_name: Optional[str] = None
    area_color: Optional[str] = None
    category_id: Optional[uuid.UUID] = None
    tag_ids: List[uuid.UUID] = Field(default_factory=list)
    rollup: dict = Field(default_factory=dict)
    kind: str = "build"
    cue: str = ""
    routine_stack: str = ""
    routine_order: int = 0
    waitlisted: bool = False
    rest_weekdays: list = Field(default_factory=list)
    strength: float = 0.0
    strength_score: float = 0.0
    xp: int = 0
    xp_per_completion: int = 10
    goal_id: Optional[uuid.UUID] = None
    archived_at: Optional[datetime] = None
    created_at: datetime
    updated_at: datetime


class HabitListResponse(PaginatedResponse[HabitDTO]):
    pass


class HabitSummaryDTO(BaseDTO):
    habit: HabitDTO
    is_due_today: bool
    today_completion: Optional[HabitCompletionDTO] = None
    streak_info: dict = Field(default_factory=dict)


class HabitSummaryListResponse(BaseDTO):
    owner_id: uuid.UUID
    date: date
    due_habits: List[HabitSummaryDTO] = Field(default_factory=list)
    completed_today: int = 0
    total_due: int = 0
    completion_rate: Decimal = Decimal("0")

    @property
    def is_complete(self) -> bool:
        return self.completed_today >= self.total_due and self.total_due > 0


class HabitStreakDTO(BaseDTO):
    habit_id: uuid.UUID
    habit_title: str
    current_streak: int
    longest_streak: int
    last_completed: Optional[date]


class HabitsSummaryDTO(BaseDTO):
    """Aggregate summary across all of one owner's habits.

    ``due_today``/``completed_today``/``skipped_today`` and
    ``today_completion_rate`` refer to ``date`` (completed/skipped count
    only habits due that day, mirroring the due_today endpoint);
    ``total_completions``/``total_scheduled``/``completion_rate`` are
    all-time totals in the same sense as HabitStatisticsDTO.
    ``max_current_streak``/``longest_streak`` are the best values across
    the owner's habits. All counts are zero for an owner with no habits.
    """

    owner_id: uuid.UUID
    date: date
    total_habits: int = 0
    active_habits: int = 0
    paused_habits: int = 0
    completed_habits: int = 0
    archived_habits: int = 0
    due_today: int = 0
    completed_today: int = 0
    skipped_today: int = 0
    today_completion_rate: Decimal = Decimal("0")
    total_completions: int = 0
    total_scheduled: int = 0
    completion_rate: Decimal = Decimal("0")
    max_current_streak: int = 0
    longest_streak: int = 0