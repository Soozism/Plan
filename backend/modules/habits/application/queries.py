"""Habits application queries."""
from __future__ import annotations
from dataclasses import dataclass
from datetime import date
from typing import Optional
import uuid
from shared.application.queries import Query


@dataclass
class GetHabitQuery(Query):
    habit_id: uuid.UUID
    owner_id: uuid.UUID


@dataclass
class ListHabitsQuery(Query):
    owner_id: uuid.UUID
    status: Optional[str] = None
    schedule_type: Optional[str] = None
    start_date: Optional[date] = None
    end_date: Optional[date] = None
    due_today: Optional[bool] = None


@dataclass
class GetHabitStatisticsQuery(Query):
    habit_id: uuid.UUID
    owner_id: uuid.UUID


@dataclass
class GetHabitCompletionsQuery(Query):
    habit_id: uuid.UUID
    owner_id: uuid.UUID
    start_date: Optional[date] = None
    end_date: Optional[date] = None


@dataclass
class GetDueHabitsQuery(Query):
    owner_id: uuid.UUID
    date: Optional[date] = None

    def __post_init__(self):
        if self.date is None:
            self.date = date.today()


@dataclass
class GetHabitStreaksQuery(Query):
    owner_id: uuid.UUID
    min_streak: Optional[int] = None


@dataclass
class GetHabitSummaryQuery(Query):
    habit_id: uuid.UUID
    owner_id: uuid.UUID
    date: Optional[date] = None

    def __post_init__(self):
        if self.date is None:
            self.date = date.today()