"""Goals infrastructure models."""
import uuid
from decimal import Decimal
from django.db import models
from django.conf import settings
from django.utils import timezone
from shared.database.models import BaseModel, TaggedModel, CategorizedModel
from modules.goals.domain.enums import GoalType, KeyResultType, MilestoneStatus


class Goal(BaseModel, TaggedModel, CategorizedModel):
    """Goal model."""

    class Status(models.TextChoices):
        NOT_STARTED = "not_started", "Not Started"
        IN_PROGRESS = "in_progress", "In Progress"
        COMPLETED = "completed", "Completed"
        ON_HOLD = "on_hold", "On Hold"
        CANCELLED = "cancelled", "Cancelled"

    owner = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name="goals",
    )
    title = models.CharField(max_length=500)
    description = models.TextField(blank=True)
    goal_type = models.CharField(
        max_length=20,
        choices=GoalType.choices(),
        default=GoalType.LONG_TERM.value,
    )
    status = models.CharField(
        max_length=20,
        choices=Status.choices,
        default=Status.NOT_STARTED,
    )
    start_date = models.DateField(null=True, blank=True)
    target_date = models.DateField(null=True, blank=True)
    completed_at = models.DateTimeField(null=True, blank=True)
    parent_goal = models.ForeignKey(
        "self",
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name="sub_goals",
    )
    project_id = models.UUIDField(null=True, blank=True)

    class Meta:
        db_table = "goals_goals"
        ordering = ["-created_at"]
        indexes = [
            models.Index(fields=["owner", "status"]),
            models.Index(fields=["owner", "goal_type"]),
            models.Index(fields=["owner", "target_date"]),
            models.Index(fields=["parent_goal"]),
            models.Index(fields=["project_id"]),
        ]

    def __str__(self):
        return self.title

    def start(self) -> None:
        if self.status != self.Status.NOT_STARTED:
            raise ValueError(f"Cannot start goal with status {self.status}")
        self.status = self.Status.IN_PROGRESS
        if not self.start_date:
            self.start_date = timezone.now().date()
        self.save(update_fields=["status", "start_date", "updated_at"])

    def complete(self) -> None:
        if self.status in (self.Status.COMPLETED, self.Status.CANCELLED):
            raise ValueError(f"Cannot complete goal with status {self.status}")
        self.status = self.Status.COMPLETED
        self.completed_at = timezone.now()
        self.save(update_fields=["status", "completed_at", "updated_at"])

    def pause(self) -> None:
        if self.status != self.Status.IN_PROGRESS:
            raise ValueError(f"Cannot pause goal with status {self.status}")
        self.status = self.Status.ON_HOLD
        self.save(update_fields=["status", "updated_at"])

    def cancel(self) -> None:
        if self.status in (self.Status.COMPLETED, self.Status.CANCELLED):
            raise ValueError(f"Cannot cancel goal with status {self.status}")
        self.status = self.Status.CANCELLED
        self.save(update_fields=["status", "updated_at"])

    def calculate_progress(self) -> dict:
        total = self.key_results.count()
        completed = self.key_results.filter(
            key_result_type=KeyResultType.BOOLEAN.value, current_value__gt=0
        ).count() + self.key_results.exclude(key_result_type=KeyResultType.BOOLEAN.value).filter(
            current_value__gte=models.F("target_value")
        ).count()
        percentage = (Decimal(str(completed)) / Decimal(str(total)) * Decimal("100")).quantize(Decimal("0.01")) if total > 0 else Decimal("0")
        return {
            "completed": completed,
            "total": total,
            "percentage": percentage,
            "is_complete": percentage >= 100,
        }

    def update_from_key_results(self) -> None:
        progress = self.calculate_progress()
        if progress["is_complete"] and self.status != self.Status.COMPLETED:
            self.complete()


class KeyResult(BaseModel):
    """Key Result model."""

    owner = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name="key_results",
    )
    goal = models.ForeignKey(
        Goal,
        on_delete=models.CASCADE,
        related_name="key_results",
    )
    title = models.CharField(max_length=500)
    description = models.TextField(blank=True)
    key_result_type = models.CharField(
        max_length=20,
        choices=KeyResultType.choices(),
        default=KeyResultType.NUMBER.value,
    )
    initial_value = models.DecimalField(max_digits=20, decimal_places=2, default=Decimal("0"))
    current_value = models.DecimalField(max_digits=20, decimal_places=2, default=Decimal("0"))
    target_value = models.DecimalField(max_digits=20, decimal_places=2)
    unit = models.CharField(max_length=50, blank=True)
    weight = models.IntegerField(default=1)

    class Meta:
        db_table = "goals_key_results"
        ordering = ["-created_at"]
        indexes = [
            models.Index(fields=["owner", "goal"]),
        ]

    def __str__(self):
        return f"{self.title} ({self.goal.title})"

    def calculate_progress(self) -> dict:
        if self.target_value == self.initial_value:
            percentage = Decimal("100") if self.current_value >= self.target_value else Decimal("0")
        else:
            progress = (self.current_value - self.initial_value) / (self.target_value - self.initial_value) * Decimal("100")
            percentage = progress.quantize(Decimal("0.01"))

        if self.key_result_type == KeyResultType.BOOLEAN.value:
            achieved = self.current_value > 0
        else:
            achieved = self.current_value >= self.target_value

        return {
            "percentage": percentage,
            "achieved": achieved,
            "current_value": self.current_value,
            "target_value": self.target_value,
        }

    def update_progress(self, value: Decimal) -> None:
        self.current_value = value
        self.save(update_fields=["current_value", "updated_at"])


class Milestone(BaseModel):
    """Milestone model."""

    owner = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name="milestones",
    )
    goal = models.ForeignKey(
        Goal,
        on_delete=models.CASCADE,
        related_name="milestones",
    )
    title = models.CharField(max_length=500)
    description = models.TextField(blank=True)
    status = models.CharField(
        max_length=20,
        choices=MilestoneStatus.choices(),
        default=MilestoneStatus.PENDING.value,
    )
    due_date = models.DateField(null=True, blank=True)
    completed_at = models.DateTimeField(null=True, blank=True)

    class Meta:
        db_table = "goals_milestones"
        ordering = ["due_date", "created_at"]
        indexes = [
            models.Index(fields=["owner", "goal", "status"]),
            models.Index(fields=["owner", "due_date"]),
        ]

    def __str__(self):
        return f"{self.title} ({self.goal.title})"

    def complete(self) -> None:
        if self.status == MilestoneStatus.COMPLETED.value:
            return
        self.status = MilestoneStatus.COMPLETED.value
        self.completed_at = timezone.now()
        self.save(update_fields=["status", "completed_at", "updated_at"])

    def update_status(self) -> None:
        if self.due_date:
            today = timezone.now().date()
            if self.due_date < today and self.status == MilestoneStatus.PENDING.value:
                self.status = MilestoneStatus.OVERDUE.value
                self.save(update_fields=["status", "updated_at"])
            elif self.due_date >= today and self.status == MilestoneStatus.OVERDUE.value:
                self.status = MilestoneStatus.PENDING.value
                self.save(update_fields=["status", "updated_at"])

    @property
    def is_overdue(self) -> bool:
        if self.due_date and self.status != MilestoneStatus.COMPLETED.value:
            return timezone.now().date() > self.due_date
        return False