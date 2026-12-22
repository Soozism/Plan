"""Habits API serializers."""
from __future__ import annotations
from rest_framework import serializers
from datetime import time
from shared.domain.enums import HabitStatus
from modules.habits.domain.enums import (
    HabitFrequency,
    HabitScheduleType,
    HabitGoalType,
    CompletionStatus,
)

HABIT_STATUS_CHOICES = [(s.value, s.value.title()) for s in HabitStatus]


class HabitScheduleSerializer(serializers.Serializer):
    schedule_type = serializers.ChoiceField(choices=HabitScheduleType.choices())
    frequency = serializers.ChoiceField(choices=HabitFrequency.choices(), default=HabitFrequency.DAILY)
    interval = serializers.IntegerField(default=1)
    weekdays = serializers.ListField(child=serializers.IntegerField(min_value=0, max_value=6), default=list)
    month_days = serializers.ListField(child=serializers.IntegerField(min_value=1, max_value=31), default=list)
    rrule = serializers.CharField(max_length=500, required=False, allow_blank=True)
    reminder_time = serializers.TimeField(required=False, allow_null=True)


class HabitGoalSerializer(serializers.Serializer):
    goal_type = serializers.ChoiceField(choices=HabitGoalType.choices())
    target_value = serializers.IntegerField()
    target_date = serializers.DateField(required=False, allow_null=True)
    current_streak = serializers.IntegerField(default=0)
    longest_streak = serializers.IntegerField(default=0)
    total_completions = serializers.IntegerField(default=0)


class HabitStatisticsSerializer(serializers.Serializer):
    total_completions = serializers.IntegerField()
    total_scheduled = serializers.IntegerField()
    current_streak = serializers.IntegerField()
    longest_streak = serializers.IntegerField()
    completion_rate = serializers.DecimalField(max_digits=5, decimal_places=2)
    last_completed = serializers.DateField(allow_null=True)
    first_completed = serializers.DateField(allow_null=True)


class HabitCompletionSerializer(serializers.Serializer):
    id = serializers.UUIDField(read_only=True)
    habit_id = serializers.UUIDField(read_only=True)
    completion_date = serializers.DateField()
    status = serializers.ChoiceField(choices=CompletionStatus.choices())
    completed_at = serializers.DateTimeField(allow_null=True)
    notes = serializers.CharField(allow_blank=True)
    created_at = serializers.DateTimeField(read_only=True)
    updated_at = serializers.DateTimeField(read_only=True)


class HabitSerializer(serializers.Serializer):
    id = serializers.UUIDField(read_only=True)
    owner_id = serializers.UUIDField(read_only=True)
    title = serializers.CharField(max_length=500)
    description = serializers.CharField(required=False, allow_blank=True)
    status = serializers.ChoiceField(choices=HABIT_STATUS_CHOICES, read_only=True)
    schedule = HabitScheduleSerializer()
    goal = HabitGoalSerializer(required=False, allow_null=True)
    statistics = HabitStatisticsSerializer(read_only=True)
    start_date = serializers.DateField()
    end_date = serializers.DateField(required=False, allow_null=True)
    archived_at = serializers.DateTimeField(read_only=True)
    created_at = serializers.DateTimeField(read_only=True)
    updated_at = serializers.DateTimeField(read_only=True)


class CreateHabitSerializer(serializers.Serializer):
    title = serializers.CharField(max_length=500)
    description = serializers.CharField(required=False, allow_blank=True)
    schedule_type = serializers.ChoiceField(choices=HabitScheduleType.choices(), default=HabitScheduleType.DAILY)
    frequency = serializers.ChoiceField(choices=HabitFrequency.choices(), default=HabitFrequency.DAILY)
    interval = serializers.IntegerField(default=1)
    weekdays = serializers.ListField(child=serializers.IntegerField(min_value=0, max_value=6), default=list)
    month_days = serializers.ListField(child=serializers.IntegerField(min_value=1, max_value=31), default=list)
    rrule = serializers.CharField(max_length=500, required=False, allow_blank=True)
    reminder_time = serializers.TimeField(required=False, allow_null=True)
    goal_type = serializers.ChoiceField(choices=HabitGoalType.choices(), required=False, allow_null=True)
    goal_target_value = serializers.IntegerField(required=False, allow_null=True)
    goal_target_date = serializers.DateField(required=False, allow_null=True)
    start_date = serializers.DateField(required=False, allow_null=True)
    end_date = serializers.DateField(required=False, allow_null=True)


class UpdateHabitSerializer(serializers.Serializer):
    title = serializers.CharField(max_length=500, required=False)
    description = serializers.CharField(required=False, allow_blank=True)
    status = serializers.ChoiceField(choices=HABIT_STATUS_CHOICES, required=False)
    schedule_type = serializers.ChoiceField(choices=HabitScheduleType.choices(), required=False)
    frequency = serializers.ChoiceField(choices=HabitFrequency.choices(), required=False)
    interval = serializers.IntegerField(required=False)
    weekdays = serializers.ListField(child=serializers.IntegerField(min_value=0, max_value=6), required=False)
    month_days = serializers.ListField(child=serializers.IntegerField(min_value=1, max_value=31), required=False)
    rrule = serializers.CharField(max_length=500, required=False, allow_blank=True)
    reminder_time = serializers.TimeField(required=False, allow_null=True)
    goal_type = serializers.ChoiceField(choices=HabitGoalType.choices(), required=False)
    goal_target_value = serializers.IntegerField(required=False, allow_null=True)
    goal_target_date = serializers.DateField(required=False, allow_null=True)
    start_date = serializers.DateField(required=False, allow_null=True)
    end_date = serializers.DateField(required=False, allow_null=True)


class CompleteHabitSerializer(serializers.Serializer):
    completion_date = serializers.DateField(required=False, allow_null=True)
    notes = serializers.CharField(required=False, allow_blank=True)


class SkipHabitSerializer(serializers.Serializer):
    completion_date = serializers.DateField(required=False, allow_null=True)
    notes = serializers.CharField(required=False, allow_blank=True)


class HabitSummarySerializer(serializers.Serializer):
    habit = HabitSerializer()
    is_due_today = serializers.BooleanField()
    today_completion = HabitCompletionSerializer(allow_null=True)
    streak_info = serializers.DictField()


class HabitSummaryListSerializer(serializers.Serializer):
    owner_id = serializers.UUIDField(read_only=True)
    date = serializers.DateField()
    due_habits = HabitSummarySerializer(many=True)
    completed_today = serializers.IntegerField()
    total_due = serializers.IntegerField()
    completion_rate = serializers.DecimalField(max_digits=5, decimal_places=2)


class HabitsSummarySerializer(serializers.Serializer):
    """Aggregate summary across all of the owner's habits (summary action)."""

    owner_id = serializers.UUIDField(read_only=True)
    date = serializers.DateField()
    total_habits = serializers.IntegerField()
    active_habits = serializers.IntegerField()
    paused_habits = serializers.IntegerField()
    completed_habits = serializers.IntegerField()
    archived_habits = serializers.IntegerField()
    due_today = serializers.IntegerField()
    completed_today = serializers.IntegerField()
    skipped_today = serializers.IntegerField()
    today_completion_rate = serializers.DecimalField(max_digits=5, decimal_places=2)
    total_completions = serializers.IntegerField()
    total_scheduled = serializers.IntegerField()
    completion_rate = serializers.DecimalField(max_digits=5, decimal_places=2)
    max_current_streak = serializers.IntegerField()
    longest_streak = serializers.IntegerField()


class HabitStatisticsSerializer(serializers.Serializer):
    total_completions = serializers.IntegerField()
    total_scheduled = serializers.IntegerField()
    current_streak = serializers.IntegerField()
    longest_streak = serializers.IntegerField()
    completion_rate = serializers.DecimalField(max_digits=5, decimal_places=2)
    last_completed = serializers.DateField(allow_null=True)
    first_completed = serializers.DateField(allow_null=True)


class HabitStreakSerializer(serializers.Serializer):
    habit_id = serializers.UUIDField()
    habit_title = serializers.CharField()
    current_streak = serializers.IntegerField()
    longest_streak = serializers.IntegerField()
    last_completed = serializers.DateField(allow_null=True)