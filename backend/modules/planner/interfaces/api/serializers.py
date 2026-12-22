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
    # ``goal`` is not a model field (commented out); the DTO carries
    # ``goal_id``.  Keep the wire key for the frontend, always null
    # until the relation exists.
    goal = serializers.SerializerMethodField()
    parent_task = serializers.UUIDField(
        source="parent_task_id", read_only=True, allow_null=True
    )
    parent_task_title = serializers.SerializerMethodField()
    tags = serializers.SerializerMethodField()
    tag_details = serializers.SerializerMethodField()
    category = serializers.UUIDField(source="category_id", read_only=True, allow_null=True)
    category_name = serializers.SerializerMethodField()
    is_overdue = serializers.SerializerMethodField()
    subtasks_count = serializers.SerializerMethodField()

    class Meta:
        model = Task
        fields = [
            "id", "title", "description", "status", "priority",
            "start_date", "due_date", "completed_at", "cancelled_at", "archived_at",
            "estimated_duration", "actual_duration",
            "project", "project_name", "project_node",
            "goal", "parent_task", "parent_task_title",
            "tags", "tag_details", "category", "category_name",
            "is_overdue", "subtasks_count",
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

    def get_is_overdue(self, obj):
        value = getattr(obj, "is_overdue", False)
        return bool(value() if callable(value) else value)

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
    # ``habit`` is not a model field (commented out); the DTO carries
    # ``habit_id``.  Keep the wire keys for the frontend.
    habit = serializers.SerializerMethodField()
    habit_title = serializers.SerializerMethodField()
    duration = serializers.SerializerMethodField()

    class Meta:
        model = CalendarEvent
        fields = [
            "id", "title", "description", "event_type", "start", "end",
            "timezone", "all_day", "location", "contacts", "contact_details",
            "status", "recurrence_rule", "recurrence_exceptions", "reminder_minutes",
            "task", "task_title", "habit", "habit_title", "duration",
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

    def get_habit_title(self, obj):
        return _related_name(obj, "habit", "title")

    def get_duration(self, obj):
        duration = getattr(obj, "duration", None)
        if duration is None and getattr(obj, "start", None) and getattr(obj, "end", None):
            duration = obj.end - obj.start
        if duration is None:
            return None
        return serializers.DurationField().to_representation(duration)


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
    task_title = serializers.SerializerMethodField()
    duration = serializers.SerializerMethodField()

    class Meta:
        model = TimeBlock
        fields = [
            "id", "task", "task_title", "start", "end", "timezone",
            "is_completed", "is_cancelled", "duration",
            "created_at", "updated_at",
        ]
        read_only_fields = fields

    def get_task_title(self, obj):
        return getattr(obj, "task_title", None) or _related_name(obj, "task", "title")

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
    tags = serializers.ListField(
        child=serializers.UUIDField(), required=False, allow_null=True
    )
    tag_ids = serializers.ListField(
        child=serializers.UUIDField(), required=False, allow_null=True
    )

    def validate(self, attrs):
        return _normalize_aliases(attrs, {
            "project": "project_id",
            "project_node": "project_node_id",
            "goal": "goal_id",
            "parent_task": "parent_task_id",
            "category": "category_id",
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
        child=serializers.IntegerField(), required=False
    )
    task = serializers.UUIDField(required=False, allow_null=True)
    task_id = serializers.UUIDField(required=False, allow_null=True)
    habit = serializers.UUIDField(required=False, allow_null=True)
    habit_id = serializers.UUIDField(required=False, allow_null=True)

    def validate(self, attrs):
        attrs = _normalize_aliases(attrs, {
            "contacts": "contact_ids",
            "task": "task_id",
            "habit": "habit_id",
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
    start = serializers.DateTimeField(required=False)
    end = serializers.DateTimeField(required=False)
    timezone = serializers.CharField(required=False, max_length=50)
    is_completed = serializers.BooleanField(required=False)
    is_cancelled = serializers.BooleanField(required=False)

    def validate(self, attrs):
        attrs = _normalize_aliases(attrs, {"task": "task_id"})
        start, end = attrs.get("start"), attrs.get("end")
        if start is not None and end is not None and end <= start:
            raise serializers.ValidationError("end must be after start")
        return attrs
