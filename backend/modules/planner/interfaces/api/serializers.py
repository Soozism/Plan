"""
Planner API serializers.
"""
from rest_framework import serializers
from django.utils import timezone
from modules.planner.infrastructure.models import Task, TaskDependency, CalendarEvent, TimeEntry, TimeBlock
from modules.planner.domain.enums import TaskStatus, TaskPriority, EventType, DependencyType


class TaskSerializer(serializers.ModelSerializer):
    """Task serializer."""
    tags = serializers.ListField(child=serializers.UUIDField(), required=False)
    tag_details = serializers.SerializerMethodField()
    category_name = serializers.CharField(source="category.name", read_only=True)
    project_name = serializers.CharField(source="project.name", read_only=True)
    parent_task_title = serializers.CharField(source="parent_task.title", read_only=True)
    is_overdue = serializers.BooleanField(read_only=True)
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
        read_only_fields = ["id", "completed_at", "cancelled_at", "archived_at",
                            "actual_duration", "created_at", "updated_at"]

    def get_tag_details(self, obj):
        return [{"id": str(t.id), "name": t.name, "color": t.color} for t in obj.tags.all()]

    def get_subtasks_count(self, obj):
        return obj.subtasks.count()


class TaskCreateSerializer(TaskSerializer):
    """Task create serializer."""
    class Meta(TaskSerializer.Meta):
        pass


class TaskUpdateSerializer(TaskSerializer):
    """Task update serializer."""
    class Meta(TaskSerializer.Meta):
        pass


class TaskDependencySerializer(serializers.ModelSerializer):
    """Task dependency serializer."""
    predecessor_title = serializers.CharField(source="predecessor.title", read_only=True)
    successor_title = serializers.CharField(source="successor.title", read_only=True)

    class Meta:
        model = TaskDependency
        fields = [
            "id", "predecessor", "predecessor_title", "successor", "successor_title",
            "dependency_type", "lag", "created_at",
        ]
        read_only_fields = ["id", "created_at"]


class TaskDependencyCreateSerializer(serializers.ModelSerializer):
    """Task dependency create serializer."""
    class Meta:
        model = TaskDependency
        fields = ["predecessor", "successor", "dependency_type", "lag"]


class CalendarEventSerializer(serializers.ModelSerializer):
    """Calendar event serializer."""
    contacts = serializers.ListField(child=serializers.UUIDField(), required=False)
    contact_details = serializers.SerializerMethodField()
    task_title = serializers.CharField(source="task.title", read_only=True)
    habit_title = serializers.CharField(source="habit.title", read_only=True)
    duration = serializers.DurationField(read_only=True)

    class Meta:
        model = CalendarEvent
        fields = [
            "id", "title", "description", "event_type", "start", "end",
            "timezone", "all_day", "location", "contacts", "contact_details",
            "status", "recurrence_rule", "recurrence_exceptions", "reminder_minutes",
            "task", "task_title", "habit", "habit_title", "duration",
            "created_at", "updated_at",
        ]
        read_only_fields = ["id", "created_at", "updated_at"]

    def get_contact_details(self, obj):
        return [{"id": str(c.id), "name": c.display_name or f"{c.first_name} {c.last_name}"}
                for c in obj.contacts.all()]


class CalendarEventCreateSerializer(CalendarEventSerializer):
    """Calendar event create serializer."""
    class Meta(CalendarEventSerializer.Meta):
        pass


class TimeEntrySerializer(serializers.ModelSerializer):
    """Time entry serializer."""
    task_title = serializers.CharField(source="task.title", read_only=True)
    is_running = serializers.BooleanField(read_only=True)

    class Meta:
        model = TimeEntry
        fields = [
            "id", "task", "task_title", "description", "start_time", "end_time",
            "duration", "is_running", "created_at", "updated_at",
        ]
        read_only_fields = ["id", "duration", "is_running", "created_at", "updated_at"]


class TimeEntryCreateSerializer(serializers.ModelSerializer):
    """Time entry create serializer."""
    class Meta:
        model = TimeEntry
        fields = ["task", "description", "start_time", "end_time", "duration"]


class TimeBlockSerializer(serializers.ModelSerializer):
    """Time block serializer."""
    task_title = serializers.CharField(source="task.title", read_only=True)
    duration = serializers.DurationField(read_only=True)

    class Meta:
        model = TimeBlock
        fields = [
            "id", "task", "task_title", "start", "end", "timezone",
            "is_completed", "is_cancelled", "duration",
            "created_at", "updated_at",
        ]
        read_only_fields = ["id", "created_at", "updated_at"]


class TimeBlockCreateSerializer(TimeBlockSerializer):
    """Time block create serializer."""
    class Meta(TimeBlockSerializer.Meta):
        pass


class TimeBlockUpdateSerializer(serializers.ModelSerializer):
    """Time block update serializer."""
    class Meta:
        model = TimeBlock
        fields = ["start", "end", "task", "is_completed", "is_cancelled"]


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
