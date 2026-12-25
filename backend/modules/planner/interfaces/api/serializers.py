"""
Planner API serializers.

Read serializers serialize application DTOs (``*_id`` attributes, no ORM
relations) as well as model instances (retrieve / today / running timer);
both shapes must work, following the people-module pattern.  Relation
fields therefore read from the ``*_id`` source, and display-name / count
fields are ``SerializerMethodField``s that tolerate either shape.

Write payloads are parsed by the ``*InputSerializer`` classes at the
bottom: the Flutter drafts send bare relation keys (``project``,
``parent_task``, ``tags``, ``task`` ...) while older clients send the
``*_id`` forms, so both are accepted and normalized to ``*_id``.
``estimated_duration`` is numeric minutes on the wire (the frontend
sends and reads minutes); it is stored as a ``timedelta``.
"""
from datetime import timedelta

from rest_framework import serializers

from modules.planner.infrastructure.models import (
    Task, TaskDependency, CalendarEvent, TimeEntry, TimeBlock,
)
from modules.planner.domain.enums import (
    TaskStatus, TaskPriority, EventType, DependencyType,
)
from shared.domain.value_objects import Timezone


def _validate_timezone(value):
    try:
        return Timezone(name=value).name
    except ValueError:
        raise serializers.ValidationError(f"Invalid timezone: {value}")


def _enum_value(value):
    return value.value if hasattr(value, "value") else value


def _related_name(obj, relation, attr="name"):
    """Display name of an ORM relation, or None for DTOs / unset FKs."""
    related = getattr(obj, relation, None)
    if related is None:
        return None
    return getattr(related, attr, None)


def _m2m_ids(obj, manager_name, ids_name):
    """Ids from an ORM M2M manager (model) or an id list (DTO/entity)."""
    ids = getattr(obj, ids_name, None)
    if ids is not None:
        return [str(i) for i in ids]
    manager = getattr(obj, manager_name, None)
    if manager is None:
        return []
    if hasattr(manager, "all"):
        try:
            return [str(item.id) for item in manager.all()]
        except ValueError:
            # Unsaved model instance (e.g. expanded recurring event).
            return []
    return [str(i) for i in manager]


class MinutesDurationField(serializers.Field):
    """Duration as numeric minutes on the wire, ``timedelta`` internally.

    Accepts minutes (``90``, ``"90"``) and, for older clients, DRF
    duration strings (``"01:30:00"``).
    """

    default_error_messages = {
        "invalid": "A valid duration in minutes is required.",
    }

    def to_internal_value(self, data):
        if isinstance(data, timedelta):
            return data
        if isinstance(data, bool):
            self.fail("invalid")
        if isinstance(data, (int, float)):
            minutes = data
        elif isinstance(data, str):
            text = data.strip()
            try:
                minutes = float(text)
            except ValueError:
                try:
                    return serializers.DurationField().to_internal_value(text)
                except serializers.ValidationError:
                    self.fail("invalid")
        else:
            self.fail("invalid")
        if minutes < 0:
            self.fail("invalid")
        return timedelta(minutes=minutes)

    def to_representation(self, value):
        if value is None:
            return None
        if isinstance(value, timedelta):
            return int(round(value.total_seconds() / 60))
        return value


class TaskSerializer(serializers.ModelSerializer):
    """Task read serializer (DTO- and model-compatible)."""

    status = serializers.SerializerMethodField()
    priority = serializers.SerializerMethodField()
    estimated_duration = MinutesDurationField(read_only=True, allow_null=True)
    actual_duration = serializers.DurationField(read_only=True, allow_null=True)
    project = serializers.UUIDField(source="project_id", read_only=True, allow_null=True)
    project_name = serializers.SerializerMethodField()
    project_node = serializers.UUIDField(
        source="project_node_id", read_only=True, allow_null=True
    )
    goal = serializers.SerializerMethodField()
    goal_id = serializers.SerializerMethodField()
    goal_name = serializers.SerializerMethodField()
    habit_id = serializers.SerializerMethodField()
    contact_ids = serializers.SerializerMethodField()
    note_ids = serializers.SerializerMethodField()
    parent_task = serializers.UUIDField(
        source="parent_task_id", read_only=True, allow_null=True
    )
    parent_task_title = serializers.SerializerMethodField()
    tags = serializers.SerializerMethodField()
    tag_details = serializers.SerializerMethodField()
    category = serializers.UUIDField(source="category_id", read_only=True, allow_null=True)
    category_name = serializers.SerializerMethodField()
    area = serializers.SerializerMethodField()
    area_id = serializers.SerializerMethodField()
    area_name = serializers.SerializerMethodField()
    area_color = serializers.SerializerMethodField()
    is_overdue = serializers.SerializerMethodField()
    subtasks_count = serializers.SerializerMethodField()
    horizon = serializers.SerializerMethodField()
    rollover_count = serializers.SerializerMethodField()
    milestone = serializers.SerializerMethodField()
    milestone_id = serializers.SerializerMethodField()
    board_order = serializers.SerializerMethodField()
    is_blocked = serializers.SerializerMethodField()
    blocked_by = serializers.SerializerMethodField()
    blocking = serializers.SerializerMethodField()
    is_next_action = serializers.SerializerMethodField()
    people = serializers.SerializerMethodField()

    class Meta:
        model = Task
        fields = [
            "id", "title", "description", "status", "priority",
            "start_date", "due_date", "completed_at", "cancelled_at", "archived_at",
            "estimated_duration", "actual_duration",
            "project", "project_name", "project_node",
            "goal", "goal_id", "goal_name", "habit_id", "contact_ids",
            "note_ids", "parent_task", "parent_task_title",
            "tags", "tag_details", "category", "category_name",
            "area", "area_id", "area_name", "area_color",
            "is_overdue", "subtasks_count",
            "horizon", "rollover_count", "milestone", "milestone_id",
            "board_order", "is_blocked", "blocked_by", "blocking",
            "is_next_action", "people",
            "created_at", "updated_at",
        ]
        read_only_fields = fields

    def get_status(self, obj):
        return _enum_value(obj.status)

    def get_priority(self, obj):
        return _enum_value(obj.priority)

    def get_project_name(self, obj):
        return getattr(obj, "project_name", None) or _related_name(obj, "project")

    def get_goal(self, obj):
        goal_id = getattr(obj, "goal_id", None)
        return str(goal_id) if goal_id else None

    def get_goal_id(self, obj):
        return self.get_goal(obj)

    def get_goal_name(self, obj):
        return getattr(obj, "goal_name", None) or _related_name(
            obj, "goal", "title")

    def _link_ids(self, obj):
        habit_id = getattr(obj, "habit_id", None)
        contact_ids = getattr(obj, "contact_ids", None)
        note_ids = getattr(obj, "note_ids", None)
        if contact_ids is None and hasattr(obj, "_meta"):
            from modules.planner.application.services import _task_link_ids
            habit_id, contact_ids, note_ids = _task_link_ids(obj.owner_id, obj.id)
        return habit_id, contact_ids or [], note_ids or []

    def get_habit_id(self, obj):
        habit_id = self._link_ids(obj)[0]
        return str(habit_id) if habit_id else None

    def get_contact_ids(self, obj):
        return [str(i) for i in self._link_ids(obj)[1]]

    def get_note_ids(self, obj):
        return [str(i) for i in self._link_ids(obj)[2]]

    def get_parent_task_title(self, obj):
        return getattr(obj, "parent_task_title", None) or _related_name(
            obj, "parent_task", "title"
        )

    def get_tags(self, obj):
        return _m2m_ids(obj, "tags", "tag_ids")

    def get_tag_details(self, obj):
        tags = getattr(obj, "tags", None)
        if tags is not None and hasattr(tags, "all"):
            try:
                return [
                    {"id": str(t.id), "name": t.name, "color": t.color}
                    for t in tags.all()
                ]
            except ValueError:
                return []
        return [{"id": tag_id} for tag_id in self.get_tags(obj)]

    def get_category_name(self, obj):
        return getattr(obj, "category_name", None) or _related_name(obj, "category")

    def get_area_id(self, obj):
        value = getattr(obj, "area_id", None)
        return str(value) if value else None

    def get_area(self, obj):
        return self.get_area_id(obj)

    def get_area_name(self, obj):
        return getattr(obj, "area_name", None) or _related_name(obj, "area")

    def get_area_color(self, obj):
        return getattr(obj, "area_color", None) or _related_name(
            obj, "area", "color")

    def get_is_overdue(self, obj):
        value = getattr(obj, "is_overdue", False)
        return bool(value() if callable(value) else value)

    def get_horizon(self, obj):
        return getattr(obj, "horizon", None) or "inbox"

    def get_rollover_count(self, obj):
        return getattr(obj, "rollover_count", 0) or 0

    def get_milestone_id(self, obj):
        value = getattr(obj, "milestone_id", None)
        return str(value) if value else None

    def get_milestone(self, obj):
        return self.get_milestone_id(obj)

    def get_board_order(self, obj):
        return getattr(obj, "board_order", 0) or 0

    def _dependency(self, obj):
        if hasattr(obj, "is_blocked") and not hasattr(obj, "_meta"):
            return {"is_blocked": bool(obj.is_blocked),
                    "blocked_by": getattr(obj, "blocked_by", []) or [],
                    "blocking": getattr(obj, "blocking", []) or [],
                    "is_next_action": bool(getattr(obj, "is_next_action", False))}
        if hasattr(obj, "_meta"):
            from modules.relations.application.phase2 import dependency_info
            return dependency_info(obj.owner, obj)
        return {"is_blocked": False, "blocked_by": [], "blocking": [],
                "is_next_action": False}

    def get_is_blocked(self, obj):
        return self._dependency(obj)["is_blocked"]

    def get_blocked_by(self, obj):
        return self._dependency(obj)["blocked_by"]

    def get_blocking(self, obj):
        return self._dependency(obj)["blocking"]

    def get_is_next_action(self, obj):
        return self._dependency(obj)["is_next_action"]

    def get_people(self, obj):
        owner_id = getattr(obj, "owner_id", None)
        if not owner_id:
            return []
        from django.contrib.auth import get_user_model
        from modules.relations.application.phase2 import involvements
        owner = get_user_model().objects.filter(id=owner_id).first()
        return involvements(owner, "task", obj.id) if owner else []

    def get_subtasks_count(self, obj):
        subtasks = getattr(obj, "subtasks", None)
        if subtasks is not None and hasattr(subtasks, "count"):
            try:
                return subtasks.count()
            except ValueError:
                return 0
        return getattr(obj, "subtasks_count", 0) or 0


class TaskCreateSerializer(TaskSerializer):
    """Kept for schema/import compatibility; writes use TaskInputSerializer."""


class TaskUpdateSerializer(TaskSerializer):
    """Kept for schema/import compatibility; writes use TaskInputSerializer."""


class TaskDependencySerializer(serializers.ModelSerializer):
    """Task dependency read serializer (DTO- and model-compatible)."""

    predecessor = serializers.UUIDField(source="predecessor_id", read_only=True)
    predecessor_title = serializers.SerializerMethodField()
    successor = serializers.UUIDField(source="successor_id", read_only=True)
    successor_title = serializers.SerializerMethodField()
    dependency_type = serializers.SerializerMethodField()

    class Meta:
        model = TaskDependency
        fields = [
            "id", "predecessor", "predecessor_title", "successor", "successor_title",
            "dependency_type", "lag", "created_at",
        ]
        read_only_fields = fields

    def get_predecessor_title(self, obj):
        return getattr(obj, "predecessor_title", None) or _related_name(
            obj, "predecessor", "title"
        )

    def get_successor_title(self, obj):
        return getattr(obj, "successor_title", None) or _related_name(
            obj, "successor", "title"
        )

    def get_dependency_type(self, obj):
        return _enum_value(obj.dependency_type)


class TaskDependencyCreateSerializer(TaskDependencySerializer):
    """Kept for compatibility; writes use TaskDependencyInputSerializer."""


class CalendarEventSerializer(serializers.ModelSerializer):
    """Calendar event read serializer (DTO- and model-compatible)."""

    event_type = serializers.SerializerMethodField()
    contacts = serializers.SerializerMethodField()
    contact_details = serializers.SerializerMethodField()
    task = serializers.UUIDField(source="task_id", read_only=True, allow_null=True)
    task_title = serializers.SerializerMethodField()
    habit = serializers.SerializerMethodField()
    habit_id = serializers.SerializerMethodField()
    habit_title = serializers.SerializerMethodField()
    area = serializers.SerializerMethodField()
    area_id = serializers.SerializerMethodField()
    area_name = serializers.SerializerMethodField()
    area_color = serializers.SerializerMethodField()
    duration = serializers.SerializerMethodField()
    source = serializers.SerializerMethodField()
    source_contact_event_id = serializers.SerializerMethodField()

    class Meta:
        model = CalendarEvent
        fields = [
            "id", "title", "description", "event_type", "start", "end",
            "timezone", "all_day", "location", "contacts", "contact_details",
            "status", "recurrence_rule", "recurrence_exceptions", "reminder_minutes",
            "task", "task_title", "habit", "habit_id", "habit_title", "duration",
            "area", "area_id", "area_name", "area_color",
            "source", "source_contact_event_id",
            "created_at", "updated_at",
        ]
        read_only_fields = fields

    def get_event_type(self, obj):
        return _enum_value(obj.event_type)

    def get_contacts(self, obj):
        return _m2m_ids(obj, "contacts", "contact_ids")

    def get_contact_details(self, obj):
        contacts = getattr(obj, "contacts", None)
        if contacts is not None and hasattr(contacts, "all"):
            try:
                return [
                    {
                        "id": str(c.id),
                        "name": c.display_name or f"{c.first_name} {c.last_name}",
                    }
                    for c in contacts.all()
                ]
            except ValueError:
                return []
        return [{"id": contact_id} for contact_id in self.get_contacts(obj)]

    def get_task_title(self, obj):
        return getattr(obj, "task_title", None) or _related_name(obj, "task", "title")

    def get_habit(self, obj):
        habit_id = getattr(obj, "habit_id", None)
        return str(habit_id) if habit_id else None

    def get_habit_id(self, obj):
        return self.get_habit(obj)

    def get_habit_title(self, obj):
        return getattr(obj, "habit_title", None) or _related_name(
            obj, "habit", "title")

    def get_area_id(self, obj):
        value = getattr(obj, "area_id", None)
        return str(value) if value else None

    def get_area(self, obj):
        return self.get_area_id(obj)

    def get_area_name(self, obj):
        return getattr(obj, "area_name", None) or _related_name(obj, "area")

    def get_area_color(self, obj):
        return getattr(obj, "area_color", None) or _related_name(
            obj, "area", "color")

    def get_duration(self, obj):
        duration = getattr(obj, "duration", None)
        if duration is None and getattr(obj, "start", None) and getattr(obj, "end", None):
            duration = obj.end - obj.start
        if duration is None:
            return None
        return serializers.DurationField().to_representation(duration)

    def get_source(self, obj):
        return getattr(obj, "source", "") or ""

    def get_source_contact_event_id(self, obj):
        value = getattr(obj, "source_contact_event_id", None)
        return str(value) if value else None


class CalendarEventCreateSerializer(CalendarEventSerializer):
    """Kept for compatibility; writes use CalendarEventInputSerializer."""


class TimeEntrySerializer(serializers.ModelSerializer):
    """Time entry read serializer (DTO- and model-compatible)."""

    task = serializers.UUIDField(source="task_id", read_only=True, allow_null=True)
    task_title = serializers.SerializerMethodField()
    duration = serializers.DurationField(read_only=True, allow_null=True)

    class Meta:
        model = TimeEntry
        fields = [
            "id", "task", "task_title", "description", "start_time", "end_time",
            "duration", "is_running", "created_at", "updated_at",
        ]
        read_only_fields = fields

    def get_task_title(self, obj):
        return getattr(obj, "task_title", None) or _related_name(obj, "task", "title")


class TimeEntryCreateSerializer(TimeEntrySerializer):
    """Kept for compatibility; writes use TimeEntryInputSerializer."""


class TimeBlockSerializer(serializers.ModelSerializer):
    """Time block read serializer (DTO- and model-compatible)."""

    task = serializers.UUIDField(source="task_id", read_only=True, allow_null=True)
    task_id = serializers.UUIDField(read_only=True, allow_null=True)
    task_title = serializers.SerializerMethodField()
    title = serializers.SerializerMethodField()
    kind = serializers.SerializerMethodField()
    duration = serializers.SerializerMethodField()
    duration_minutes = serializers.SerializerMethodField()

    class Meta:
        model = TimeBlock
        fields = [
            "id", "task", "task_id", "task_title", "title", "kind",
            "start", "end", "timezone",
            "is_completed", "is_cancelled", "duration", "duration_minutes",
            "created_at", "updated_at",
        ]
        read_only_fields = fields

    def get_task_title(self, obj):
        return getattr(obj, "task_title", None) or _related_name(obj, "task", "title")

    def get_title(self, obj):
        return getattr(obj, "title", "") or self.get_task_title(obj) or ""

    def get_kind(self, obj):
        return getattr(obj, "kind", None) or "task"

    def get_duration_minutes(self, obj):
        duration = getattr(obj, "duration", None)
        if duration is None and getattr(obj, "start", None) and getattr(obj, "end", None):
            duration = obj.end - obj.start
        return int(duration.total_seconds() // 60) if duration else None

    def get_duration(self, obj):
        duration = getattr(obj, "duration", None)
        if duration is None and getattr(obj, "start", None) and getattr(obj, "end", None):
            duration = obj.end - obj.start
        if duration is None:
            return None
        return serializers.DurationField().to_representation(duration)


class TimeBlockCreateSerializer(TimeBlockSerializer):
    """Kept for compatibility; writes use TimeBlockInputSerializer."""


class TimeBlockUpdateSerializer(TimeBlockSerializer):
    """Kept for compatibility; writes use TimeBlockInputSerializer."""


class TodayScheduleSerializer(serializers.Serializer):
    """Today's schedule serializer."""

    date = serializers.DateField()
    tasks = TaskSerializer(many=True)
    events = CalendarEventSerializer(many=True)
    time_blocks = TimeBlockSerializer(many=True)
    habits = serializers.ListField(child=serializers.DictField())


class WeeklyScheduleSerializer(serializers.Serializer):
    """Weekly schedule serializer."""

    week_start = serializers.DateField()
    days = TodayScheduleSerializer(many=True)


class AvailableTimeSerializer(serializers.Serializer):
    """Available time slot serializer."""

    start = serializers.DateTimeField()
    end = serializers.DateTimeField()
    duration_minutes = serializers.IntegerField()


class TimeStatsSerializer(serializers.Serializer):
    """Time tracking statistics serializer."""

    total_tracked = serializers.DurationField()
    by_task = serializers.DictField()
    by_project = serializers.DictField()
    by_day = serializers.DictField()


# --- Input serializers ---------------------------------------------------
# The write views build typed application commands, so request payloads
# must be parsed/validated here first (invalid enum values are a 400,
# not an unhandled ValueError -> 500).  Both relation key forms are
# accepted: the Flutter drafts send ``project`` / ``parent_task`` /
# ``tags`` / ``task`` / ``contacts`` while the command layer uses
# ``project_id`` / ``parent_task_id`` / ``tag_ids`` / ``task_id`` /
# ``contact_ids``.  ``validate`` normalizes everything to the ``*_id``
# form, preserving explicit nulls (clearing a relation on update).


def _normalize_aliases(attrs, aliases):
    """Map bare relation keys to their ``*_id`` form in validated data."""
    for bare, canonical in aliases.items():
        if bare in attrs:
            value = attrs.pop(bare)
            # An explicit *_id key wins over the bare form.
            attrs.setdefault(canonical, value)
    return attrs


class TaskInputSerializer(serializers.Serializer):
    title = serializers.CharField(required=False, allow_blank=True, max_length=500)
    description = serializers.CharField(required=False, allow_blank=True)
    status = serializers.ChoiceField(
        choices=[e.value for e in TaskStatus], required=False
    )
    priority = serializers.ChoiceField(
        choices=[e.value for e in TaskPriority], required=False
    )
    start_date = serializers.DateTimeField(required=False, allow_null=True)
    due_date = serializers.DateTimeField(required=False, allow_null=True)
    estimated_duration = MinutesDurationField(required=False, allow_null=True)
    project = serializers.UUIDField(required=False, allow_null=True)
    project_id = serializers.UUIDField(required=False, allow_null=True)
    project_node = serializers.UUIDField(required=False, allow_null=True)
    project_node_id = serializers.UUIDField(required=False, allow_null=True)
    goal = serializers.UUIDField(required=False, allow_null=True)
    goal_id = serializers.UUIDField(required=False, allow_null=True)
    parent_task = serializers.UUIDField(required=False, allow_null=True)
    parent_task_id = serializers.UUIDField(required=False, allow_null=True)
    category = serializers.UUIDField(required=False, allow_null=True)
    category_id = serializers.UUIDField(required=False, allow_null=True)
    area = serializers.UUIDField(required=False, allow_null=True)
    area_id = serializers.UUIDField(required=False, allow_null=True)
    tags = serializers.ListField(
        child=serializers.UUIDField(), required=False, allow_null=True
    )
    tag_ids = serializers.ListField(
        child=serializers.UUIDField(), required=False, allow_null=True
    )
    habit = serializers.UUIDField(required=False, allow_null=True)
    habit_id = serializers.UUIDField(required=False, allow_null=True)
    contacts = serializers.ListField(
        child=serializers.UUIDField(), required=False, allow_null=True)
    contact_ids = serializers.ListField(
        child=serializers.UUIDField(), required=False, allow_null=True)
    notes = serializers.ListField(
        child=serializers.UUIDField(), required=False, allow_null=True)
    note_ids = serializers.ListField(
        child=serializers.UUIDField(), required=False, allow_null=True)
    horizon = serializers.ChoiceField(
        choices=["inbox", "someday", "anytime", "upcoming", "today",
                 "evening", "logbook"], required=False, allow_null=True)
    milestone = serializers.UUIDField(required=False, allow_null=True)
    milestone_id = serializers.UUIDField(required=False, allow_null=True)
    board_order = serializers.IntegerField(required=False)

    def validate(self, attrs):
        return _normalize_aliases(attrs, {
            "milestone": "milestone_id",
            "habit": "habit_id",
            "contacts": "contact_ids",
            "notes": "note_ids",
            "project": "project_id",
            "project_node": "project_node_id",
            "goal": "goal_id",
            "parent_task": "parent_task_id",
            "category": "category_id",
            "area": "area_id",
            "tags": "tag_ids",
        })


class CalendarEventInputSerializer(serializers.Serializer):
    title = serializers.CharField(required=False, allow_blank=True, max_length=500)
    description = serializers.CharField(required=False, allow_blank=True)
    # Includes the frontend values work/deadline/blocked (see EventType).
    event_type = serializers.ChoiceField(
        choices=[e.value for e in EventType], required=False
    )
    start = serializers.DateTimeField(required=False)
    end = serializers.DateTimeField(required=False)
    timezone = serializers.CharField(required=False, max_length=50)
    all_day = serializers.BooleanField(required=False)
    location = serializers.CharField(required=False, allow_blank=True, max_length=500)
    contacts = serializers.ListField(
        child=serializers.UUIDField(), required=False, allow_null=True
    )
    contact_ids = serializers.ListField(
        child=serializers.UUIDField(), required=False, allow_null=True
    )
    status = serializers.ChoiceField(
        choices=["confirmed", "tentative", "cancelled"], required=False
    )
    recurrence_rule = serializers.CharField(
        required=False, allow_blank=True, allow_null=True
    )
    recurrence_exceptions = serializers.ListField(
        child=serializers.DateTimeField(), required=False
    )
    reminder_minutes = serializers.ListField(
        child=serializers.IntegerField(min_value=0), required=False
    )
    task = serializers.UUIDField(required=False, allow_null=True)
    task_id = serializers.UUIDField(required=False, allow_null=True)
    habit = serializers.UUIDField(required=False, allow_null=True)
    habit_id = serializers.UUIDField(required=False, allow_null=True)
    area = serializers.UUIDField(required=False, allow_null=True)
    area_id = serializers.UUIDField(required=False, allow_null=True)

    def validate_timezone(self, value):
        return _validate_timezone(value)

    def validate(self, attrs):
        attrs = _normalize_aliases(attrs, {
            "contacts": "contact_ids",
            "task": "task_id",
            "habit": "habit_id",
            "area": "area_id",
        })
        start, end = attrs.get("start"), attrs.get("end")
        if start is not None and end is not None and end <= start:
            raise serializers.ValidationError("end must be after start")
        return attrs


class TaskDependencyInputSerializer(serializers.Serializer):
    predecessor = serializers.UUIDField(required=False)
    predecessor_id = serializers.UUIDField(required=False)
    successor = serializers.UUIDField(required=False)
    successor_id = serializers.UUIDField(required=False)
    dependency_type = serializers.ChoiceField(
        choices=[e.value for e in DependencyType], required=False
    )
    lag = MinutesDurationField(required=False)

    def validate(self, attrs):
        attrs = _normalize_aliases(attrs, {
            "predecessor": "predecessor_id",
            "successor": "successor_id",
        })
        missing = [k for k in ("predecessor_id", "successor_id") if not attrs.get(k)]
        if missing:
            raise serializers.ValidationError(
                {k: "This field is required." for k in missing}
            )
        return attrs


class TimeEntryInputSerializer(serializers.Serializer):
    task = serializers.UUIDField(required=False, allow_null=True)
    task_id = serializers.UUIDField(required=False, allow_null=True)
    description = serializers.CharField(required=False, allow_blank=True)
    start_time = serializers.DateTimeField(required=False)
    end_time = serializers.DateTimeField(required=False, allow_null=True)
    duration = MinutesDurationField(required=False, allow_null=True)

    def validate(self, attrs):
        return _normalize_aliases(attrs, {"task": "task_id"})


class TimerStartInputSerializer(serializers.Serializer):
    task = serializers.UUIDField(required=False, allow_null=True)
    task_id = serializers.UUIDField(required=False, allow_null=True)
    description = serializers.CharField(required=False, allow_blank=True)

    def validate(self, attrs):
        return _normalize_aliases(attrs, {"task": "task_id"})


class TimeBlockInputSerializer(serializers.Serializer):
    task = serializers.UUIDField(required=False, allow_null=True)
    task_id = serializers.UUIDField(required=False, allow_null=True)
    title = serializers.CharField(required=False, allow_blank=True, max_length=500)
    kind = serializers.ChoiceField(
        required=False,
        choices=["task", "focus", "work", "personal", "habit", "event",
                 "buffer"])
    force = serializers.BooleanField(required=False)
    allow_conflict = serializers.BooleanField(required=False)
    start = serializers.DateTimeField(required=False)
    end = serializers.DateTimeField(required=False)
    timezone = serializers.CharField(required=False, max_length=50)
    is_completed = serializers.BooleanField(required=False)
    is_cancelled = serializers.BooleanField(required=False)

    def validate_timezone(self, value):
        return _validate_timezone(value)

    def validate(self, attrs):
        attrs = _normalize_aliases(attrs, {"task": "task_id"})
        start, end = attrs.get("start"), attrs.get("end")
        if start is not None and end is not None and end <= start:
            raise serializers.ValidationError("end must be after start")
        return attrs
