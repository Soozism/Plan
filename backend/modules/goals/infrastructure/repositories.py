"""Goals infrastructure repositories."""
from __future__ import annotations
from datetime import date
from typing import Optional, List
import uuid
from django.db import models
from django.db.models import Q
from django.utils import timezone
from shared.database.repositories import BaseRepository
from modules.goals.infrastructure.models import Goal, KeyResult, Milestone


class GoalRepository(BaseRepository):
    """Goal repository."""

    model = Goal

    def for_owner(self, owner, include_deleted: bool = False):
        qs = super().for_owner(owner, include_deleted)
        return qs.select_related("parent_goal")

    def get_by_id(self, goal_id: uuid.UUID, owner_id: uuid.UUID = None) -> Optional[Goal]:
        qs = self.model.objects.filter(is_deleted=False, id=goal_id)
        if owner_id:
            qs = qs.filter(owner_id=owner_id)
        return qs.first()

    def get_root_goals(self, owner_id: uuid.UUID) -> List[Goal]:
        return list(self.for_owner(owner_id).filter(parent_goal__isnull=True))

    def get_sub_goals(self, parent_goal_id: uuid.UUID) -> List[Goal]:
        return list(self.model.objects.filter(parent_goal_id=parent_goal_id, is_deleted=False))

    def get_by_project(self, owner_id: uuid.UUID, project_id: uuid.UUID) -> List[Goal]:
        return list(self.for_owner(owner_id).filter(project_id=project_id))

    def get_active_goals(self, owner_id: uuid.UUID) -> List[Goal]:
        return list(self.for_owner(owner_id).filter(status__in=["not_started", "in_progress"]))

    def get_overdue_goals(self, owner_id: uuid.UUID) -> List[Goal]:
        today = timezone.now().date()
        return list(
            self.for_owner(owner_id).filter(
                target_date__lt=today,
                status__in=["not_started", "in_progress"],
            )
        )


class KeyResultRepository(BaseRepository):
    """Key Result repository."""

    model = KeyResult

    def for_owner(self, owner, include_deleted: bool = False):
        qs = super().for_owner(owner, include_deleted)
        return qs.select_related("goal")

    def get_by_id(self, kr_id: uuid.UUID, owner_id: uuid.UUID = None) -> Optional[KeyResult]:
        qs = self.model.objects.filter(is_deleted=False, id=kr_id)
        if owner_id:
            qs = qs.filter(owner_id=owner_id)
        return qs.first()

    def get_for_goal(self, goal_id: uuid.UUID) -> List[KeyResult]:
        return list(self.model.objects.filter(goal_id=goal_id, is_deleted=False).order_by("created_at"))


class MilestoneRepository(BaseRepository):
    """Milestone repository."""

    model = Milestone

    def for_owner(self, owner, include_deleted: bool = False):
        qs = super().for_owner(owner, include_deleted)
        return qs.select_related("goal")

    def get_by_id(self, milestone_id: uuid.UUID, owner_id: uuid.UUID = None) -> Optional[Milestone]:
        qs = self.model.objects.filter(is_deleted=False, id=milestone_id)
        if owner_id:
            qs = qs.filter(owner_id=owner_id)
        return qs.first()

    def get_for_goal(self, goal_id: uuid.UUID) -> List[Milestone]:
        return list(self.model.objects.filter(goal_id=goal_id, is_deleted=False).order_by("due_date"))

    def get_upcoming(self, owner_id: uuid.UUID, days: int = 30) -> List[Milestone]:
        today = timezone.now().date()
        future = today + timezone.timedelta(days=days)
        return list(
            self.for_owner(owner_id).filter(
                due_date__gte=today,
                due_date__lte=future,
                status__in=["pending", "overdue"],
            ).order_by("due_date")
        )

    def get_overdue(self, owner_id: uuid.UUID) -> List[Milestone]:
        today = timezone.now().date()
        return list(
            self.for_owner(owner_id).filter(
                due_date__lt=today,
                status__in=["pending", "overdue"],
            ).order_by("due_date")
        )