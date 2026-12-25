"""
Planner application services.
"""
from __future__ import annotations
from datetime import datetime, timedelta, date
from typing import Optional, List
import uuid
from django.core.exceptions import ObjectDoesNotExist
from django.db import IntegrityError, transaction, models
from django.utils import timezone
from shared.application.services import ApplicationService
from shared.domain.exceptions import (
    NotFoundError, ValidationError, ConflictError, CircularDependencyError,
    InvalidTransitionError
)
from modules.planner.domain.exceptions import TimerAlreadyRunningError
from shared.pagination import PaginationParams, paginate_queryset, build_paginated_response
from shared.domain.value_objects import Timezone
from shared.utilities.timezone import get_user_timezone, utc_now
from shared.utilities.recurrence import get_occurrences_in_range, parse_rrule
from modules.planner.domain.entities import Task, TaskDependency, CalendarEvent, TimeEntry, TimeBlock
from modules.planner.domain.enums import TaskStatus, TaskPriority, EventType, DependencyType
from modules.planner.application.commands import *
from modules.planner.application.queries import *
from modules.planner.application.dto import *
from modules.planner.infrastructure.repositories import (
    TaskRepository, TaskDependencyRepository, CalendarEventRepository,
    TimeEntryRepository, TimeBlockRepository
)


def _validate_area(owner_id, area_id):
    if area_id:
        from modules.core.infrastructure.models import Area
        if not Area.objects.filter(
            id=area_id, owner_id=owner_id, is_deleted=False
        ).exists():
            raise NotFoundError("Area not found")


def _validate_task_relations(owner_id, project_id, project_node_id,
                             category_id, tag_ids, goal_id=None,
                             milestone_id=None, area_id=None):
    """Project/node/category/tags must belong to the owner.

    Without this, a task could reference another user's project/category
    and leak its name through the DTO relation attributes.
    """
    from modules.core.infrastructure.models import (
        Category as CoreCategory, Tag as CoreTag,
    )
    from modules.projects.infrastructure.models import Project, ProjectNode

    project = None
    if project_id:
        project = Project.objects.filter(
            id=project_id, owner_id=owner_id, is_deleted=False
        ).first()
        if project is None:
            raise NotFoundError("Project not found")
    if project_node_id:
        node = ProjectNode.objects.filter(
            id=project_node_id, owner_id=owner_id, is_deleted=False
        ).first()
        if node is None:
            raise NotFoundError("Project node not found")
        if project_id and str(node.project_id) != str(project_id):
            raise ValidationError("Project node belongs to a different project")
    if category_id:
        if not CoreCategory.objects.filter(
            id=category_id, owner_id=owner_id, is_deleted=False
        ).exists():
            raise NotFoundError("Category not found")
    if tag_ids:
        found = CoreTag.objects.filter(
            id__in=list(tag_ids), owner_id=owner_id, is_deleted=False
        ).count()
        if found != len(set(tag_ids)):
            raise NotFoundError("Tag not found")
    if goal_id:
        from modules.goals.infrastructure.models import Goal
        if not Goal.objects.filter(
            id=goal_id, owner_id=owner_id, is_deleted=False
        ).exists():
            raise NotFoundError("Goal not found")
    _validate_area(owner_id, area_id)
    if milestone_id:
        from modules.projects.infrastructure.models import Milestone
        milestone = Milestone.objects.filter(
            id=milestone_id, owner_id=owner_id, is_deleted=False).first()
        if milestone is None:
            raise NotFoundError("Milestone not found")
        if project_id and str(milestone.project_id) != str(project_id):
            raise ValidationError("Milestone belongs to a different project")


def _apply_task_links(owner_id, task, habit_id, contact_ids, note_ids,
                      fields_set=None):
    """habit/contact/note relations live in the Link table (feature 5)."""
    from django.contrib.auth import get_user_model
    from modules.relations.application import services as link_services
    owner = get_user_model().objects.get(id=owner_id)
    present = fields_set if fields_set is not None else {
        name for name, value in (("habit_id", habit_id),
                                 ("contact_ids", contact_ids),
                                 ("note_ids", note_ids)) if value is not None
    }
    if "habit_id" in present:
        link_services.replace_links(
            owner, "task", task.id, "related",
            [("habit", habit_id)] if habit_id else [])
    if "contact_ids" in present:
        link_services.replace_links(
            owner, "task", task.id, "involves",
            [("contact", cid) for cid in (contact_ids or [])])
    if "note_ids" in present:
        link_services.replace_links(
            owner, "task", task.id, "related",
            [("note", nid) for nid in (note_ids or [])])


def _task_link_ids(owner_id, task_id):
    from modules.relations.infrastructure.models import Link
    habit_id, contact_ids, note_ids = None, [], []
    for link in Link.objects.filter(
            owner_id=owner_id, source_type="task", source_id=task_id,
            is_deleted=False):
        if link.relation_type == "related" and link.target_type == "habit":
            habit_id = link.target_id
        elif link.relation_type == "involves" and link.target_type == "contact":
            contact_ids.append(link.target_id)
        elif link.relation_type == "related" and link.target_type == "note":
            note_ids.append(link.target_id)
    return habit_id, contact_ids, note_ids


def _validate_owned_task(owner_id, task_id):
    if task_id:
        from modules.planner.infrastructure.models import Task as TaskModel
        if not TaskModel.objects.filter(
            id=task_id, owner_id=owner_id, is_deleted=False
        ).exists():
            raise NotFoundError("Task not found")


def _validate_event_relations(owner_id, task_id, contact_ids, habit_id=None,
                              area_id=None):
    _validate_owned_task(owner_id, task_id)
    _validate_area(owner_id, area_id)
    if habit_id:
        from modules.habits.infrastructure.models import Habit
        if not Habit.objects.filter(
            id=habit_id, owner_id=owner_id, is_deleted=False
        ).exists():
            raise NotFoundError("Habit not found")
    if contact_ids:
        from modules.people.infrastructure.models import Contact
        found = Contact.objects.filter(
            id__in=list(contact_ids), owner_id=owner_id, is_deleted=False
        ).count()
        if found != len(set(contact_ids)):
            raise NotFoundError("Contact not found")


def _validate_recurrence_rule(rule, start):
    if rule:
        try:
            parse_rrule(rule, start)
        except Exception:
            raise ValidationError("Invalid recurrence_rule")


def _resolve_timezone(owner_id, tz_name):
    """Explicit query timezone, else the user's settings, else UTC."""
    if tz_name:
        try:
            return Timezone(name=tz_name)
        except ValueError:
            raise ValidationError(f"Invalid timezone: {tz_name}")
    from django.contrib.auth import get_user_model
    user = get_user_model().objects.filter(id=owner_id).first()
    return get_user_timezone(user) if user is not None else Timezone.UTC()


def _relation_attr(obj, relation, attr):
    """Display attribute of an ORM relation, or None (DTO/entity)."""
    if not getattr(obj, f"{relation}_id", None):
        return None
    related = getattr(obj, relation, None)
    return getattr(related, attr, None) if related is not None else None


class TaskService(ApplicationService):
    """Task management service."""

    def __init__(self):
        super().__init__()
        self.task_repo = TaskRepository()
        self.dependency_repo = TaskDependencyRepository()

    def create_task(self, command: CreateTaskCommand) -> TaskDTO:
        """Create a new task."""
        # Validate parent task if provided
        if command.parent_task_id:
            parent = self.task_repo.get_by_id(command.parent_task_id, command.owner_id)
            if not parent:
                raise NotFoundError("Parent task not found")

        if not (command.title or "").strip():
            raise ValidationError("title is required")
        _validate_task_relations(
            command.owner_id, command.project_id, command.project_node_id,
            command.category_id, command.tag_ids, command.goal_id,
            getattr(command, "milestone_id", None),
            getattr(command, "area_id", None),
        )
        from modules.relations.application.phase2 import derive_horizon
        horizon = getattr(command, "horizon", None) or derive_horizon(
            command.status.value if hasattr(command.status, "value")
            else command.status, command.start_date, command.due_date)

        task = Task(
            owner_id=command.owner_id,
            title=command.title,
            description=command.description,
            status=command.status,
            priority=command.priority,
            start_date=command.start_date,
            due_date=command.due_date,
            estimated_duration=command.estimated_duration,
            project_id=command.project_id,
            project_node_id=command.project_node_id,
            goal_id=command.goal_id,
            parent_task_id=command.parent_task_id,
            tags=command.tag_ids,
            category_id=command.category_id,
            area_id=getattr(command, "area_id", None),
            horizon=horizon,
            milestone_id=getattr(command, "milestone_id", None),
            board_order=getattr(command, "board_order", None) or 0,
        )

        try:
            task = self.task_repo.create(task)
            if command.tag_ids:
                task.tags.set(command.tag_ids)
            _apply_task_links(command.owner_id, task, command.habit_id,
                              command.contact_ids, command.note_ids)
        except ObjectDoesNotExist as exc:
            raise NotFoundError("Related object not found") from exc
        self.publish_domain_events(task)

        return self._task_to_dto(task)

    def update_task(self, command: UpdateTaskCommand) -> TaskDTO:
        """Update a task."""
        task = self.task_repo.get_by_id(command.task_id, command.owner_id)
        if not task:
            raise NotFoundError("Task not found")

        # Validate parent task
        if command.parent_task_id is not None:
            if str(command.parent_task_id) == str(command.task_id):
                raise CircularDependencyError("Task cannot be its own parent")
            if command.parent_task_id:
                parent = self.task_repo.get_by_id(command.parent_task_id, command.owner_id)
                if not parent:
                    raise NotFoundError("Parent task not found")
                # Check for cycles
                if self._would_create_cycle(task, command.parent_task_id):
                    raise CircularDependencyError("Would create circular dependency")

        # Build update dict.  A field is applied when it carries a
        # value, or when the client sent it explicitly (null clears).
        fields_set = getattr(command, "fields_set", set()) or set()
        updates = {}
        for name in (
            "title", "description", "status", "priority", "start_date",
            "due_date", "estimated_duration", "project_id",
            "project_node_id", "goal_id", "parent_task_id", "category_id",
            "area_id", "horizon", "milestone_id", "board_order",
        ):
            value = getattr(command, name)
            if value is not None or name in fields_set:
                if name in ("title", "description") and value is None:
                    continue
                updates[name] = value.value if hasattr(value, "value") else value

        _validate_task_relations(
            command.owner_id,
            updates.get("project_id", task.project_id),
            updates.get("project_node_id", task.project_node_id),
            updates.get("category_id", task.category_id),
            command.tag_ids,
            updates.get("goal_id", task.goal_id),
            updates.get("milestone_id", getattr(task, "milestone_id", None)),
            updates.get("area_id", getattr(task, "area_id", None)),
        )
        # Status/date changes re-derive horizon unless explicitly set.
        if "horizon" not in updates and (
                "status" in updates or "start_date" in updates
                or "due_date" in updates):
            from modules.relations.application.phase2 import derive_horizon
            new_status = updates.get("status", task.status)
            if new_status in ("done", "cancelled"):
                updates["horizon"] = "logbook"
            elif getattr(task, "horizon", "inbox") in (
                    "inbox", "upcoming", "logbook"):
                updates["horizon"] = derive_horizon(
                    new_status,
                    updates.get("start_date", task.start_date),
                    updates.get("due_date", task.due_date))
        for name, value in updates.items():
            setattr(task, name, value)
        try:
            self.task_repo.update(task)
            if command.tag_ids is not None or "tag_ids" in fields_set:
                task.tags.set(command.tag_ids or [])
            _apply_task_links(command.owner_id, task, command.habit_id,
                              command.contact_ids, command.note_ids,
                              fields_set=fields_set)
        except (ObjectDoesNotExist, IntegrityError) as exc:
            raise NotFoundError("Related object not found") from exc
        self.publish_domain_events(task)

        return self._task_to_dto(task)

    def complete_task(self, command: CompleteTaskCommand) -> TaskDTO:
        """Complete a task."""
        task = self.task_repo.get_by_id(command.task_id, command.owner_id)
        if not task:
            raise NotFoundError("Task not found")

        try:
            task.complete()
        except ValueError as exc:
            raise InvalidTransitionError(str(exc)) from exc
        task.horizon = "logbook"
        self.task_repo.update(task)
        self.publish_domain_events(task)

        return self._task_to_dto(task)

    def cancel_task(self, command: CancelTaskCommand) -> TaskDTO:
        """Cancel a task."""
        task = self.task_repo.get_by_id(command.task_id, command.owner_id)
        if not task:
            raise NotFoundError("Task not found")

        try:
            task.cancel()
        except ValueError as exc:
            raise InvalidTransitionError(str(exc)) from exc
        task.horizon = "logbook"
        self.task_repo.update(task)
        self.publish_domain_events(task)

        return self._task_to_dto(task)

    def archive_task(self, command: ArchiveTaskCommand) -> TaskDTO:
        """Archive a task."""
        task = self.task_repo.get_by_id(command.task_id, command.owner_id)
        if not task:
            raise NotFoundError("Task not found")

        task.archive()
        self.task_repo.update(task)
        self.publish_domain_events(task)

        return self._task_to_dto(task)

    def reopen_task(self, command: ReopenTaskCommand) -> TaskDTO:
        """Reopen a completed task."""
        task = self.task_repo.get_by_id(command.task_id, command.owner_id)
        if not task:
            raise NotFoundError("Task not found")

        try:
            task.reopen()
        except ValueError as exc:
            raise InvalidTransitionError(str(exc)) from exc
        if getattr(task, "horizon", "") == "logbook":
            task.horizon = "anytime"
        self.task_repo.update(task)
        self.publish_domain_events(task)

        return self._task_to_dto(task)

    def get_task(self, query: GetTaskQuery) -> TaskDTO:
        """Get a single task."""
        task = self.task_repo.get_by_id(query.task_id, query.owner_id, query.include_deleted)
        if not task:
            raise NotFoundError("Task not found")
        return self._task_to_dto(task)

    def list_tasks(self, query: ListTasksQuery) -> TaskListResponse:
        """List tasks with filters."""
        qs = self.task_repo.for_owner(query.owner_id)

        if query.status:
            qs = qs.filter(status__in=[
                s.value if hasattr(s, "value") else s for s in query.status
            ])
        if query.priority:
            qs = qs.filter(priority__in=[
                p.value if hasattr(p, "value") else p for p in query.priority
            ])
        if query.project_id:
            qs = qs.filter(project_id=query.project_id)
        if query.project_node_id:
            qs = qs.filter(project_node_id=query.project_node_id)
        if query.goal_id:
            qs = qs.filter(goal_id=query.goal_id)
        if query.tag_ids:
            qs = qs.filter(tags__id__in=query.tag_ids).distinct()
        if query.category_id:
            qs = qs.filter(category_id=query.category_id)
        if getattr(query, "area_id", None):
            qs = qs.filter(area_id=query.area_id)
        if query.overdue_only:
            qs = qs.filter(due_date__lt=utc_now()).exclude(
                status__in=[TaskStatus.DONE.value, TaskStatus.CANCELLED.value]
            )
        if query.due_before:
            qs = qs.filter(due_date__lt=query.due_before)
        if query.due_after:
            qs = qs.filter(due_date__gt=query.due_after)
        if query.search:
            qs = qs.filter(
                models.Q(title__icontains=query.search) |
                models.Q(description__icontains=query.search)
            )
        if getattr(query, "horizon", None):
            qs = qs.filter(horizon__in=query.horizon)
        if getattr(query, "milestone_id", None):
            qs = qs.filter(milestone_id=query.milestone_id)

        # ``priority`` is a string field, so ordering by it directly
        # sorts alphabetically (high < low < medium < urgent) instead
        # of by severity.  Map the priority terms onto a rank
        # annotation following the TaskPriority enum order
        # (low < medium < high < urgent): ``priority`` is lowest
        # first, ``-priority`` (the frontend/default term) is most
        # urgent first.  Terms may arrive repeated (``?ordering=a&
        # ordering=b``) or comma-separated in a single parameter.
        ordering = []
        for term in query.ordering or []:
            for token in str(term).split(","):
                token = token.strip()
                if not token:
                    continue
                if token in ("priority", "-priority"):
                    if "_priority_rank" not in ordering and (
                        "-_priority_rank" not in ordering
                    ):
                        qs = qs.annotate(
                            _priority_rank=models.Case(
                                *(
                                    models.When(
                                        priority=priority.value,
                                        then=models.Value(rank),
                                    )
                                    for rank, priority in enumerate(TaskPriority)
                                ),
                                # Unknown/legacy values rank below low.
                                default=models.Value(-1),
                                output_field=models.IntegerField(),
                            )
                        )
                    ordering.append(
                        "-_priority_rank" if token.startswith("-")
                        else "_priority_rank"
                    )
                else:
                    ordering.append(token)
        qs = qs.order_by(*ordering)

        items, total = paginate_queryset(qs, query.params)
        return TaskListResponse(
            items=[self._task_to_dto(t) for t in items],
            total=total,
            page=query.params.page,
            page_size=query.params.page_size,
            total_pages=max(
                1, (total + query.params.page_size - 1) // query.params.page_size
            ),
        )

    def get_overdue_tasks(self, query: GetOverdueTasksQuery) -> TaskListResponse:
        """Get overdue tasks."""
        qs = self.task_repo.for_owner(query.owner_id).filter(
            due_date__lt=utc_now()
        ).exclude(
            status__in=[TaskStatus.DONE.value, TaskStatus.CANCELLED.value]
        ).order_by("due_date")
        items, total = paginate_queryset(qs, query.params)
        return TaskListResponse(
            items=[self._task_to_dto(t) for t in items],
            total=total,
            page=query.params.page,
            page_size=query.params.page_size,
            total_pages=max(
                1, (total + query.params.page_size - 1) // query.params.page_size
            ),
        )

    def create_dependency(self, command: CreateTaskDependencyCommand) -> TaskDependencyDTO:
        """Create a task dependency."""
        # Validate both tasks exist and belong to owner
        pred = self.task_repo.get_by_id(command.predecessor_id, command.owner_id)
        succ = self.task_repo.get_by_id(command.successor_id, command.owner_id)
        if not pred or not succ:
            raise NotFoundError("One or both tasks not found")

        if command.predecessor_id == command.successor_id:
            raise CircularDependencyError("Task cannot depend on itself")

        # Check for cycles
        dep = TaskDependency(
            owner_id=command.owner_id,
            predecessor_id=command.predecessor_id,
            successor_id=command.successor_id,
            dependency_type=command.dependency_type,
            lag=command.lag,
        )

        # Validate no cycle with existing dependencies
        existing = self.dependency_repo.get_for_task(command.owner_id)
        if not dep.validate_no_cycle(existing + [dep]):
            raise CircularDependencyError("Dependency would create a cycle")

        try:
            dep = self.dependency_repo.create(dep)
        except IntegrityError as exc:
            raise ConflictError("Dependency already exists") from exc
        # Mirror into the relations graph as a blocks edge (feature 9);
        # cycle safety already checked above + in create_link.
        try:
            from django.contrib.auth import get_user_model
            from modules.relations.application import services as link_services
            owner = get_user_model().objects.get(id=command.owner_id)
            link_services.create_link(
                owner, "task", command.predecessor_id,
                "task", command.successor_id, "blocks")
        except Exception:
            pass
        return self._dependency_to_dto(dep)

    def delete_dependency(self, command: DeleteTaskDependencyCommand) -> None:
        """Delete a task dependency."""
        dep = self.dependency_repo.get_by_id(command.dependency_id)
        if not dep:
            raise NotFoundError("Dependency not found")

        # Verify ownership through tasks
        pred = self.task_repo.get_by_id(dep.predecessor_id, command.owner_id)
        if not pred:
            raise NotFoundError("Dependency not found")

        self.dependency_repo.delete(dep)

    def get_dependencies(self, query: GetTaskDependenciesQuery) -> List[TaskDependencyDTO]:
        """Get task dependencies."""
        if query.direction not in ("predecessors", "successors", "both"):
            raise ValidationError("direction must be predecessors, successors or both")
        task = self.task_repo.get_by_id(query.task_id, query.owner_id)
        if not task:
            raise NotFoundError("Task not found")
        deps = self.dependency_repo.get_for_task(
            query.owner_id, query.task_id, query.direction
        )
        return [self._dependency_to_dto(d) for d in deps]

    def _would_create_cycle(self, task: Task, new_parent_id: uuid.UUID) -> bool:
        """Check if setting new parent would create a cycle."""
        current_id = new_parent_id
        while current_id:
            if current_id == task.id:
                return True
            parent = self.task_repo.get_by_id(current_id, task.owner_id)
            if not parent or not parent.parent_task_id:
                break
            current_id = parent.parent_task_id
        return False

    def _task_to_dto(self, task) -> TaskDTO:
        # Handle both domain entity (owner_id) and model (owner)
        owner_id = getattr(task, 'owner_id', None)
        if owner_id is None and hasattr(task, 'owner'):
            owner_id = task.owner.id if task.owner else None
        
        # Handle tags - domain entity has list, model has ManyToManyManager
        tags = getattr(task, 'tags', None)
        if hasattr(tags, 'all'):
            tags = [t.id for t in tags.all()]
        
        return TaskDTO(
            id=task.id,
            owner_id=owner_id,
            title=task.title,
            description=task.description,
            status=task.status,
            priority=task.priority,
            start_date=task.start_date,
            due_date=task.due_date,
            estimated_duration=task.estimated_duration,
            actual_duration=task.actual_duration,
            project_id=task.project_id,
            project_node_id=task.project_node_id,
            goal_id=getattr(task, "goal_id", None),
            parent_task_id=task.parent_task_id,
            tag_ids=tags or [],
            category_id=task.category_id,
            area_id=getattr(task, "area_id", None),
            area_name=_relation_attr(task, "area", "name"),
            area_color=_relation_attr(task, "area", "color"),
            completed_at=task.completed_at,
            cancelled_at=task.cancelled_at,
            archived_at=task.archived_at,
            created_at=task.created_at,
            updated_at=task.updated_at,
            project_name=_relation_attr(task, "project", "name"),
            goal_name=_relation_attr(task, "goal", "title"),
            habit_id=_task_link_ids(owner_id, task.id)[0],
            contact_ids=_task_link_ids(owner_id, task.id)[1],
            note_ids=_task_link_ids(owner_id, task.id)[2],
            category_name=_relation_attr(task, "category", "name"),
            parent_task_title=_relation_attr(task, "parent_task", "title"),
            horizon=getattr(task, "horizon", "inbox") or "inbox",
            rollover_count=getattr(task, "rollover_count", 0) or 0,
            milestone_id=getattr(task, "milestone_id", None),
            board_order=getattr(task, "board_order", 0) or 0,
            **self._dependency_fields(owner_id, task),
        )

    def _dependency_fields(self, owner_id, task):
        try:
            from django.contrib.auth import get_user_model
            from modules.relations.application.phase2 import dependency_info
            owner = get_user_model().objects.get(id=owner_id)
            # dependency_info needs a model-like task; DTO/entity ok.
            info = dependency_info(owner, task)
            return {"is_blocked": info["is_blocked"],
                    "blocked_by": info["blocked_by"],
                    "blocking": info["blocking"],
                    "is_next_action": info["is_next_action"]}
        except Exception:
            return {}

    def _dependency_to_dto(self, dep: TaskDependency) -> TaskDependencyDTO:
        return TaskDependencyDTO(
            id=dep.id,
            predecessor_id=dep.predecessor_id,
            successor_id=dep.successor_id,
            dependency_type=dep.dependency_type,
            lag=dep.lag,
            created_at=dep.created_at,
            predecessor_title=_relation_attr(dep, "predecessor", "title"),
            successor_title=_relation_attr(dep, "successor", "title"),
        )


class CalendarService(ApplicationService):
    """Calendar service."""

    def __init__(self):
        super().__init__()
        self.event_repo = CalendarEventRepository()

    def create_event(self, command: CreateCalendarEventCommand) -> CalendarEventDTO:
        """Create a calendar event."""
        if command.end <= command.start:
            raise ValidationError("end must be after start")
        _validate_event_relations(
            command.owner_id, command.task_id, command.contact_ids,
            command.habit_id, getattr(command, "area_id", None),
        )
        _validate_recurrence_rule(command.recurrence_rule, command.start)
        event = CalendarEvent(
            owner_id=command.owner_id,
            title=command.title,
            description=command.description,
            event_type=command.event_type,
            start=command.start,
            end=command.end,
            timezone=command.timezone,
            all_day=command.all_day,
            location=command.location,
            contact_ids=command.contact_ids,
            status=getattr(command, "status", "confirmed") or "confirmed",
            recurrence_rule=command.recurrence_rule or "",
            recurrence_exceptions=command.recurrence_exceptions,
            reminder_minutes=command.reminder_minutes,
            task_id=command.task_id,
            habit_id=command.habit_id,
            area_id=getattr(command, "area_id", None),
        )

        try:
            event = self.event_repo.create(event)
            if command.contact_ids:
                event.contacts.set(command.contact_ids)
        except ObjectDoesNotExist as exc:
            raise NotFoundError("Related object not found") from exc
        self.publish_domain_events(event)

        return self._event_to_dto(event)

    def update_event(self, command: UpdateCalendarEventCommand) -> CalendarEventDTO:
        """Update a calendar event."""
        event = self.event_repo.get_by_id(command.event_id, command.owner_id)
        if not event:
            raise NotFoundError("Event not found")

        fields_set = getattr(command, "fields_set", set()) or set()
        for field in ["title", "description", "event_type", "start", "end",
                      "timezone", "all_day", "location", "status",
                      "recurrence_rule", "recurrence_exceptions",
                      "reminder_minutes", "task_id", "habit_id", "area_id"]:
            value = getattr(command, field, None)
            if value is not None or field in fields_set:
                if field in ("title", "description", "location") and value is None:
                    continue
                if field == "recurrence_rule" and value is None:
                    value = ""
                setattr(
                    event, field,
                    value.value if hasattr(value, "value") else value,
                )

        if event.end <= event.start:
            raise ValidationError("end must be after start")
        _validate_event_relations(
            command.owner_id, event.task_id, command.contact_ids,
            event.habit_id, getattr(event, "area_id", None),
        )
        _validate_recurrence_rule(event.recurrence_rule, event.start)
        try:
            self.event_repo.update(event)
            if command.contact_ids is not None or "contact_ids" in fields_set:
                event.contacts.set(command.contact_ids or [])
        except (ObjectDoesNotExist, IntegrityError) as exc:
            raise NotFoundError("Related object not found") from exc
        self.publish_domain_events(event)

        return self._event_to_dto(event)

    def get_events(self, query: GetCalendarEventsQuery) -> CalendarEventListResponse:
        """Get calendar events in range."""
        qs = self.event_repo.for_owner(query.owner_id)

        event_types = [
            t.value if hasattr(t, "value") else t
            for t in (query.event_types or [])
        ]
        if query.include_recurring:
            # Include recurring events by expanding them
            events = self.event_repo.get_events_in_range(
                query.owner_id, query.start_date, query.end_date
            )
            if event_types:
                events = [e for e in events if e.event_type in event_types]
            if getattr(query, "area_id", None):
                events = [e for e in events
                          if str(getattr(e, "area_id", None)) == str(query.area_id)]
            items = [self._event_to_dto(e) for e in events]
            total = len(items)
        else:
            qs = qs.filter(
                start__lt=query.end_date, end__gt=query.start_date,
                recurrence_rule__exact="",
            )
            if event_types:
                qs = qs.filter(event_type__in=event_types)
            if getattr(query, "area_id", None):
                qs = qs.filter(area_id=query.area_id)
            qs = qs.order_by("start")
            items, total = paginate_queryset(qs, PaginationParams(page=1, page_size=1000))

        return CalendarEventListResponse(
            items=items,
            total=total,
            page=1,
            page_size=max(total, 1),
            total_pages=1,
        )

    def _event_to_dto(self, event) -> CalendarEventDTO:
        # Handle both domain entity (owner_id) and model (owner)
        owner_id = getattr(event, 'owner_id', None)
        if owner_id is None and hasattr(event, 'owner'):
            owner_id = event.owner.id if event.owner else None
        
        # Handle contacts - domain entity has list, model has ManyToManyManager
        contact_ids = getattr(event, 'contact_ids', None)
        if contact_ids is None and hasattr(event, 'contacts'):
            try:
                contact_ids = [c.id for c in event.contacts.all()]
            except ValueError:
                contact_ids = []
        
        return CalendarEventDTO(
            id=event.id,
            owner_id=owner_id,
            title=event.title,
            description=event.description,
            event_type=event.event_type,
            start=event.start,
            end=event.end,
            timezone=getattr(event.timezone, "name", event.timezone),
            all_day=event.all_day,
            location=event.location,
            contact_ids=contact_ids or [],
            status=event.status,
            recurrence_rule=event.recurrence_rule,
            recurrence_exceptions=event.recurrence_exceptions,
            reminder_minutes=event.reminder_minutes,
            task_id=event.task_id,
            habit_id=getattr(event, "habit_id", None),
            area_id=getattr(event, "area_id", None),
            area_name=_relation_attr(event, "area", "name"),
            area_color=_relation_attr(event, "area", "color"),
            created_at=event.created_at,
            updated_at=event.updated_at,
            task_title=_relation_attr(event, "task", "title"),
            habit_title=_relation_attr(event, "habit", "title"),
        )


class TimeTrackingService(ApplicationService):
    """Time tracking service."""

    def __init__(self):
        super().__init__()
        self.entry_repo = TimeEntryRepository()
        self.block_repo = TimeBlockRepository()

    def start_timer(self, command: StartTimerCommand) -> TimeEntryDTO:
        """Start a timer."""
        # Check if there's already a running timer
        running = self.entry_repo.get_running_timer(command.owner_id)
        if running:
            raise TimerAlreadyRunningError("A timer is already running")
        _validate_owned_task(command.owner_id, command.task_id)

        entry = TimeEntry(
            owner_id=command.owner_id,
            task_id=command.task_id,
            description=command.description,
            start_time=utc_now(),
            is_running=True,
        )

        try:
            entry = self.entry_repo.create(entry)
        except ObjectDoesNotExist as exc:
            raise NotFoundError("Task not found") from exc
        return self._entry_to_dto(entry)

    def stop_timer(self, command: StopTimerCommand) -> TimeEntryDTO:
        """Stop the running timer."""
        entry = self.entry_repo.get_running_timer(command.owner_id)
        if not entry:
            raise NotFoundError("No running timer found")

        entry.stop()
        self.entry_repo.update(entry)
        return self._entry_to_dto(entry)

    def create_time_entry(self, command: CreateTimeEntryCommand) -> TimeEntryDTO:
        """Create a manual time entry."""
        _validate_owned_task(command.owner_id, command.task_id)
        if command.end_time and command.end_time <= command.start_time:
            raise ValidationError("end_time must be after start_time")
        if command.duration and command.duration <= timedelta(0):
            raise ValidationError("duration must be positive")
        if command.duration and not command.end_time:
            command.end_time = command.start_time + command.duration
        elif command.end_time and not command.duration:
            command.duration = command.end_time - command.start_time

        entry = TimeEntry(
            owner_id=command.owner_id,
            task_id=command.task_id,
            description=command.description,
            start_time=command.start_time,
            end_time=command.end_time,
            duration=command.duration,
            is_running=False,
        )

        try:
            entry = self.entry_repo.create(entry)
        except ObjectDoesNotExist as exc:
            raise NotFoundError("Task not found") from exc
        return self._entry_to_dto(entry)

    def get_entries(self, query: GetTimeEntriesQuery) -> TimeEntryListResponse:
        """Get time entries."""
        qs = self.entry_repo.for_owner(query.owner_id)

        if query.task_id:
            qs = qs.filter(task_id=query.task_id)
        if query.start_date:
            qs = qs.filter(start_time__date__gte=query.start_date)
        if query.end_date:
            qs = qs.filter(start_time__date__lte=query.end_date)

        qs = qs.order_by("-start_time")
        items, total = paginate_queryset(qs, query.params)

        return TimeEntryListResponse(
            items=[self._entry_to_dto(e) for e in items],
            total=total,
            page=query.params.page,
            page_size=query.params.page_size,
            total_pages=max(
                1, (total + query.params.page_size - 1) // query.params.page_size
            ),
        )

    def _entry_to_dto(self, entry) -> TimeEntryDTO:
        # Handle both domain entity (owner_id) and model (owner)
        owner_id = getattr(entry, 'owner_id', None)
        if owner_id is None and hasattr(entry, 'owner'):
            owner_id = entry.owner.id if entry.owner else None
        
        return TimeEntryDTO(
            id=entry.id,
            owner_id=owner_id,
            task_id=entry.task_id,
            description=entry.description,
            start_time=entry.start_time,
            end_time=entry.end_time,
            duration=entry.duration,
            is_running=entry.is_running,
            created_at=entry.created_at,
            updated_at=entry.updated_at,
            task_title=_relation_attr(entry, "task", "title"),
        )


class SchedulingService(ApplicationService):
    """Scheduling service for time blocks and availability."""

    def __init__(self):
        super().__init__()
        self.block_repo = TimeBlockRepository()
        self.task_repo = TaskRepository()
        self.event_repo = CalendarEventRepository()

    def create_time_block(self, command: CreateTimeBlockCommand) -> TimeBlockDTO:
        """Create a time block for a task."""
        if command.end <= command.start:
            raise ValidationError("end must be after start")
        _validate_owned_task(command.owner_id, command.task_id)
        # Check for conflicts
        conflicts = self._check_conflicts(command.owner_id, command.start, command.end)
        if conflicts:
            raise ConflictError(f"Time slot conflicts with {len(conflicts)} existing event(s)")

        block = TimeBlock(
            owner_id=command.owner_id,
            task_id=command.task_id,
            start=command.start,
            end=command.end,
            timezone=command.timezone,
        )

        try:
            block = self.block_repo.create(block)
        except ObjectDoesNotExist as exc:
            raise NotFoundError("Task not found") from exc
        return self._block_to_dto(block)

    def update_time_block(self, command: UpdateTimeBlockCommand) -> TimeBlockDTO:
        """Update a time block."""
        block = self.block_repo.get_by_id(command.block_id, command.owner_id)
        if not block:
            raise NotFoundError("Time block not found")

        if command.start or command.end:
            start = command.start or block.start
            end = command.end or block.end
            conflicts = self._check_conflicts(command.owner_id, start, end, exclude_id=command.block_id)
            if conflicts:
                raise ConflictError("Time slot conflicts with existing event(s)")

        if command.start:
            block.start = command.start
        if command.end:
            block.end = command.end
        if block.end <= block.start:
            raise ValidationError("end must be after start")
        if command.task_id:
            _validate_owned_task(command.owner_id, command.task_id)
            block.task_id = command.task_id
        if getattr(command, "is_completed", None) is not None:
            block.is_completed = command.is_completed
        if getattr(command, "is_cancelled", None) is not None:
            block.is_cancelled = command.is_cancelled

        block = self.block_repo.update(block)
        return self._block_to_dto(block)

    def complete_time_block(self, command: CompleteTimeBlockCommand) -> TimeBlockDTO:
        """Complete a time block."""
        block = self.block_repo.get_by_id(command.block_id, command.owner_id)
        if not block:
            raise NotFoundError("Time block not found")

        block.is_completed = True
        block = self.block_repo.update(block)
        return self._block_to_dto(block)

    def get_today_schedule(self, query: GetTodayScheduleQuery) -> TodayScheduleDTO:
        """Get today's schedule."""
        target_date = query.date or date.today()
        tz = _resolve_timezone(query.owner_id, getattr(query, "timezone", None))
        start, end = tz.get_date_range(target_date)

        tasks = self.task_repo.get_for_date(query.owner_id, start, end)
        events = self.event_repo.get_events_in_range(query.owner_id, start, end)
        blocks = self.block_repo.get_for_date(query.owner_id, start, end)

        return TodayScheduleDTO(
            date=target_date,
            tasks=[self._task_to_dto(t) for t in tasks],
            events=[self._event_to_dto(e) for e in events],
            time_blocks=[self._block_to_dto(b) for b in blocks],
        )

    def get_weekly_schedule(self, query: GetWeeklyScheduleQuery) -> WeeklyScheduleDTO:
        """Get weekly schedule."""
        week_start = query.week_start or date.today()
        # Adjust to week start day (Monday)
        week_start = week_start - timedelta(days=week_start.weekday())
        week_end = week_start + timedelta(days=6)

        tz = _resolve_timezone(query.owner_id, getattr(query, "timezone", None))
        start, _ = tz.get_date_range(week_start)
        _, end = tz.get_date_range(week_end)

        tasks = self.task_repo.get_for_date(query.owner_id, start, end)
        events = self.event_repo.get_events_in_range(query.owner_id, start, end)
        blocks = self.block_repo.get_for_date_range(query.owner_id, start, end)

        # Group by day
        days = []
        for i in range(7):
            day_date = week_start + timedelta(days=i)
            day_start, day_end = tz.get_date_range(day_date)

            day_tasks = [
                t for t in tasks
                if (t.due_date and day_start <= t.due_date < day_end)
                or (t.start_date and day_start <= t.start_date < day_end)
            ] if tasks else []
            day_events = [e for e in events if day_start <= e.start < day_end] if events else []
            day_blocks = [b for b in blocks if day_start <= b.start < day_end] if blocks else []

            days.append(TodayScheduleDTO(
                date=day_date,
                tasks=[self._task_to_dto(t) for t in day_tasks],
                events=[self._event_to_dto(e) for e in day_events],
                time_blocks=[self._block_to_dto(b) for b in day_blocks],
            ))

        return WeeklyScheduleDTO(week_start=week_start, days=days)

    def find_available_time(self, query: FindAvailableTimeQuery) -> List[AvailableTimeDTO]:
        """Find available time slots."""
        if query.duration <= 0:
            raise ValidationError("duration must be positive")
        if query.end_date <= query.start_date:
            raise ValidationError("end must be after start")
        _resolve_timezone(query.owner_id, getattr(query, "timezone", None))
        # Get all busy slots (events + time blocks)
        busy_slots = self._get_busy_slots(query.owner_id, query.start_date, query.end_date, query.exclude_task_id)

        # Find gaps
        available = []
        current = query.start_date
        duration = timedelta(minutes=query.duration)

        for slot in busy_slots:
            if current + duration <= slot["start"]:
                available.append(AvailableTimeDTO(
                    start=current,
                    end=current + duration,
                    duration_minutes=query.duration,
                ))
            current = max(current, slot["end"])

        # Check after last busy slot
        if current + duration <= query.end_date:
            available.append(AvailableTimeDTO(
                start=current,
                end=current + duration,
                duration_minutes=query.duration,
            ))

        return available

    def get_overdue_tasks(self, query: GetOverdueTasksQuery) -> TaskListResponse:
        """Get overdue tasks."""
        qs = self.task_repo.for_owner(query.owner_id).filter(
            due_date__lt=utc_now()
        ).exclude(
            status__in=[TaskStatus.DONE.value, TaskStatus.CANCELLED.value]
        ).order_by("due_date")
        items, total = paginate_queryset(qs, query.params)
        return TaskListResponse(
            items=[self._task_to_dto(t) for t in items],
            total=total,
            page=query.params.page,
            page_size=query.params.page_size,
            total_pages=max(
                1, (total + query.params.page_size - 1) // query.params.page_size
            ),
        )

    def _check_conflicts(self, owner_id: uuid.UUID, start: datetime, end: datetime,
                         exclude_id: Optional[uuid.UUID] = None) -> List:
        """Check for time conflicts."""
        conflicts = []
        # Check events
        events = self.event_repo.get_overlapping(owner_id, start, end, exclude_id)
        conflicts.extend(events)
        # Check time blocks
        blocks = self.block_repo.get_overlapping(owner_id, start, end, exclude_id)
        conflicts.extend(blocks)
        return conflicts

    def _get_busy_slots(self, owner_id: uuid.UUID, start: datetime, end: datetime,
                        exclude_task_id: Optional[uuid.UUID]) -> List[dict]:
        """Get all busy time slots."""
        slots = []
        events = self.event_repo.get_overlapping(owner_id, start, end)
        for e in events:
            if e.task_id != exclude_task_id:
                slots.append({"start": e.start, "end": e.end})
        blocks = self.block_repo.get_overlapping(owner_id, start, end)
        for b in blocks:
            if b.task_id != exclude_task_id:
                slots.append({"start": b.start, "end": b.end})
        slots.sort(key=lambda x: x["start"])
        return slots

    def _task_to_dto(self, task: Task) -> TaskDTO:
        tags = getattr(task, "tags", None)
        if hasattr(tags, "all"):
            try:
                tags = [t.id for t in tags.all()]
            except ValueError:
                tags = []
        return TaskDTO(
            id=task.id, owner_id=task.owner_id, title=task.title,
            description=task.description, status=task.status, priority=task.priority,
            start_date=task.start_date, due_date=task.due_date,
            estimated_duration=task.estimated_duration, actual_duration=task.actual_duration,
            project_id=task.project_id, project_node_id=task.project_node_id,
            goal_id=getattr(task, "goal_id", None),
            parent_task_id=task.parent_task_id,
            tag_ids=tags or [], category_id=task.category_id,
            area_id=getattr(task, "area_id", None),
            area_name=_relation_attr(task, "area", "name"),
            area_color=_relation_attr(task, "area", "color"),
            completed_at=task.completed_at, cancelled_at=task.cancelled_at,
            archived_at=task.archived_at, created_at=task.created_at, updated_at=task.updated_at,
            project_name=_relation_attr(task, "project", "name"),
            category_name=_relation_attr(task, "category", "name"),
            parent_task_title=_relation_attr(task, "parent_task", "title"),
        )

    def _event_to_dto(self, event) -> CalendarEventDTO:
        # Handle both domain entity (owner_id) and model (owner)
        owner_id = getattr(event, 'owner_id', None)
        if owner_id is None and hasattr(event, 'owner'):
            owner_id = event.owner.id if event.owner else None
        
        # Handle contacts - domain entity has list, model has ManyToManyManager
        contact_ids = getattr(event, 'contact_ids', None)
        if contact_ids is None and hasattr(event, 'contacts'):
            try:
                contact_ids = [c.id for c in event.contacts.all()]
            except ValueError:
                contact_ids = []
        
        # Handle timezone - domain entity has Timezone object, model has string
        tz = getattr(event, 'timezone', 'UTC')
        if hasattr(tz, 'name'):
            tz = tz.name
        
        return CalendarEventDTO(
            id=event.id, owner_id=owner_id, title=event.title,
            description=event.description, event_type=event.event_type,
            start=event.start, end=event.end, timezone=tz,
            all_day=event.all_day, location=event.location, contact_ids=contact_ids or [],
            status=event.status, recurrence_rule=event.recurrence_rule,
            recurrence_exceptions=event.recurrence_exceptions, reminder_minutes=event.reminder_minutes,
            task_id=event.task_id, habit_id=getattr(event, "habit_id", None),
            created_at=event.created_at, updated_at=event.updated_at,
            task_title=_relation_attr(event, "task", "title"),
            habit_title=_relation_attr(event, "habit", "title"),
        )

    def _block_to_dto(self, block) -> TimeBlockDTO:
        # Handle both domain entity (owner_id) and model (owner)
        owner_id = getattr(block, 'owner_id', None)
        if owner_id is None and hasattr(block, 'owner'):
            owner_id = block.owner.id if block.owner else None
        
        return TimeBlockDTO(
            id=block.id, owner_id=owner_id, task_id=block.task_id,
            start=block.start, end=block.end,
            timezone=getattr(block.timezone, "name", block.timezone),
            is_completed=block.is_completed, is_cancelled=block.is_cancelled,
            created_at=block.created_at, updated_at=block.updated_at,
            task_title=_relation_attr(block, "task", "title"),
        )
