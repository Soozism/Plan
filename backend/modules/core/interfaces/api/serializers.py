"""
Core API serializers.
"""
from rest_framework import serializers
from modules.core.infrastructure.models import UserSettings, Tag, Category
from shared.domain.value_objects import Timezone


class TimezoneField(serializers.CharField):
    """Timezone field with validation."""
    def to_internal_value(self, value):
        try:
            return Timezone(name=value).name
        except ValueError:
            raise serializers.ValidationError(f"Invalid timezone: {value}")


class UserSettingsSerializer(serializers.ModelSerializer):
    """Serializer for user settings."""
    timezone = TimezoneField()

    class Meta:
        model = UserSettings
        fields = [
            "timezone", "locale", "week_start_day",
            "date_format", "time_format", "datetime_format",
            "default_currency",
            "email_notifications", "push_notifications",
            "task_reminders", "deadline_reminders", "calendar_reminders",
            "budget_alerts", "goal_reminders", "habit_reminders",
            "ai_approval_requests",
            "default_task_duration", "show_completed_tasks",
            "auto_archive_completed", "auto_archive_days",
            "ai_enabled", "ai_model", "ai_temperature",
            "ai_max_tokens", "ai_auto_execute_read",
            "ai_auto_execute_controlled", "ai_require_approval_sensitive",
            "analytics_enabled", "crash_reporting", "data_sharing",
        ]
        read_only_fields = []


class TagSerializer(serializers.ModelSerializer):
    """Serializer for tags."""
    class Meta:
        model = Tag
        fields = ["id", "name", "color", "description", "created_at", "updated_at"]
        read_only_fields = ["id", "created_at", "updated_at"]


class TagCreateSerializer(TagSerializer):
    """Serializer for creating tags."""
    class Meta(TagSerializer.Meta):
        pass


class CategorySerializer(serializers.ModelSerializer):
    """Serializer for categories."""
    children = serializers.SerializerMethodField()
    full_path = serializers.SerializerMethodField()

    class Meta:
        model = Category
        fields = [
            "id", "parent", "name", "description", "color", "icon",
            "is_active", "sort_order", "children", "full_path",
            "created_at", "updated_at",
        ]
        read_only_fields = ["id", "created_at", "updated_at"]

    def get_children(self, obj):
        if hasattr(obj, "prefetched_children"):
            return CategorySerializer(obj.prefetched_children, many=True).data
        return CategorySerializer(obj.children.filter(is_active=True), many=True).data

    def get_full_path(self, obj):
        ancestors = obj.get_ancestors()
        path = [a.name for a in reversed(ancestors)] + [obj.name]
        return " > ".join(path)


class CategoryCreateSerializer(CategorySerializer):
    """Serializer for creating categories."""
    class Meta(CategorySerializer.Meta):
        pass


class CategoryTreeSerializer(serializers.ModelSerializer):
    """Serializer for category tree (nested)."""
    children = serializers.SerializerMethodField()

    class Meta:
        model = Category
        fields = ["id", "name", "color", "icon", "is_active", "children"]

    def get_children(self, obj):
        children = obj.children.filter(is_active=True).order_by("sort_order", "name")
        return CategoryTreeSerializer(children, many=True).data
