"""Goals API serializers."""
from __future__ import annotations
from rest_framework import serializers
from decimal import Decimal
from modules.goals.domain.enums import GoalType, KeyResultType, MilestoneStatus


class EnumChoiceField(serializers.ChoiceField):
    """ChoiceField that also serializes DTO enum members as their value.

    Read views serialize application DTOs whose enum fields stay enum
    instances (``use_enum_values=False``), while model instances carry the
    raw string. Plain ChoiceField returns the enum object untouched, which
    is not JSON serializable.
    """

    def to_representation(self, value):
        return super().to_representation(getattr(value, "value", value))


class GoalProgressSerializer(serializers.Serializer):
    """Serializes GoalProgressDTO (and equivalent dicts)."""

    completed = serializers.IntegerField()
    total = serializers.IntegerField()
    percentage = serializers.DecimalField(max_digits=5, decimal_places=2)
    is_complete = serializers.BooleanField()


class GoalSerializer(serializers.Serializer):
    id = serializers.UUIDField(read_only=True)
    owner_id = serializers.UUIDField(read_only=True)
    title = serializers.CharField(max_length=500)
    description = serializers.CharField(required=False, allow_blank=True)
    goal_type = EnumChoiceField(choices=GoalType.choices())
    status = serializers.ChoiceField(choices=[
        ("not_started", "Not Started"),
        ("in_progress", "In Progress"),
        ("completed", "Completed"),
        ("on_hold", "On Hold"),
        ("cancelled", "Cancelled"),
    ], read_only=True)
    start_date = serializers.DateField(required=False, allow_null=True)
    target_date = serializers.DateField(required=False, allow_null=True)
    completed_at = serializers.DateTimeField(read_only=True)
    parent_goal_id = serializers.UUIDField(required=False, allow_null=True)
    project_id = serializers.UUIDField(required=False, allow_null=True)
    area = serializers.SerializerMethodField()
    area_id = serializers.SerializerMethodField()
    area_name = serializers.SerializerMethodField()
    area_color = serializers.SerializerMethodField()
    category = serializers.SerializerMethodField()
    category_id = serializers.SerializerMethodField()
    tags = serializers.SerializerMethodField()
    tag_ids = serializers.SerializerMethodField()
    rollup = serializers.SerializerMethodField()
    outcome = serializers.SerializerMethodField()
    score = serializers.SerializerMethodField()
    health = serializers.SerializerMethodField()
    strict = serializers.SerializerMethodField()
    people = serializers.SerializerMethodField()
    money = serializers.SerializerMethodField()
    horizon = serializers.SerializerMethodField()
    jalali_year = serializers.SerializerMethodField()
    jalali_quarter = serializers.SerializerMethodField()

    def get_horizon(self, obj):
        return getattr(obj, "horizon", "") or ""

    def get_jalali_year(self, obj):
        return getattr(obj, "jalali_year", None)

    def get_jalali_quarter(self, obj):
        return getattr(obj, "jalali_quarter", None)
    created_at = serializers.DateTimeField(read_only=True)

    def _phase2(self, obj):
        if hasattr(obj, "_meta"):
            from modules.relations.application.phase2 import (
                attached_money, goal_health, goal_progress,
                involvements, validate_goal_strict)
            return {
                "outcome": obj.outcome or "",
                "score": float(obj.score) if obj.score is not None
                else goal_progress(obj.owner, obj)["score"],
                "health": goal_health(obj.owner, obj),
                "strict": validate_goal_strict(obj.owner, obj),
                "people": involvements(obj.owner, "goal", obj.id),
                "money": attached_money(obj.owner, "goal", obj),
            }
        return {"outcome": getattr(obj, "outcome", "") or "",
                "score": getattr(obj, "score", None),
                "health": getattr(obj, "health", "") or "",
                "strict": getattr(obj, "strict", {}) or {},
                "people": getattr(obj, "people", []) or [],
                "money": getattr(obj, "money", {}) or {}}

    def get_outcome(self, obj): return self._phase2(obj)["outcome"]
    def get_score(self, obj): return self._phase2(obj)["score"]
    def get_health(self, obj): return self._phase2(obj)["health"]
    def get_strict(self, obj): return self._phase2(obj)["strict"]
    def get_people(self, obj): return self._phase2(obj)["people"]
    def get_money(self, obj): return self._phase2(obj)["money"]
    updated_at = serializers.DateTimeField(read_only=True)

    def _assignments(self, obj):
        if hasattr(obj, "_meta"):
            from modules.relations.application.assignments import (
                assignment_fields)
            return assignment_fields(obj)
        return {
            "area": str(obj.area_id) if obj.area_id else None,
            "area_id": str(obj.area_id) if obj.area_id else None,
            "area_name": getattr(obj, "area_name", None),
            "area_color": getattr(obj, "area_color", None),
            "category": str(obj.category_id) if obj.category_id else None,
            "category_id": str(obj.category_id) if obj.category_id else None,
            "tags": [str(t) for t in obj.tag_ids],
            "tag_ids": [str(t) for t in obj.tag_ids],
        }

    def get_area(self, obj): return self._assignments(obj)["area"]
    def get_area_id(self, obj): return self._assignments(obj)["area_id"]
    def get_area_name(self, obj): return self._assignments(obj)["area_name"]
    def get_area_color(self, obj): return self._assignments(obj)["area_color"]
    def get_category(self, obj): return self._assignments(obj)["category"]
    def get_category_id(self, obj): return self._assignments(obj)["category_id"]
    def get_tags(self, obj): return self._assignments(obj)["tags"]
    def get_tag_ids(self, obj): return self._assignments(obj)["tag_ids"]

    def get_rollup(self, obj):
        rollup = getattr(obj, "rollup", None)
        if rollup:
            return rollup
        if hasattr(obj, "_meta"):
            from modules.relations.application.rollups import goal_rollup
            return goal_rollup(obj.owner, obj)
        return {}


class _AssignmentInputMixin(serializers.Serializer):
    area = serializers.UUIDField(required=False, allow_null=True)
    area_id = serializers.UUIDField(required=False, allow_null=True)
    category = serializers.UUIDField(required=False, allow_null=True)
    category_id = serializers.UUIDField(required=False, allow_null=True)
    tags = serializers.ListField(child=serializers.UUIDField(),
                                 required=False, allow_null=True)
    tag_ids = serializers.ListField(child=serializers.UUIDField(),
                                    required=False, allow_null=True)

    def validate(self, attrs):
        for bare, canonical in (("area", "area_id"),
                                ("category", "category_id"),
                                ("tags", "tag_ids")):
            if bare in attrs:
                attrs.setdefault(canonical, attrs.pop(bare))
        return attrs


class CreateGoalSerializer(_AssignmentInputMixin):
    title = serializers.CharField(max_length=500)
    goal_type = serializers.ChoiceField(choices=GoalType.choices(), default=GoalType.LONG_TERM)

    def validate_goal_type(self, value):
        # The application layer expects the enum, not the raw string.
        return value if isinstance(value, GoalType) else GoalType(value)
    description = serializers.CharField(required=False, allow_blank=True)
    start_date = serializers.DateField(required=False, allow_null=True)
    target_date = serializers.DateField(required=False, allow_null=True)
    parent_goal_id = serializers.UUIDField(required=False, allow_null=True)
    project_id = serializers.UUIDField(required=False, allow_null=True)
    outcome = serializers.CharField(
        max_length=500, required=False, allow_blank=True, default="")
    score = serializers.DecimalField(
        max_digits=3, decimal_places=2, required=False, allow_null=True,
        min_value=Decimal("0"), max_value=Decimal("1"))
    health = serializers.ChoiceField(
        choices=["", "on_track", "at_risk", "off_track", "done"],
        required=False, default="")
    horizon = serializers.ChoiceField(
        choices=["", "life", "year", "quarter", "month"],
        required=False, default="")
    jalali_year = serializers.IntegerField(required=False, allow_null=True)
    jalali_quarter = serializers.IntegerField(
        required=False, allow_null=True, min_value=1, max_value=4)
    key_results = serializers.ListField(
        child=serializers.DictField(), required=False, allow_null=True)
    strict = serializers.BooleanField(required=False, default=False)


class UpdateGoalSerializer(_AssignmentInputMixin):
    title = serializers.CharField(max_length=500, required=False)
    description = serializers.CharField(required=False, allow_blank=True)
    goal_type = serializers.ChoiceField(choices=GoalType.choices(), required=False)
    start_date = serializers.DateField(required=False, allow_null=True)
    target_date = serializers.DateField(required=False, allow_null=True)
    parent_goal_id = serializers.UUIDField(required=False, allow_null=True)
    project_id = serializers.UUIDField(required=False, allow_null=True)
    outcome = serializers.CharField(
        max_length=500, required=False, allow_blank=True)
    score = serializers.DecimalField(
        max_digits=3, decimal_places=2, required=False, allow_null=True,
        min_value=Decimal("0"), max_value=Decimal("1"))
    health = serializers.ChoiceField(
        choices=["", "on_track", "at_risk", "off_track", "done"],
        required=False)
    horizon = serializers.ChoiceField(
        choices=["", "life", "year", "quarter", "month"],
        required=False, default="")
    jalali_year = serializers.IntegerField(required=False, allow_null=True)
    jalali_quarter = serializers.IntegerField(
        required=False, allow_null=True, min_value=1, max_value=4)
    strict = serializers.BooleanField(required=False, default=False)

    def validate_goal_type(self, value):
        return value if isinstance(value, GoalType) else GoalType(value)


class GoalDetailSerializer(GoalSerializer):
    key_results = serializers.ListField(child=serializers.DictField(), read_only=True)
    milestones = serializers.ListField(child=serializers.DictField(), read_only=True)
    progress = GoalProgressSerializer(read_only=True, allow_null=True)


class KeyResultSerializer(serializers.Serializer):
    id = serializers.UUIDField(read_only=True)
    owner_id = serializers.UUIDField(read_only=True)
    goal_id = serializers.UUIDField()
    title = serializers.CharField(max_length=500)
    description = serializers.CharField(required=False, allow_blank=True)
    key_result_type = EnumChoiceField(choices=KeyResultType.choices())
    initial_value = serializers.DecimalField(max_digits=20, decimal_places=2, default=Decimal("0"))
    current_value = serializers.DecimalField(max_digits=20, decimal_places=2, default=Decimal("0"))
    target_value = serializers.DecimalField(max_digits=20, decimal_places=2)
    unit = serializers.CharField(max_length=50, required=False, allow_blank=True)
    weight = serializers.IntegerField(default=1)
    source_type = serializers.SerializerMethodField()
    source_id = serializers.SerializerMethodField()
    computed_current = serializers.SerializerMethodField()
    progress = serializers.SerializerMethodField()
    progress_percent = serializers.SerializerMethodField()
    created_at = serializers.DateTimeField(read_only=True)
    updated_at = serializers.DateTimeField(read_only=True)

    def _kr(self, obj):
        if hasattr(obj, "_meta"):
            from modules.relations.application.phase2 import kr_payload
            return kr_payload(obj.owner, obj)
        return {"source_type": getattr(obj, "source_type", "manual"),
                "source_id": str(obj.source_id) if getattr(obj, "source_id", None) else None,
                "computed_current": str(getattr(obj, "computed_current", obj.current_value)),
                "progress": getattr(obj, "progress", 0.0),
                "progress_percent": getattr(obj, "progress_percent", 0.0)}

    def get_source_type(self, obj): return self._kr(obj)["source_type"]
    def get_source_id(self, obj): return self._kr(obj)["source_id"]
    def get_computed_current(self, obj): return self._kr(obj)["computed_current"]
    def get_progress(self, obj): return self._kr(obj)["progress"]
    def get_progress_percent(self, obj): return self._kr(obj)["progress_percent"]


class CreateKeyResultSerializer(serializers.Serializer):
    goal_id = serializers.UUIDField()
    title = serializers.CharField(max_length=500)
    key_result_type = serializers.ChoiceField(choices=KeyResultType.choices())
    target_value = serializers.DecimalField(max_digits=20, decimal_places=2)
    initial_value = serializers.DecimalField(max_digits=20, decimal_places=2, default=Decimal("0"))
    unit = serializers.CharField(max_length=50, required=False, allow_blank=True)
    weight = serializers.IntegerField(default=1)
    description = serializers.CharField(required=False, allow_blank=True)
    source_type = serializers.CharField(
        max_length=40, required=False, default="manual")
    source_id = serializers.UUIDField(required=False, allow_null=True)
    current_value = serializers.DecimalField(
        max_digits=20, decimal_places=2, required=False, allow_null=True)

    def validate_key_result_type(self, value):
        # The application layer expects the enum, not the raw string.
        return value if isinstance(value, KeyResultType) else KeyResultType(value)


class UpdateKeyResultSerializer(serializers.Serializer):
    title = serializers.CharField(max_length=500, required=False)
    description = serializers.CharField(required=False, allow_blank=True)
    target_value = serializers.DecimalField(max_digits=20, decimal_places=2, required=False)
    unit = serializers.CharField(max_length=50, required=False, allow_blank=True)
    weight = serializers.IntegerField(required=False)
    source_type = serializers.CharField(max_length=40, required=False)
    source_id = serializers.UUIDField(required=False, allow_null=True)


class UpdateKeyResultProgressSerializer(serializers.Serializer):
    current_value = serializers.DecimalField(max_digits=20, decimal_places=2)


class MilestoneSerializer(serializers.Serializer):
    id = serializers.UUIDField(read_only=True)
    owner_id = serializers.UUIDField(read_only=True)
    goal_id = serializers.UUIDField()
    title = serializers.CharField(max_length=500)
    description = serializers.CharField(required=False, allow_blank=True)
    status = EnumChoiceField(choices=MilestoneStatus.choices())
    due_date = serializers.DateField(required=False, allow_null=True)
    completed_at = serializers.DateTimeField(read_only=True)
    created_at = serializers.DateTimeField(read_only=True)
    updated_at = serializers.DateTimeField(read_only=True)


class CreateMilestoneSerializer(serializers.Serializer):
    goal_id = serializers.UUIDField()
    title = serializers.CharField(max_length=500)
    due_date = serializers.DateField(required=False, allow_null=True)
    description = serializers.CharField(required=False, allow_blank=True)


class UpdateMilestoneSerializer(serializers.Serializer):
    title = serializers.CharField(max_length=500, required=False)
    description = serializers.CharField(required=False, allow_blank=True)
    due_date = serializers.DateField(required=False, allow_null=True)


class GoalSummarySerializer(serializers.Serializer):
    goal = GoalSerializer()
    key_results = KeyResultSerializer(many=True)
    milestones = MilestoneSerializer(many=True)
    # GoalSummaryDTO.progress is a GoalProgressDTO, not a dict; DictField
    # crashed trying to iterate it.
    progress = GoalProgressSerializer()