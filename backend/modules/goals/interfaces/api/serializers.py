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
    created_at = serializers.DateTimeField(read_only=True)
    updated_at = serializers.DateTimeField(read_only=True)


class CreateGoalSerializer(serializers.Serializer):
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


class UpdateGoalSerializer(serializers.Serializer):
    title = serializers.CharField(max_length=500, required=False)
    description = serializers.CharField(required=False, allow_blank=True)
    goal_type = serializers.ChoiceField(choices=GoalType.choices(), required=False)
    start_date = serializers.DateField(required=False, allow_null=True)
    target_date = serializers.DateField(required=False, allow_null=True)
    parent_goal_id = serializers.UUIDField(required=False, allow_null=True)
    project_id = serializers.UUIDField(required=False, allow_null=True)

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
    created_at = serializers.DateTimeField(read_only=True)
    updated_at = serializers.DateTimeField(read_only=True)


class CreateKeyResultSerializer(serializers.Serializer):
    goal_id = serializers.UUIDField()
    title = serializers.CharField(max_length=500)
    key_result_type = serializers.ChoiceField(choices=KeyResultType.choices())
    target_value = serializers.DecimalField(max_digits=20, decimal_places=2)
    initial_value = serializers.DecimalField(max_digits=20, decimal_places=2, default=Decimal("0"))
    unit = serializers.CharField(max_length=50, required=False, allow_blank=True)
    weight = serializers.IntegerField(default=1)
    description = serializers.CharField(required=False, allow_blank=True)

    def validate_key_result_type(self, value):
        # The application layer expects the enum, not the raw string.
        return value if isinstance(value, KeyResultType) else KeyResultType(value)


class UpdateKeyResultSerializer(serializers.Serializer):
    title = serializers.CharField(max_length=500, required=False)
    description = serializers.CharField(required=False, allow_blank=True)
    target_value = serializers.DecimalField(max_digits=20, decimal_places=2, required=False)
    unit = serializers.CharField(max_length=50, required=False, allow_blank=True)
    weight = serializers.IntegerField(required=False)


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