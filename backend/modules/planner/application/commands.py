"""
Planner application commands.
"""
from __future__ import annotations
from dataclasses import dataclass, field
from datetime import datetime, timedelta
from typing import Optional, List
import uuid
from shared.application.commands import Command
from shared.domain.value_objects import Timezone
from modules.planner.domain.enums import TaskStatus, TaskPriority, EventType, DependencyType


@dataclass
class CreateTaskCommand(Command):
    """Create a new task."""
    owner_id: uuid.UUID
    title: str
    description: str = ""
    status: TaskStatus = TaskStatus.INBOX
    priority: TaskPriority = TaskPriority.MEDIUM
    start_date: Optional[datetime] = None
    due_date: Optional[datetime] = None
    estimated_duration: Optional[timedelta] = None
    project_id: Optional[uuid.UUID] = None
    project_node_id: Optional[uuid.UUID] = None
    goal_id: Optional[uuid.UUID] = None
    parent_task_id: Optional[uuid.UUID] = None
    tag_ids: List[uuid.UUID] = field(default_factory=list)
    category_id: Optional[uuid.UUID] = None
    area_id: Optional[uuid.UUID] = None
    # Link-backed relations (feature 5): habit/contact/note via Link.
    habit_id: Optional[uuid.UUID] = None
    contact_ids: Optional[List[uuid.UUID]] = None
    note_ids: Optional[List[uuid.UUID]] = None
    horizon: Optional[str] = None
    milestone_id: Optional[uuid.UUID] = None
    board_order: Optional[int] = None


@dataclass
class UpdateTaskCommand(Command):
    """Update an existing task."""
    task_id: uuid.UUID
    owner_id: uuid.UUID
    title: Optional[str] = None
    description: Optional[str] = None
    status: Optional[TaskStatus] = None
    priority: Optional[TaskPriority] = None
    start_date: Optional[datetime] = None
    due_date: Optional[datetime] = None
    estimated_duration: Optional[timedelta] = None
    project_id: Optional[uuid.UUID] = None
    project_node_id: Optional[uuid.UUID] = None
    goal_id: Optional[uuid.UUID] = None
    parent_task_id: Optional[uuid.UUID] = None
    tag_ids: Optional[List[uuid.UUID]] = None
    category_id: Optional[uuid.UUID] = None
    area_id: Optional[uuid.UUID] = None
    habit_id: Optional[uuid.UUID] = None
    contact_ids: Optional[List[uuid.UUID]] = None
    note_ids: Optional[List[uuid.UUID]] = None
    horizon: Optional[str] = None
    milestone_id: Optional[uuid.UUID] = None
    board_order: Optional[int] = None
    # Keys the client actually sent; a sent null clears the field,
    # an absent key leaves it untouched.
    fields_set: set = field(default_factory=set)


@dataclass
class CompleteTaskCommand(Command):
    """Complete a task."""
    task_id: uuid.UUID
    owner_id: uuid.UUID


@dataclass
class CancelTaskCommand(Command):
    """Cancel a task."""
    task_id: uuid.UUID
    owner_id: uuid.UUID


@dataclass
class ArchiveTaskCommand(Command):
    """Archive a task."""
    task_id: uuid.UUID
    owner_id: uuid.UUID


@dataclass
class ReopenTaskCommand(Command):
    """Reopen a completed task."""
    task_id: uuid.UUID
    owner_id: uuid.UUID


@dataclass
class CreateTaskDependencyCommand(Command):
    """Create a task dependency."""
    owner_id: uuid.UUID
    predecessor_id: uuid.UUID
    successor_id: uuid.UUID
    dependency_type: DependencyType = DependencyType.FINISH_TO_START
    lag: timedelta = timedelta(0)


@dataclass
class DeleteTaskDependencyCommand(Command):
    """Delete a task dependency."""
    dependency_id: uuid.UUID
    owner_id: uuid.UUID


@dataclass
class CreateCalendarEventCommand(Command):
    """Create a calendar event."""
    owner_id: uuid.UUID
    title: str
    description: str = ""
    event_type: EventType = EventType.PERSONAL
    start: datetime = None
    end: datetime = None
    timezone: Timezone = field(default_factory=Timezone.UTC)
    all_day: bool = False
    location: str = ""
    contact_ids: List[uuid.UUID] = field(default_factory=list)
    status: str = "confirmed"
    recurrence_rule: Optional[str] = None
    recurrence_exceptions: List[datetime] = field(default_factory=list)
    reminder_minutes: List[int] = field(default_factory=list)
    task_id: Optional[uuid.UUID] = None
    habit_id: Optional[uuid.UUID] = None
    area_id: Optional[uuid.UUID] = None


@dataclass
class UpdateCalendarEventCommand(Command):
    """Update a calendar event."""
    event_id: uuid.UUID
    owner_id: uuid.UUID
    title: Optional[str] = None
    description: Optional[str] = None
    event_type: Optional[EventType] = None
    start: Optional[datetime] = None
    end: Optional[datetime] = None
    timezone: Optional[Timezone] = None
    all_day: Optional[bool] = None
    location: Optional[str] = None
    contact_ids: Optional[List[uuid.UUID]] = None
    status: Optional[str] = None
    recurrence_rule: Optional[str] = None
    recurrence_exceptions: Optional[List[datetime]] = None
    reminder_minutes: Optional[List[int]] = None
    task_id: Optional[uuid.UUID] = None
    habit_id: Optional[uuid.UUID] = None
    area_id: Optional[uuid.UUID] = None
    fields_set: set = field(default_factory=set)


@dataclass
class CreateTimeBlockCommand(Command):
    """Create a time block for a task."""
    owner_id: uuid.UUID
    task_id: uuid.UUID
    start: datetime
    end: datetime
    timezone: Timezone = field(default_factory=Timezone.UTC)


@dataclass
class UpdateTimeBlockCommand(Command):
    """Update a time block."""
    block_id: uuid.UUID
    owner_id: uuid.UUID
    start: Optional[datetime] = None
    end: Optional[datetime] = None
    task_id: Optional[uuid.UUID] = None
    is_completed: Optional[bool] = None
    is_cancelled: Optional[bool] = None


@dataclass
class CompleteTimeBlockCommand(Command):
    """Complete a time block."""
    block_id: uuid.UUID
    owner_id: uuid.UUID


@dataclass
class StartTimerCommand(Command):
    """Start a timer for a task."""
    owner_id: uuid.UUID
    task_id: Optional[uuid.UUID] = None
    description: str = ""


@dataclass
class StopTimerCommand(Command):
    """Stop the running timer."""
    owner_id: uuid.UUID


@dataclass
class CreateTimeEntryCommand(Command):
    """Create a manual time entry."""
    owner_id: uuid.UUID
    task_id: Optional[uuid.UUID] = None
    description: str = ""
    start_time: datetime = None
    end_time: datetime = None
    duration: Optional[timedelta] = None
