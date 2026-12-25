"""Habits infrastructure repositories."""
from __future__ import annotations
from datetime import date, datetime
from typing import Optional, List
import uuid
from django.db import models
from django.db.models import Q
from django.utils import timezone
from shared.database.repositories import BaseRepository
from modules.habits.infrastructure.models import Habit, HabitCompletionRecord
from shared.domain.enums import HabitStatus


class HabitRepository(BaseRepository):
    """Habit repository."""

    model = Habit

    def for_owner(self, owner, include_deleted: bool = False):
        qs = super().for_owner(owner, include_deleted)
        return qs.select_related("owner")

    def get_by_id(self, habit_id: uuid.UUID, owner_id: uuid.UUID = None) -> Optional[Habit]:
        qs = self.model.objects.filter(is_deleted=False, id=habit_id)
        if owner_id:
            qs = qs.filter(owner_id=owner_id)
        return qs.first()

    def get_active_habits(self, owner_id: uuid.UUID) -> List[Habit]:
        return list(self.for_owner(owner_id).filter(status=HabitStatus.ACTIVE.value))

    def get_due_habits(self, owner_id: uuid.UUID, check_date: date = None) -> List[Habit]:
        """Get habits due on a specific date."""
        if check_date is None:
            check_date = date.today()

        habits = list(self.for_owner(owner_id).filter(
            status=HabitStatus.ACTIVE.value,
            start_date__lte=check_date,
        ).filter(
            models.Q(end_date__isnull=True) | models.Q(end_date__gte=check_date),
        ))

        # Filter by schedule
        due_habits = []
        for habit in habits:
            if habit.is_due_today(check_date):
                due_habits.append(habit)

        return due_habits

    def get_habits_with_streaks(self, owner_id: uuid.UUID) -> List[Habit]:
        return list(self.for_owner(owner_id).filter(current_streak__gt=0).order_by("-current_streak"))

    def get_by_schedule_type(self, owner_id: uuid.UUID, schedule_type: str) -> List[Habit]:
        return list(self.for_owner(owner_id).filter(schedule_type=schedule_type))


class HabitCompletionRepository(BaseRepository):
    """Habit completion record repository."""

    model = HabitCompletionRecord

    def for_owner(self, owner, include_deleted: bool = False):
        qs = super().for_owner(owner, include_deleted)
        return qs.select_related("habit")

    def get_by_id(self, completion_id: uuid.UUID, owner_id: uuid.UUID = None) -> Optional[HabitCompletionRecord]:
        qs = self.model.objects.filter(is_deleted=False, id=completion_id)
        if owner_id:
            qs = qs.filter(owner_id=owner_id)
        return qs.first()

    def get_for_habit(self, habit_id: uuid.UUID, owner_id: uuid.UUID = None) -> List[HabitCompletionRecord]:
        qs = self.model.objects.filter(habit_id=habit_id, is_deleted=False)
        if owner_id:
            qs = qs.filter(owner_id=owner_id)
        return list(qs.order_by("-completion_date"))

    def get_for_date(self, habit_id: uuid.UUID, completion_date: date, owner_id: uuid.UUID = None) -> Optional[HabitCompletionRecord]:
        qs = self.model.objects.filter(habit_id=habit_id, completion_date=completion_date, is_deleted=False)
        if owner_id:
            qs = qs.filter(owner_id=owner_id)
        return qs.first()

    def get_for_date_range(self, habit_id: uuid.UUID, start_date: date, end_date: date, owner_id: uuid.UUID = None) -> List[HabitCompletionRecord]:
        qs = self.model.objects.filter(
            habit_id=habit_id,
            is_deleted=False,
            completion_date__gte=start_date,
            completion_date__lte=end_date,
        )
        if owner_id:
            qs = qs.filter(owner_id=owner_id)
        return list(qs.order_by("-completion_date"))

    def get_completions_for_owner_in_range(self, owner_id: uuid.UUID, start_date: date, end_date: date) -> List[HabitCompletionRecord]:
        return list(self.for_owner(owner_id).filter(
            completion_date__gte=start_date,
            completion_date__lte=end_date,
        ).order_by("-completion_date"))

    def get_streak_info(self, habit_id: uuid.UUID, owner_id: uuid.UUID = None) -> dict:
        """Calculate streak info for a habit."""
        records = self.get_for_habit(habit_id, owner_id)
        completed_dates = [
            r.completion_date for r in records
            if r.status == "completed"
        ]
        completed_dates.sort(reverse=True)

        current_streak = 0
        longest_streak = 0
        temp_streak = 0

        if not completed_dates:
            return {"current_streak": 0, "longest_streak": 0}

        today = date.today()
        yesterday = today - timezone.timedelta(days=1)

        # Check if completed today or yesterday (for ongoing streak)
        if completed_dates[0] in (today, yesterday):
            temp_streak = 1
            for i in range(1, len(completed_dates)):
                expected_date = completed_dates[i-1] - timezone.timedelta(days=1)
                if completed_dates[i] == expected_date:
                    temp_streak += 1
                else:
                    break
            current_streak = temp_streak

        # Calculate longest streak
        temp_streak = 1
        for i in range(1, len(completed_dates)):
            expected_date = completed_dates[i-1] - timezone.timedelta(days=1)
            if completed_dates[i] == expected_date:
                temp_streak += 1
                longest_streak = max(longest_streak, temp_streak)
            else:
                temp_streak = 1
        longest_streak = max(longest_streak, temp_streak)

        return {
            "current_streak": current_streak,
            "longest_streak": longest_streak,
        }