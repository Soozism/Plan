"""
Planner application DTOs.
"""
from __future__ import annotations
from dataclasses import dataclass, field
from datetime import datetime, timedelta, date
from typing import Optional, List
import uuid
from pydantic import BaseModel, ConfigDict
from shared.domain.value_objects import Money, Currency
from shared.application.dto import BaseDTO, PaginatedResponse
from modules.planner.domain.enums import TaskStatus, TaskPriority, EventType, DependencyType


class TaskDTO(BaseDTO):
    """Task DTO."""
    id: uuid.UUID
    owner_id: uuid.UUID
    title: str
    description: str
    status: TaskStatus
    priority: TaskPriority
    start_date: Optional[datetime] = None
    due_date: Optional[datetime] = None
    estimated_duration: Optional[timedelta] = None
    actual_duration: Optional[timedelta] = None
    project_id: Optional[uuid.UUID] = None
    project_node_id: Optional[uuid.UUID] = None
    goal_id: Optional[uuid.UUID] = None
    parent_task_id: Optional[uuid.UUID] = None
    tag_ids: List[uuid.UUID] = field(default_factory=list)
    category_id: Optional[uuid.UUID] = None
    area_id: Optional[uuid.UUID] = None
    area_name: Optional[str] = None
    area_color: Optional[str] = None
    project_name: Optional[str] = None
    goal_name: Optional[str] = None
    habit_id: Optional[uuid.UUID] = None
    contact_ids: List[uuid.UUID] = field(default_factory=list)
    note_ids: List[uuid.UUID] = field(default_factory=list)
    horizon: str = "inbox"
    rollover_count: int = 0
    milestone_id: Optional[uuid.UUID] = None
    board_order: int = 0
    is_blocked: bool = False
    blocked_by: List[dict] = field(default_factory=list)
    blocking: List[dict] = field(default_factory=list)
    is_next_action: bool = False
    category_name: Optional[str] = None
    parent_task_title: Optional[str] = None
    completed_at: Optional[datetime] = None
    cancelled_at: Optional[datetime] = None
    archived_at: Optional[datetime] = None
    created_at: datetime
    updated_at: datetime

    @property
    def is_overdue(self) -> bool:
        # status is stored as its value (use_enum_values=True) and
        # due_date is timezone-aware; compare like with like.
        if self.due_date and self.status not in (
            TaskStatus.DONE.value, TaskStatus.CANCELLED.value,
            TaskStatus.DONE, TaskStatus.CANCELLED,
        ):
            now = datetime.now(self.due_date.tzinfo)
            return now > self.due_date
        return False

    @property
    def can_start(self) -> bool:
        return self.status in (TaskStatus.TODO, TaskStatus.INBOX)


class TaskDependencyDTO(BaseDTO):
    """Task dependency DTO."""
    id: uuid.UUID
    predecessor_id: uuid.UUID
    successor_id: uuid.UUID
    dependency_type: DependencyType
    lag: timedelta
    created_at: datetime
    predecessor_title: Optional[str] = None
    successor_title: Optional[str] = None


class CalendarEventDTO(BaseDTO):
    """Calendar event DTO."""
    id: uuid.UUID
    owner_id: uuid.UUID
    title: str
    description: str
    event_type: EventType
    start: datetime
    end: datetime
    timezone: str
    all_day: bool
    location: str
    contact_ids: List[uuid.UUID] = field(default_factory=list)
    status: str
    recurrence_rule: Optional[str] = None
    recurrence_exceptions: List[datetime] = field(default_factory=list)
    reminder_minutes: List[int] = field(default_factory=list)
    task_id: Optional[uuid.UUID] = None
    habit_id: Optional[uuid.UUID] = None
    area_id: Optional[uuid.UUID] = None
    area_name: Optional[str] = None
    area_color: Optional[str] = None
    created_at: datetime
    updated_at: datetime
    task_title: Optional[str] = None
    habit_title: Optional[str] = None

    @property
    def duration(self) -> timedelta:
        return self.end - self.start


class TimeEntryDTO(BaseDTO):
    """Time entry DTO."""
    id: uuid.UUID
    owner_id: uuid.UUID
    task_id: Optional[uuid.UUID] = None
    description: str
    start_time: datetime
    end_time: Optional[datetime] = None
    duration: Optional[timedelta] = None
    is_running: bool
    created_at: datetime
    updated_at: datetime
    task_title: Optional[str] = None


class TimeBlockDTO(BaseDTO):
    """Time block DTO."""
    id: uuid.UUID
    owner_id: uuid.UUID
    task_id: uuid.UUID
    start: datetime
    end: datetime
    timezone: str
    is_completed: bool
    is_cancelled: bool
    created_at: datetime
    updated_at: datetime
    task_title: Optional[str] = None

    @property
    def duration(self) -> timedelta:
        return self.end - self.start


class ScheduleSlotDTO(BaseDTO):
    """Schedule slot DTO (combined view of tasks and events)."""
    id: uuid.UUID
    type: str  # "task", "event", "time_block", "habit"
    title: str
    start: datetime
    end: datetime
    timezone: str
    task_id: Optional[uuid.UUID] = None
    event_id: Optional[uuid.UUID] = None
    is_completed: bool = False
    is_overdue: bool = False


class AvailableTimeDTO(BaseDTO):
    """Available time slot DTO."""
    start: datetime
    end: datetime
    duration_minutes: int


class TaskListResponse(PaginatedResponse[TaskDTO]):
    """Paginated task list response."""
    pass


class CalendarEventListResponse(PaginatedResponse[CalendarEventDTO]):
    """Paginated calendar event list response."""
    pass


class TimeEntryListResponse(PaginatedResponse[TimeEntryDTO]):
    """Paginated time entry list response."""
    pass


class TodayScheduleDTO(BaseDTO):
    """Today's schedule DTO."""
    date: date
    tasks: List[TaskDTO] = field(default_factory=list)
    events: List[CalendarEventDTO] = field(default_factory=list)
    time_blocks: List[TimeBlockDTO] = field(default_factory=list)
    habits: List[dict] = field(default_factory=list)  # Simplified for now


class WeeklyScheduleDTO(BaseDTO):
    """Weekly schedule DTO."""
    week_start: date
    days: List[TodayScheduleDTO] = field(default_factory=list)


class TimeStatsDTO(BaseDTO):
    """Time tracking statistics."""
    total_tracked: timedelta
    by_task: dict = field(default_factory=dict)  # task_id -> duration
    by_project: dict = field(default_factory=dict)  # project_id -> duration
    by_day: dict = field(default_factory=dict)  # date -> duration
