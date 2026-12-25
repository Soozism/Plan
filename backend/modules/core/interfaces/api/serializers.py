"""
Core API serializers.
"""
from decimal import Decimal

from rest_framework import serializers
from modules.core.infrastructure.models import (
    Area, DailySummary, SavedView, UserSettings, Tag, Category,
)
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
    week_start_day = serializers.IntegerField(min_value=0, max_value=6)
    default_task_duration = serializers.IntegerField(min_value=1)
    auto_archive_days = serializers.IntegerField(min_value=0)
    ai_temperature = serializers.DecimalField(
        max_digits=3, decimal_places=2,
        min_value=Decimal("0"), max_value=Decimal("2"),
    )
    ai_max_tokens = serializers.IntegerField(min_value=1)

    def to_representation(self, instance):
        data = super().to_representation(instance)
        # Phase-2 defaults materialize on read for pre-existing rows.
        if not data.get("work_days"):
            data["work_days"] = [5, 6, 0, 1, 2]  # Sat-Wed
        if not data.get("scheduling_windows"):
            data["scheduling_windows"] = {
                "work": {"days": data["work_days"],
                         "start": str(data.get("work_start") or "09:00:00")[:5],
                         "end": str(data.get("work_end") or "18:00:00")[:5]},
                "awake": {"days": [0, 1, 2, 3, 4, 5, 6],
                          "start": str(data.get("awake_start") or "08:00:00")[:5],
                          "end": str(data.get("awake_end") or "01:00:00")[:5]},
            }
        return data

    def validate_default_currency(self, value):
        value = (value or "").strip().upper()
        if len(value) != 3 or not value.isalpha():
            raise serializers.ValidationError(
                "Currency must be a 3-letter code (e.g. IRR, USD)."
            )
        return value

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
            "habit_active_cap", "work_days", "work_start", "work_end",
            "awake_start", "awake_end", "scheduling_windows",
            "daily_capacity_minutes", "weekly_capacity_minutes",
            "capacity_by_weekday",
            "estimate_auto_pad_enabled", "quiet_hours_enabled",
            "quiet_start", "quiet_end", "morning_digest_enabled",
            "morning_digest_time", "plan_adherence_enabled", "dock_config",
        ]
        read_only_fields = []


class AreaSerializer(serializers.ModelSerializer):
    """Life area with entity counts + rollup (features 1 and 8).

    ``order``/``is_archived`` are writable aliases of
    ``sort_order``/``archived`` (both spellings emitted on read).
    """
    counts = serializers.SerializerMethodField()
    rollup = serializers.SerializerMethodField()
    order = serializers.IntegerField(source="sort_order", required=False)
    is_archived = serializers.BooleanField(source="archived", required=False)

    class Meta:
        model = Area
        fields = ["id", "name", "description", "color", "icon", "sort_order", "order",
                  "archived", "is_archived",
                  "counts", "rollup", "created_at", "updated_at"]
        read_only_fields = ["id", "counts", "rollup", "created_at", "updated_at"]

    def _rollup_data(self, obj):
        if not hasattr(obj, "_area_rollup_cache"):
            from modules.relations.application.rollups import area_rollup
            obj._area_rollup_cache = area_rollup(obj.owner, obj)
        return obj._area_rollup_cache

    def get_counts(self, obj):
        return self._rollup_data(obj)["counts"]

    def get_rollup(self, obj):
        return self._rollup_data(obj)["rollup"]

    def validate_name(self, value):
        request = self.context.get("request")
        if request is not None and getattr(request, "user", None) is not None:
            qs = Area.objects.for_owner(request.user).filter(name=value)
            if self.instance is not None:
                qs = qs.exclude(pk=self.instance.pk)
            if qs.exists():
                raise serializers.ValidationError(
                    "An area with this name already exists.")
        return value


class TagSerializer(serializers.ModelSerializer):
    """Serializer for tags (canonical unified tag)."""
    entity_count = serializers.SerializerMethodField()

    def get_entity_count(self, obj):
        from modules.relations.application.rollups import tag_entities
        return sum(len(v) for v in tag_entities(obj.owner, obj).values())

    class Meta:
        model = Tag
        fields = ["id", "name", "color", "description", "kind",
                  "entity_count", "created_at", "updated_at"]
        read_only_fields = ["id", "created_at", "updated_at"]

    def validate_name(self, value):
        # Duplicate active tag names are a 400, not a unique-constraint 500.
        # (Re-creating a soft-deleted tag restores it; see TagViewSet.create.)
        request = self.context.get("request")
        if request is not None and getattr(request, "user", None) is not None:
            qs = Tag.objects.for_owner(request.user).filter(name=value)
            if self.instance is not None:
                qs = qs.exclude(pk=self.instance.pk)
            if qs.exists():
                raise serializers.ValidationError(
                    "A tag with this name already exists."
                )
        return value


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
        # Cycle guard: never recurse into an ancestor again.
        seen = self.context.get("_category_seen", frozenset())
        if obj.pk in seen:
            return []
        context = {**self.context, "_category_seen": seen | {obj.pk}}
        if hasattr(obj, "prefetched_children"):
            children = [
                c for c in obj.prefetched_children if not getattr(c, "is_deleted", False)
            ]
            return CategorySerializer(children, many=True, context=context).data
        children = obj.children.filter(is_active=True, is_deleted=False)
        return CategorySerializer(children, many=True, context=context).data

    def get_full_path(self, obj):
        ancestors = obj.get_ancestors()
        path = [a.name for a in reversed(ancestors)] + [obj.name]
        return " > ".join(path)


class CategoryCreateSerializer(CategorySerializer):
    """Serializer for creating categories."""
    class Meta(CategorySerializer.Meta):
        pass

    def __init__(self, *args, **kwargs):
        super().__init__(*args, **kwargs)
        # Parent must belong to the requesting user (owner isolation);
        # the default related field would accept any user's category.
        request = self.context.get("request")
        if request is not None and getattr(request, "user", None) is not None:
            self.fields["parent"].queryset = Category.objects.for_owner(request.user)

    def validate(self, attrs):
        attrs = super().validate(attrs)
        request = self.context.get("request")
        owner = getattr(request, "user", None) if request is not None else None
        parent = attrs.get("parent", getattr(self.instance, "parent", None))
        name = attrs.get("name", getattr(self.instance, "name", None))

        # Cycle prevention: a category cannot be its own ancestor.
        if self.instance is not None and parent is not None:
            if parent.pk == self.instance.pk or self.instance in parent.get_ancestors():
                raise serializers.ValidationError(
                    {"parent": "Cannot move a category under itself or its descendant."}
                )

        # Duplicate active name under the same parent is a 400, not a
        # unique-constraint 500. (Parent=None duplicates are not caught by
        # the DB constraint because NULLs compare distinct.)
        if owner is not None and name and (
            self.instance is None or "name" in attrs or "parent" in attrs
        ):
            qs = Category.objects.for_owner(owner).filter(name=name)
            qs = qs.filter(parent=parent) if parent is not None else qs.filter(parent__isnull=True)
            if self.instance is not None:
                qs = qs.exclude(pk=self.instance.pk)
            if qs.exists():
                raise serializers.ValidationError(
                    {"name": "A category with this name already exists here."}
                )
        return attrs


class CategoryTreeSerializer(serializers.ModelSerializer):
    """Serializer for category tree (nested)."""
    children = serializers.SerializerMethodField()

    class Meta:
        model = Category
        fields = ["id", "name", "color", "icon", "is_active", "children"]

    def get_children(self, obj):
        seen = self.context.get("_category_seen", frozenset())
        if obj.pk in seen:
            return []
        context = {**self.context, "_category_seen": seen | {obj.pk}}
        children = obj.children.filter(
            is_active=True, is_deleted=False
        ).order_by("sort_order", "name")
        return CategoryTreeSerializer(children, many=True, context=context).data


class SavedViewSerializer(serializers.ModelSerializer):
    """SavedView contract: {module,name,filter_json,sort,layout,group_by}."""
    sort = serializers.SerializerMethodField()

    class Meta:
        model = SavedView
        fields = ["id", "module", "name", "filter_json", "sort", "layout",
                  "group_by", "is_default", "sort_order",
                  "created_at", "updated_at"]
        read_only_fields = ["id", "created_at", "updated_at"]

    def get_sort(self, obj):
        return obj.sort or ""


class SavedViewWriteSerializer(serializers.ModelSerializer):
    sort = serializers.CharField(required=False, allow_blank=True, default="")
    filter_json = serializers.JSONField(required=False, default=dict)
    group_by = serializers.CharField(
        required=False, allow_blank=True, default="")
    layout = serializers.ChoiceField(
        choices=[c[0] for c in SavedView.Layout.choices],
        required=False, default="list")

    class Meta:
        model = SavedView
        fields = ["module", "name", "filter_json", "sort", "layout",
                  "group_by", "is_default", "sort_order"]

    def to_internal_value(self, data):
        data = dict(data) if hasattr(data, "items") else data
        if isinstance(data, dict):
            # Accept aliases: filter/filters, sort as list.
            if "filter_json" not in data:
                for alias in ("filter", "filters"):
                    if alias in data:
                        data["filter_json"] = data.pop(alias)
            if isinstance(data.get("sort"), list):
                data["sort"] = ",".join(str(s) for s in data["sort"])
            if isinstance(data.get("filter_json"), str):
                import json
                try:
                    data["filter_json"] = json.loads(data["filter_json"])
                except ValueError:
                    raise serializers.ValidationError(
                        {"filter_json": "must be a JSON object"})
        return super().to_internal_value(data)

    def validate_filter_json(self, value):
        if value is None:
            return {}
        if not isinstance(value, dict):
            raise serializers.ValidationError("must be a JSON object")
        return value

    def validate_module(self, value):
        return str(value).strip().lower()


class DailySummarySerializer(serializers.ModelSerializer):
    jalali = serializers.SerializerMethodField()
    habit_score = serializers.FloatField(read_only=True)
    spent_irr = serializers.DecimalField(
        max_digits=20, decimal_places=2, read_only=True)
    income_irr = serializers.DecimalField(
        max_digits=20, decimal_places=2, read_only=True)

    class Meta:
        model = DailySummary
        fields = ["id", "date", "jalali", "jalali_label", "jalali_year",
                  "jalali_month", "jalali_day", "tasks_completed",
                  "tasks_created", "focus_minutes", "habit_completions",
                  "habit_scheduled", "habit_score", "spent_irr",
                  "income_irr", "people_touched", "energy", "metrics",
                  "created_at", "updated_at"]
        read_only_fields = fields

    def get_jalali(self, obj):
        return {"year": obj.jalali_year, "month": obj.jalali_month,
                "day": obj.jalali_day, "label": obj.jalali_label}
