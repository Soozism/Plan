"""Habits application commands."""
from __future__ import annotations
from dataclasses import dataclass
from datetime import date, time
from decimal import Decimal
from typing import Optional
import uuid
from shared.application.commands import Command
from shared.domain.enums import HabitStatus
from modules.habits.domain.enums import (
    HabitFrequency,
    HabitScheduleType,
    HabitGoalType,
    CompletionStatus,
)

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
class CreateHabitCommand(Command):
    owner_id: uuid.UUID
    title: str
    description: str = ""
    schedule_type: HabitScheduleType = HabitScheduleType.DAILY
    frequency: HabitFrequency = HabitFrequency.DAILY
    interval: int = 1
    weekdays: list[int] = None
    month_days: list[int] = None
    rrule: str = ""
    reminder_time: Optional[time] = None
    goal_type: Optional[HabitGoalType] = None
    goal_target_value: Optional[int] = None
    goal_target_date: Optional[date] = None
    start_date: Optional[date] = None
    end_date: Optional[date] = None
    area_id: Optional[uuid.UUID] = None
    category_id: Optional[uuid.UUID] = None
    tag_ids: Optional[list] = None
    kind: str = "build"
    cue: str = ""
    routine_stack: str = ""
    routine_order: int = 0
    xp_per_completion: int = 10
    goal_id: Optional[uuid.UUID] = None
    rest_weekdays: Optional[list] = None
    waitlisted: bool = False


    def __post_init__(self):
        self.schedule_type = _coerce_enum(HabitScheduleType, self.schedule_type)
        self.frequency = _coerce_enum(HabitFrequency, self.frequency)
        self.goal_type = _coerce_enum(HabitGoalType, self.goal_type)
        if self.weekdays is None:
            self.weekdays = []
        if self.month_days is None:
            self.month_days = []


@dataclass
class UpdateHabitCommand(Command):
    habit_id: uuid.UUID
    owner_id: uuid.UUID
    title: Optional[str] = None
    description: Optional[str] = None
    status: Optional[HabitStatus] = None
    schedule_type: Optional[HabitScheduleType] = None
    frequency: Optional[HabitFrequency] = None
    interval: Optional[int] = None
    weekdays: Optional[list[int]] = None
    month_days: Optional[list[int]] = None
    rrule: Optional[str] = None
    reminder_time: Optional[time] = None
    goal_type: Optional[HabitGoalType] = None
    goal_target_value: Optional[int] = None
    goal_target_date: Optional[date] = None
    start_date: Optional[date] = None
    end_date: Optional[date] = None
    area_id: Optional[uuid.UUID] = None
    category_id: Optional[uuid.UUID] = None
    tag_ids: Optional[list] = None
    kind: Optional[str] = None
    cue: Optional[str] = None
    routine_stack: Optional[str] = None
    routine_order: Optional[int] = None
    xp_per_completion: Optional[int] = None
    goal_id: Optional[uuid.UUID] = None
    rest_weekdays: Optional[list] = None
    waitlisted: Optional[bool] = None
    fields_set: set = None

    def __post_init__(self):
        if self.fields_set is None:
            self.fields_set = set()
        self.status = _coerce_enum(HabitStatus, self.status)
        self.schedule_type = _coerce_enum(HabitScheduleType, self.schedule_type)
        self.frequency = _coerce_enum(HabitFrequency, self.frequency)
        self.goal_type = _coerce_enum(HabitGoalType, self.goal_type)


@dataclass
class CompleteHabitCommand(Command):
    habit_id: uuid.UUID
    owner_id: uuid.UUID
    completion_date: date = None
    notes: str = ""

    def __post_init__(self):
        if self.completion_date is None:
            self.completion_date = date.today()


@dataclass
class SkipHabitCommand(Command):
    habit_id: uuid.UUID
    owner_id: uuid.UUID
    completion_date: date = None
    notes: str = ""

    def __post_init__(self):
        if self.completion_date is None:
            self.completion_date = date.today()


@dataclass
class ActivateHabitCommand(Command):
    habit_id: uuid.UUID
    owner_id: uuid.UUID


@dataclass
class PauseHabitCommand(Command):
    habit_id: uuid.UUID
    owner_id: uuid.UUID


@dataclass
class ArchiveHabitCommand(Command):
    habit_id: uuid.UUID
    owner_id: uuid.UUID


@dataclass
class UnarchiveHabitCommand(Command):
    habit_id: uuid.UUID
    owner_id: uuid.UUID


@dataclass
class DeleteHabitCommand(Command):
    habit_id: uuid.UUID
    owner_id: uuid.UUID
    cascade: bool = False


@dataclass
class UpdateHabitStatisticsCommand(Command):
    habit_id: uuid.UUID
    owner_id: uuid.UUID