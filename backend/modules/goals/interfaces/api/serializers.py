"""Goals API serializers."""
from __future__ import annotations
from rest_framework import serializers
from decimal import Decimal
from modules.goals.domain.enums import GoalType, KeyResultType, MilestoneStatus


class GoalSerializer(serializers.Serializer):
    id = serializers.UUIDField(read_only=True)
    owner_id = serializers.UUIDField(read_only=True)
    title = serializers.CharField(max_length=500)
    description = serializers.CharField(required=False, allow_blank=True)
    goal_type = serializers.ChoiceField(choices=GoalType.choices())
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


class GoalDetailSerializer(GoalSerializer):
    key_results = serializers.ListField(child=serializers.DictField(), read_only=True)
    milestones = serializers.ListField(child=serializers.DictField(), read_only=True)
    progress = serializers.DictField(read_only=True)


class KeyResultSerializer(serializers.Serializer):
    id = serializers.UUIDField(read_only=True)
    owner_id = serializers.UUIDField(read_only=True)
    goal_id = serializers.UUIDField()
    title = serializers.CharField(max_length=500)
    description = serializers.CharField(required=False, allow_blank=True)
    key_result_type = serializers.ChoiceField(choices=KeyResultType.choices())
    initial_value = serializers.DecimalField(max_digits=20, decimal_places=2, default=Decimal("0"))
    current_value = serializers.DecimalField(max_digits=20, decimal_places=2, default=Decimal("0"))
    target_value = serializers.DecimalField(max_digits=20, decimal_places=2)
    unit = serializers.CharField(max_length=50, required=False, allow_blank=True)
    weight = serializers.IntegerField(default=1)
    created_at = serializers.DateTimeField(read_only=True)
    updated_at = serializers.DateTimeField(read_only=True)


class CreateKeyResultSerializer(serializers.Serializer):
    title = serializers.CharField(max_length=500)
    key_result_type = serializers.ChoiceField(choices=KeyResultType.choices())
    target_value = serializers.DecimalField(max_digits=20, decimal_places=2)
    initial_value = serializers.DecimalField(max_digits=20, decimal_places=2, default=Decimal("0"))
    unit = serializers.CharField(max_length=50, required=False, allow_blank=True)
    weight = serializers.IntegerField(default=1)
    description = serializers.CharField(required=False, allow_blank=True)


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
    status = serializers.ChoiceField(choices=MilestoneStatus.choices())
    due_date = serializers.DateField(required=False, allow_null=True)
    completed_at = serializers.DateTimeField(read_only=True)
    created_at = serializers.DateTimeField(read_only=True)
    updated_at = serializers.DateTimeField(read_only=True)


class CreateMilestoneSerializer(serializers.Serializer):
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
    progress = serializers.DictField()