"""
Planner application queries.
"""
from __future__ import annotations
from dataclasses import dataclass, field
from datetime import datetime, date
from typing import Optional, List
import uuid
from shared.application.queries import Query
from shared.pagination import PaginationParams
from modules.planner.domain.enums import TaskStatus, EventType


@dataclass
class GetTaskQuery(Query):
    """Get a single task by ID."""
    task_id: uuid.UUID
    owner_id: uuid.UUID
    include_deleted: bool = False


@dataclass
class ListTasksQuery(Query):
    """List tasks with filters."""
    owner_id: uuid.UUID
    params: PaginationParams = field(default_factory=PaginationParams)
    status: Optional[List[TaskStatus]] = None
    priority: Optional[List[str]] = None
    project_id: Optional[uuid.UUID] = None
    project_node_id: Optional[uuid.UUID] = None
    goal_id: Optional[uuid.UUID] = None
    tag_ids: Optional[List[uuid.UUID]] = None
    category_id: Optional[uuid.UUID] = None
    area_id: Optional[uuid.UUID] = None
    overdue_only: bool = False
    due_before: Optional[datetime] = None
    due_after: Optional[datetime] = None
    search: Optional[str] = None
    horizon: Optional[List[str]] = None
    milestone_id: Optional[uuid.UUID] = None
    blocked: Optional[bool] = None
    next_action_only: bool = False
    ordering: List[str] = field(default_factory=lambda: ["-priority", "due_date", "-created_at"])


@dataclass
class GetTaskDependenciesQuery(Query):
    """Get task dependencies."""
    task_id: uuid.UUID
    owner_id: uuid.UUID
    direction: str = "both"  # "predecessors", "successors", "both"


@dataclass
class GetCalendarEventsQuery(Query):
    """Get calendar events in a date range."""
    owner_id: uuid.UUID
    start_date: datetime
    end_date: datetime
    event_types: Optional[List[EventType]] = None
    include_recurring: bool = True
    area_id: Optional[uuid.UUID] = None


@dataclass
class GetTimeEntriesQuery(Query):
    """Get time entries."""
    owner_id: uuid.UUID
    params: PaginationParams = field(default_factory=PaginationParams)
    task_id: Optional[uuid.UUID] = None
    start_date: Optional[date] = None
    end_date: Optional[date] = None


@dataclass
class GetTodayScheduleQuery(Query):
    """Get today's schedule (tasks + events)."""
    owner_id: uuid.UUID
    date: date = None
    timezone: str = "UTC"


@dataclass
class GetWeeklyScheduleQuery(Query):
    """Get weekly schedule."""
    owner_id: uuid.UUID
    week_start: date = None
    timezone: str = "UTC"


@dataclass
class FindAvailableTimeQuery(Query):
    """Find available time slots."""
    owner_id: uuid.UUID
    duration: int  # minutes
    start_date: datetime
    end_date: datetime
    timezone: str = "UTC"
    exclude_task_id: Optional[uuid.UUID] = None


@dataclass
class GetOverdueTasksQuery(Query):
    """Get overdue tasks."""
    owner_id: uuid.UUID
    params: PaginationParams = field(default_factory=PaginationParams)
