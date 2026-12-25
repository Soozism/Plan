"""
Planner infrastructure repositories.
"""
from __future__ import annotations
from datetime import datetime, date, timedelta
from typing import Optional, List
import uuid
from django.db import models
from django.db.models import Q
from django.utils import timezone
from shared.database.repositories import BaseRepository
from shared.domain.value_objects import Timezone
from shared.pagination import PaginationParams, paginate_queryset, build_paginated_response
from modules.planner.infrastructure.models import Task, TaskDependency, CalendarEvent, TimeEntry, TimeBlock


class TaskRepository(BaseRepository):
    """Task repository."""

    model = Task

    def for_owner(self, owner, include_deleted: bool = False):
        qs = super().for_owner(owner, include_deleted)
        return qs.select_related("project", "project_node", "goal", "parent_task", "category", "area").prefetch_related("tags")

    def get_for_date(self, owner, start: datetime, end: datetime) -> List[Task]:
        """Get tasks due or starting in date range."""
        return list(self.for_owner(owner).filter(
            Q(due_date__gte=start, due_date__lte=end) |
            Q(start_date__gte=start, start_date__lte=end)
        ).exclude(status__in=["done", "cancelled"]))

    def get_overdue(self, owner, params: PaginationParams) -> dict:
        """Get overdue tasks."""
        qs = self.for_owner(owner).filter(
            due_date__lt=timezone.now()
        ).exclude(status__in=["done", "cancelled"]).order_by("due_date")
        items, total = paginate_queryset(qs, params)
        return build_paginated_response(items, total, params)


class TaskDependencyRepository:
    """Task dependency repository."""

    def get_by_id(self, dep_id: uuid.UUID) -> Optional[TaskDependency]:
        try:
            return TaskDependency.objects.get(id=dep_id)
        except TaskDependency.DoesNotExist:
            return None

    def create(self, dep: TaskDependency) -> TaskDependency:
        return TaskDependency.objects.create(
            owner_id=dep.owner_id,
            predecessor_id=dep.predecessor_id,
            successor_id=dep.successor_id,
            dependency_type=dep.dependency_type,
            lag=dep.lag,
        )

    def update(self, dep: TaskDependency) -> TaskDependency:
        dep.save()
        return dep

    def delete(self, dep: TaskDependency) -> None:
        dep.delete()

    def get_for_task(self, owner_id: uuid.UUID, task_id: uuid.UUID = None,
                     direction: str = "both") -> List[TaskDependency]:
        """Get dependencies for a task or all for owner."""
        if task_id:
            if direction == "predecessors":
                return list(TaskDependency.objects.filter(
                    owner_id=owner_id, successor_id=task_id
                ).select_related("predecessor", "successor"))
            elif direction == "successors":
                return list(TaskDependency.objects.filter(
                    owner_id=owner_id, predecessor_id=task_id
                ).select_related("predecessor", "successor"))
            else:
                preds = TaskDependency.objects.filter(owner_id=owner_id, successor_id=task_id)
                succs = TaskDependency.objects.filter(owner_id=owner_id, predecessor_id=task_id)
                return list(preds.select_related("predecessor", "successor")) + \
                       list(succs.select_related("predecessor", "successor"))
        else:
            return list(TaskDependency.objects.filter(owner_id=owner_id)
                        .select_related("predecessor", "successor"))


class CalendarEventRepository(BaseRepository):
    """Calendar event repository."""

    model = CalendarEvent

    def for_owner(self, owner, include_deleted: bool = False):
        qs = super().for_owner(owner, include_deleted)
        return qs.select_related("task", "habit", "area").prefetch_related("contacts")

    def get_events_in_range(self, owner_id: uuid.UUID, start: datetime, end: datetime) -> List[CalendarEvent]:
        """Get all events in range including recurring expansions."""
        # Non-recurring events overlapping the range (an event that
        # starts before the range but ends inside it still belongs).
        events = list(self.for_owner(owner_id).filter(
            start__lt=end, end__gt=start,
            recurrence_rule__exact=""
        ))

        # Recurring events that started before the range end; expansion
        # decides which occurrences fall inside.
        recurring = self.for_owner(owner_id).filter(
            recurrence_rule__gt="",
            start__lte=end,
        )

        for event in recurring:
            # Expand recurring event
            occurrences = self._expand_recurring(event, start, end)
            events.extend(occurrences)

        events.sort(key=lambda e: e.start)
        return events

    def _expand_recurring(self, event: CalendarEvent, start: datetime, end: datetime) -> List[CalendarEvent]:
        """Expand a recurring event into occurrences."""
        from shared.utilities.recurrence import get_occurrences_in_range
        if not event.recurrence_rule:
            return [event]

        try:
            tz = Timezone(name=event.timezone)
        except ValueError:
            tz = Timezone.UTC()
        try:
            occurrences = get_occurrences_in_range(
                event.recurrence_rule,
                event.start,
                start,
                end,
                tz,
            )
        except Exception:
            # A malformed stored RRULE must not 500 the whole calendar;
            # new rules are validated on write.
            return []

        # Exceptions are stored as ISO strings; compare in that form.
        exceptions = {
            str(exc) for exc in (event.recurrence_exceptions or [])
        }
        expanded = []
        for occ_start in occurrences:
            if occ_start.isoformat() in exceptions or str(occ_start) in exceptions:
                continue

            # Create virtual event for this occurrence. Copy timestamps
            # too: the DTO requires created_at/updated_at, and a virtual
            # instance otherwise has None there (pydantic 500).
            duration = event.end - event.start
            virtual_event = CalendarEvent(
                id=event.id,
                owner_id=event.owner_id,
                title=event.title,
                description=event.description,
                event_type=event.event_type,
                start=occ_start,
                end=occ_start + duration,
                timezone=event.timezone,
                all_day=event.all_day,
                location=event.location,
                status=event.status,
                recurrence_rule=event.recurrence_rule,
                recurrence_exceptions=event.recurrence_exceptions,
                reminder_minutes=event.reminder_minutes,
                task_id=event.task_id,
                habit_id=event.habit_id,
                area_id=event.area_id,
                created_at=event.created_at,
                updated_at=event.updated_at,
            )
            expanded.append(virtual_event)

        return expanded

    def get_overlapping(self, owner_id: uuid.UUID, start: datetime, end: datetime,
                        exclude_id: Optional[uuid.UUID] = None) -> List[CalendarEvent]:
        """Get events overlapping with time range."""
        qs = self.for_owner(owner_id).filter(
            start__lt=end, end__gt=start
        )
        if exclude_id:
            qs = qs.exclude(id=exclude_id)
        return list(qs)


class TimeEntryRepository(BaseRepository):
    """Time entry repository."""

    model = TimeEntry

    def for_owner(self, owner, include_deleted: bool = False):
        qs = super().for_owner(owner, include_deleted)
        return qs.select_related("task")

    def get_running_timer(self, owner_id: uuid.UUID) -> Optional[TimeEntry]:
        """Get currently running timer for owner."""
        return self.model.objects.filter(
            owner_id=owner_id, is_running=True, is_deleted=False
        ).first()

    def get_total_time(self, owner_id: uuid.UUID, task_id: uuid.UUID = None,
                       start_date: date = None, end_date: date = None) -> timedelta:
        """Get total tracked time."""
        qs = self.for_owner(owner_id)
        if task_id:
            qs = qs.filter(task_id=task_id)
        if start_date:
            qs = qs.filter(start_time__date__gte=start_date)
        if end_date:
            qs = qs.filter(start_time__date__lte=end_date)

        total = qs.aggregate(total=models.Sum("duration"))["total"]
        return total or timedelta(0)


class TimeBlockRepository(BaseRepository):
    """Time block repository."""

    model = TimeBlock

    def for_owner(self, owner, include_deleted: bool = False):
        qs = super().for_owner(owner, include_deleted)
        return qs.select_related("task")

    def get_for_date(self, owner_id: uuid.UUID, start: datetime, end: datetime) -> List[TimeBlock]:
        """Get time blocks for a date."""
        return list(self.for_owner(owner_id).filter(
            start__gte=start, end__lte=end
        ).exclude(is_cancelled=True))

    def get_for_date_range(self, owner_id: uuid.UUID, start: datetime, end: datetime) -> List[TimeBlock]:
        """Get time blocks for a date range."""
        return list(self.for_owner(owner_id).filter(
            start__gte=start, end__lte=end
        ).exclude(is_cancelled=True))

    def get_overlapping(self, owner_id: uuid.UUID, start: datetime, end: datetime,
                        exclude_id: Optional[uuid.UUID] = None) -> List[TimeBlock]:
        """Get time blocks overlapping with time range."""
        qs = self.for_owner(owner_id).filter(
            start__lt=end, end__gt=start, is_cancelled=False
        )
        if exclude_id:
            qs = qs.exclude(id=exclude_id)
        return list(qs)
