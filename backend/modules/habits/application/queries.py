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
    area_id: Optional[uuid.UUID] = None

    def __post_init__(self):
        if isinstance(self.start_date, str):
            self.start_date = date.fromisoformat(self.start_date)
        if isinstance(self.end_date, str):
            self.end_date = date.fromisoformat(self.end_date)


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

    def __post_init__(self):
        # Query params arrive as ISO strings.
        if isinstance(self.start_date, str):
            self.start_date = date.fromisoformat(self.start_date)
        if isinstance(self.end_date, str):
            self.end_date = date.fromisoformat(self.end_date)


def _coerce_date(value: Optional[date | str]) -> date:
    """Accept a date or an ISO ``YYYY-MM-DD`` string (query param).

    Raises ValueError for anything else so the API layer can return 400
    instead of crashing on a date/str comparison downstream.
    """
    if value is None:
        return date.today()
    if isinstance(value, str):
        return date.fromisoformat(value)
    return value


@dataclass
class GetDueHabitsQuery(Query):
    owner_id: uuid.UUID
    date: Optional[date] = None

    def __post_init__(self):
        self.date = _coerce_date(self.date)


@dataclass
class GetHabitStreaksQuery(Query):
    owner_id: uuid.UUID
    min_streak: Optional[int] = None


@dataclass
class GetHabitsSummaryQuery(Query):
    """Aggregate summary across all of the owner's habits.

    Per sooz's decision (2026-12-22) ``GET /habits/habits/summary/`` is
    not per-habit: there is no habit_id. ``date`` selects the day the
    due/completed counts refer to (defaults to today).
    """

    owner_id: uuid.UUID
    date: Optional[date] = None

    def __post_init__(self):
        self.date = _coerce_date(self.date)