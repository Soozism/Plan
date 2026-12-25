"""Projects infrastructure repositories."""
from __future__ import annotations
from datetime import datetime, date
from typing import Optional, List
import uuid
from django.db import models
from shared.database.repositories import BaseRepository
from modules.projects.infrastructure.models import Project, ProjectNode, Milestone


class ProjectRepository(BaseRepository):
    """Project repository."""

    model = Project

    def for_owner(self, owner, include_deleted: bool = False):
        qs = super().for_owner(owner, include_deleted)
        return qs

    def count_for_project(self, owner_id: uuid.UUID, project_id: uuid.UUID) -> int:
        """Node count for a project (kept for callers expecting a count)."""
        return ProjectNode.objects.filter(
            owner_id=owner_id, project_id=project_id, is_deleted=False
        ).count()


class ProjectNodeRepository(BaseRepository):
    """Project node repository."""

    model = ProjectNode

    def for_owner(self, owner, include_deleted: bool = False):
        qs = super().for_owner(owner, include_deleted)
        return qs.select_related("project", "parent")

    def get_for_project(self, owner_id: uuid.UUID, project_id: uuid.UUID) -> List[ProjectNode]:
        return list(self.for_owner(owner_id).filter(project_id=project_id))

    def get_children(self, owner_id: uuid.UUID, parent_id: uuid.UUID) -> List[ProjectNode]:
        return list(self.for_owner(owner_id).filter(parent_id=parent_id))

    def count_for_project(self, owner_id: uuid.UUID, project_id: uuid.UUID) -> int:
        return self.for_owner(owner_id).filter(project_id=project_id).count()


class MilestoneRepository(BaseRepository):
    """Milestone repository."""

    model = Milestone

    def for_owner(self, owner, include_deleted: bool = False):
        qs = super().for_owner(owner, include_deleted)
        return qs.select_related("project", "project_node")

    def get_for_project(self, owner_id: uuid.UUID, project_id: uuid.UUID) -> List[Milestone]:
        return list(self.for_owner(owner_id).filter(project_id=project_id))

    def count_for_project(self, owner_id: uuid.UUID, project_id: uuid.UUID) -> int:
        return self.for_owner(owner_id).filter(project_id=project_id).count()