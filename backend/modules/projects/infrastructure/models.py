"""Projects infrastructure models."""
import uuid
from django.conf import settings
from django.db import models
from django.utils import timezone

from shared.database.models import BaseModel


class Project(BaseModel):
    """Project model."""

    class Status(models.TextChoices):
        IDEA = "idea", "Idea"
        RESEARCH = "research", "Research"
        PLANNING = "planning", "Planning"
        IN_PROGRESS = "in_progress", "In Progress"
        TESTING = "testing", "Testing"
        COMPLETED = "completed", "Completed"
        ON_HOLD = "on_hold", "On Hold"
        CANCELLED = "cancelled", "Cancelled"

    class Priority(models.TextChoices):
        LOW = "low", "Low"
        MEDIUM = "medium", "Medium"
        HIGH = "high", "High"
        URGENT = "urgent", "Urgent"

    name = models.CharField(max_length=500)
    description = models.TextField(blank=True)
    status = models.CharField(
        max_length=20,
        choices=Status.choices,
        default=Status.IDEA,
    )
    priority = models.CharField(
        max_length=10,
        choices=Priority.choices,
        default=Priority.MEDIUM,
    )
    start_date = models.DateTimeField(null=True, blank=True)
    target_date = models.DateTimeField(null=True, blank=True)
    completed_at = models.DateTimeField(null=True, blank=True)
    budget = models.DecimalField(max_digits=20, decimal_places=2, null=True, blank=True)
    budget_currency = models.CharField(max_length=3, default="USD")
    color = models.CharField(max_length=7, default="#6366f1")
    icon = models.CharField(max_length=50, blank=True)
    workflow_stages = models.JSONField(default=list, blank=True)

    class Meta:
        db_table = "projects_projects"
        ordering = ["-created_at"]
        indexes = [
            models.Index(fields=["owner", "status"]),
            models.Index(fields=["owner", "target_date"]),
        ]

    def __str__(self):
        return self.name

    @property
    def title(self) -> str:
        """API/DTO alias for ``name`` (the frontend contract uses ``title``)."""
        return self.name

    @title.setter
    def title(self, value: str) -> None:
        self.name = value

    def complete(self) -> None:
        """Mark project as completed."""
        if self.status == "completed":
            raise ValueError("Project is already completed")
        if self.status == "cancelled":
            raise ValueError("Cannot complete a cancelled project")

        self.status = "completed"
        self.completed_at = timezone.now()
        self.save(update_fields=["status", "completed_at", "updated_at"])

    def cancel(self) -> None:
        """Cancel the project."""
        if self.status == "completed":
            raise ValueError("Cannot cancel a completed project")
        if self.status == "cancelled":
            raise ValueError("Project is already cancelled")

        self.status = "cancelled"
        self.save(update_fields=["status", "updated_at"])

    def add_node(self, node_id: uuid.UUID) -> None:
        """Add a node to this project."""
        # This is a no-op in the model since the relationship is via FK
        pass

    def remove_node(self, node_id: uuid.UUID) -> None:
        """Remove a node from this project."""
        pass


class ProjectNode(BaseModel):
    """Project node model for hierarchical structure."""

    project = models.ForeignKey(
        Project,
        on_delete=models.CASCADE,
        related_name="nodes",
    )
    parent = models.ForeignKey(
        "self",
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name="children",
    )
    name = models.CharField(max_length=500)
    description = models.TextField(blank=True)
    color = models.CharField(max_length=7, default="#6366f1")
    icon = models.CharField(max_length=50, blank=True)
    is_active = models.BooleanField(default=True)
    sort_order = models.IntegerField(default=0)
    workflow_stage = models.CharField(max_length=50, default="backlog")

    class Meta:
        db_table = "projects_project_nodes"
        ordering = ["sort_order", "name"]
        indexes = [
            models.Index(fields=["owner", "project"]),
            models.Index(fields=["owner", "parent"]),
        ]

    def __str__(self):
        return f"{self.name} ({self.project.name})"


class Milestone(BaseModel):
    """Milestone model."""

    class Status(models.TextChoices):
        NOT_STARTED = "not_started", "Not Started"
        IN_PROGRESS = "in_progress", "In Progress"
        COMPLETED = "completed", "Completed"
        OVERDUE = "overdue", "Overdue"
        CANCELLED = "cancelled", "Cancelled"

    project = models.ForeignKey(
        Project,
        on_delete=models.CASCADE,
        related_name="milestones",
    )
    project_node = models.ForeignKey(
        ProjectNode,
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name="milestones",
    )
    title = models.CharField(max_length=500)
    description = models.TextField(blank=True)
    status = models.CharField(
        max_length=20,
        choices=Status.choices,
        default=Status.NOT_STARTED,
    )
    due_date = models.DateTimeField(null=True, blank=True)
    completed_at = models.DateTimeField(null=True, blank=True)

    class Meta:
        db_table = "projects_milestones"
        ordering = ["due_date"]
        indexes = [
            models.Index(fields=["owner", "project"]),
            models.Index(fields=["owner", "project_node"]),
            models.Index(fields=["owner", "due_date"]),
        ]

    def __str__(self):
        return f"{self.title} ({self.project.name})"

    @property
    def is_overdue(self) -> bool:
        if self.due_date and self.status not in ("completed", "cancelled"):
            from django.utils import timezone
            return timezone.now() > self.due_date
        return False

    def complete(self) -> None:
        """Mark milestone as completed."""
        if self.status == "completed":
            return
        self.status = "completed"
        self.completed_at = timezone.now()
        self.save(update_fields=["status", "completed_at", "updated_at"])

    def cancel(self) -> None:
        """Cancel the milestone."""
        self.status = "cancelled"
        self.save(update_fields=["status", "updated_at"])