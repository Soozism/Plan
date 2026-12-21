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

    def __post_init__(self):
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