"""
Planner domain entities.
"""
from __future__ import annotations
from dataclasses import dataclass, field
from datetime import datetime, timedelta
from typing import Optional
import uuid
from shared.domain.entities import AggregateRoot, Entity, ValueObject, DomainEvent
from shared.domain.value_objects import Timezone
from modules.planner.domain.enums import TaskStatus, TaskPriority, EventType, DependencyType


@dataclass
class TaskCreated(DomainEvent):
    task_id: uuid.UUID
    title: str
    project_id: uuid.UUID | None = None


@dataclass
class TaskUpdated(DomainEvent):
    task_id: uuid.UUID
    changes: dict


@dataclass
class TaskCompleted(DomainEvent):
    task_id: uuid.UUID
    completed_at: datetime


@dataclass
class TaskCancelled(DomainEvent):
    task_id: uuid.UUID
    cancelled_at: datetime


@dataclass
class TaskRescheduled(DomainEvent):
    task_id: uuid.UUID
    old_start: datetime | None = None
    new_start: datetime | None = None
    old_due: datetime | None = None
    new_due: datetime | None = None


class Task(AggregateRoot):
    """Task aggregate root."""

    def __init__(
        self,
        id: uuid.UUID | None = None,
        owner_id: uuid.UUID | None = None,
        title: str = "",
        description: str = "",
        status: TaskStatus = TaskStatus.INBOX,
        priority: TaskPriority = TaskPriority.MEDIUM,
        start_date: Optional[datetime] = None,
        due_date: Optional[datetime] = None,
        estimated_duration: Optional[timedelta] = None,
        project_id: Optional[uuid.UUID] = None,
        project_node_id: Optional[uuid.UUID] = None,
        goal_id: Optional[uuid.UUID] = None,
        parent_task_id: Optional[uuid.UUID] = None,
        tags: list[uuid.UUID] = None,
        category_id: Optional[uuid.UUID] = None,
        area_id: Optional[uuid.UUID] = None,
        horizon: str = "inbox",
        milestone_id: Optional[uuid.UUID] = None,
        board_order: int = 0,
    ):
        super().__init__(id)
        self.owner_id = owner_id
        self.title = title
        self.description = description
        self.status = status
        self.priority = priority
        self.start_date = start_date
        self.due_date = due_date
        self.estimated_duration = estimated_duration
        self.project_id = project_id
        self.project_node_id = project_node_id
        self.goal_id = goal_id
        self.parent_task_id = parent_task_id
        self.tags = tags or []
        self.category_id = category_id
        self.area_id = area_id
        self.horizon = horizon or "inbox"
        self.milestone_id = milestone_id
        self.board_order = board_order or 0
        self.rollover_count = 0
        self.completed_at: Optional[datetime] = None
        self.cancelled_at: Optional[datetime] = None
        self.archived_at: Optional[datetime] = None
        self.actual_duration: Optional[timedelta] = None

    def complete(self) -> None:
        """Mark task as completed."""
        if self.status == TaskStatus.DONE:
            raise InvalidTransitionError("Task is already completed")
        if self.status == TaskStatus.CANCELLED:
            raise InvalidTransitionError("Cannot complete a cancelled task")

        self.status = TaskStatus.DONE
        self.completed_at = datetime.now()
        self.increment_version()
        self.add_domain_event(TaskCompleted(
            task_id=self.id,
            completed_at=self.completed_at,
        ))

    def reopen(self) -> None:
        """Reopen a completed task."""
        if self.status != TaskStatus.DONE:
            raise InvalidTransitionError("Only completed tasks can be reopened")

        self.status = TaskStatus.TODO
        self.completed_at = None
        self.increment_version()
        self.add_domain_event(TaskUpdated(
            task_id=self.id,
            changes={"status": TaskStatus.TODO.value},
        ))

    def cancel(self) -> None:
        """Cancel the task."""
        if self.status == TaskStatus.DONE:
            raise InvalidTransitionError("Cannot cancel a completed task")
        if self.status == TaskStatus.CANCELLED:
            raise InvalidTransitionError("Task is already cancelled")

        self.status = TaskStatus.CANCELLED
        self.cancelled_at = datetime.now()
        self.increment_version()
        self.add_domain_event(TaskCancelled(
            task_id=self.id,
            cancelled_at=self.cancelled_at,
        ))

    def archive(self) -> None:
        """Archive the task."""
        if self.archived_at:
            return
        self.archived_at = datetime.now()
        self.increment_version()

    def update(self, **kwargs) -> None:
        """Update task fields."""
        allowed_fields = {
            "title", "description", "status", "priority", "start_date", "due_date",
            "estimated_duration", "project_id", "project_node_id", "goal_id",
            "parent_task_id", "tags", "category_id", "area_id",
        }
        changes = {}
        for key, value in kwargs.items():
            if key in allowed_fields and getattr(self, key) != value:
                changes[key] = {"old": getattr(self, key), "new": value}
                setattr(self, key, value)

        if changes:
            self.increment_version()
            self.add_domain_event(TaskUpdated(
                task_id=self.id,
                changes=changes,
            ))

    def reschedule(self, start_date: Optional[datetime], due_date: Optional[datetime]) -> None:
        """Reschedule task with new dates."""
        old_start = self.start_date
        old_due = self.due_date
        self.start_date = start_date
        self.due_date = due_date
        self.increment_version()
        self.add_domain_event(TaskRescheduled(
            task_id=self.id,
            old_start=old_start,
            new_start=start_date,
            old_due=old_due,
            new_due=due_date,
        ))

    def set_parent(self, parent_id: Optional[uuid.UUID]) -> None:
        """Set parent task with cycle detection."""
        if parent_id == self.id:
            raise CircularDependencyError("Task cannot be its own parent")
        # Additional cycle detection would be done in application service
        self.parent_task_id = parent_id
        self.increment_version()

    def add_tag(self, tag_id: uuid.UUID) -> None:
        if tag_id not in self.tags:
            self.tags.append(tag_id)
            self.increment_version()

    def remove_tag(self, tag_id: uuid.UUID) -> None:
        if tag_id in self.tags:
            self.tags.remove(tag_id)
            self.increment_version()

    def is_overdue(self) -> bool:
        if self.due_date and self.status not in (TaskStatus.DONE, TaskStatus.CANCELLED):
            return datetime.now(self.due_date.tzinfo) > self.due_date
        return False

    def can_start(self) -> bool:
        return self.status in (TaskStatus.TODO, TaskStatus.INBOX)


class TaskDependency(Entity):
    """Task dependency entity."""

    def __init__(
        self,
        id: uuid.UUID | None = None,
        owner_id: uuid.UUID | None = None,
        predecessor_id: uuid.UUID | None = None,
        successor_id: uuid.UUID | None = None,
        dependency_type: DependencyType = DependencyType.FINISH_TO_START,
        lag: timedelta = timedelta(0),
    ):
        super().__init__(id)
        self.owner_id = owner_id
        self.predecessor_id = predecessor_id
        self.successor_id = successor_id
        self.dependency_type = dependency_type
        self.lag = lag

    def validate_no_cycle(self, all_dependencies: list["TaskDependency"]) -> bool:
        """Check if adding this dependency would create a cycle."""
        # Build adjacency list
        graph = {}
        for dep in all_dependencies:
            if dep.predecessor_id not in graph:
                graph[dep.predecessor_id] = []
            graph[dep.predecessor_id].append(dep.successor_id)

        # Add this dependency temporarily
        if self.predecessor_id not in graph:
            graph[self.predecessor_id] = []
        graph[self.predecessor_id].append(self.successor_id)

        # DFS cycle detection
        visited = set()
        rec_stack = set()

        def dfs(node):
            visited.add(node)
            rec_stack.add(node)
            for neighbor in graph.get(node, []):
                if neighbor not in visited:
                    if dfs(neighbor):
                        return True
                elif neighbor in rec_stack:
                    return True
            rec_stack.remove(node)
            return False

        for node in graph:
            if node not in visited:
                if dfs(node):
                    return False
        return True


class CalendarEvent(AggregateRoot):
    """Calendar event aggregate root."""

    def __init__(
        self,
        id: uuid.UUID | None = None,
        owner_id: uuid.UUID | None = None,
        title: str = "",
        description: str = "",
        event_type: EventType = EventType.PERSONAL,
        start: datetime = None,
        end: datetime = None,
        timezone: Timezone = None,
        all_day: bool = False,
        location: str = "",
        contact_ids: list[uuid.UUID] = None,
        status: str = "confirmed",
        recurrence_rule: Optional[str] = None,
        recurrence_exceptions: list[datetime] = None,
        reminder_minutes: list[int] = None,
        task_id: Optional[uuid.UUID] = None,
        habit_id: Optional[uuid.UUID] = None,
        area_id: Optional[uuid.UUID] = None,
    ):
        super().__init__(id)
        self.owner_id = owner_id
        self.title = title
        self.description = description
        self.event_type = event_type
        self.start = start or datetime.now()
        self.end = end or (self.start + timedelta(hours=1))
        self.timezone = timezone or Timezone.UTC()
        self.all_day = all_day
        self.location = location
        self.contact_ids = contact_ids or []
        self.status = status
        self.recurrence_rule = recurrence_rule
        self.recurrence_exceptions = recurrence_exceptions or []
        self.reminder_minutes = reminder_minutes or []
        self.task_id = task_id
        self.habit_id = habit_id
        self.area_id = area_id

    def update(self, **kwargs) -> None:
        changes = {}
        for key, value in kwargs.items():
            if hasattr(self, key) and getattr(self, key) != value:
                changes[key] = {"old": getattr(self, key), "new": value}
                setattr(self, key, value)
        if changes:
            self.increment_version()

    def add_contact(self, contact_id: uuid.UUID) -> None:
        if contact_id not in self.contact_ids:
            self.contact_ids.append(contact_id)
            self.increment_version()

    def remove_contact(self, contact_id: uuid.UUID) -> None:
        if contact_id in self.contact_ids:
            self.contact_ids.remove(contact_id)
            self.increment_version()

    def add_exception(self, date: datetime) -> None:
        if date not in self.recurrence_exceptions:
            self.recurrence_exceptions.append(date)
            self.increment_version()

    def occurs_on(self, date: datetime) -> bool:
        """Check if event occurs on a given date (considering recurrence)."""
        if self.recurrence_rule:
            # Would use recurrence engine to check
            pass
        return self.start.date() <= date.date() <= self.end.date()


class TimeEntry(Entity):
    """Time entry entity for time tracking."""

    def __init__(
        self,
        id: uuid.UUID | None = None,
        owner_id: uuid.UUID | None = None,
        task_id: Optional[uuid.UUID] = None,
        description: str = "",
        start_time: datetime = None,
        end_time: Optional[datetime] = None,
        duration: Optional[timedelta] = None,
        is_running: bool = False,
    ):
        super().__init__(id)
        self.owner_id = owner_id
        self.task_id = task_id
        self.description = description
        self.start_time = start_time or datetime.now()
        self.end_time = end_time
        self.duration = duration
        self.is_running = is_running

    def stop(self) -> None:
        if not self.is_running:
            return
        self.end_time = datetime.now()
        self.duration = self.end_time - self.start_time
        self.is_running = False

    def set_duration(self, duration: timedelta) -> None:
        self.duration = duration
        if self.start_time and not self.end_time:
            self.end_time = self.start_time + duration


class TimeBlock(Entity):
    """Time block for time blocking / scheduling."""

    def __init__(
        self,
        id: uuid.UUID | None = None,
        owner_id: uuid.UUID | None = None,
        task_id: uuid.UUID | None = None,
        start: datetime | None = None,
        end: datetime | None = None,
        timezone: Timezone | None = None,
        is_completed: bool = False,
        is_cancelled: bool = False,
    ):
        super().__init__(id)
        self.owner_id = owner_id
        self.task_id = task_id
        self.start = start or datetime.now()
        self.end = end or (self.start + timedelta(hours=1))
        self.timezone = timezone or Timezone.UTC()
        self.is_completed = is_completed
        self.is_cancelled = is_cancelled

    def complete(self) -> None:
        self.is_completed = True

    def cancel(self) -> None:
        self.is_cancelled = True

    def reschedule(self, start: datetime, end: datetime) -> None:
        self.start = start
        self.end = end

    @property
    def duration(self) -> timedelta:
        return self.end - self.start
