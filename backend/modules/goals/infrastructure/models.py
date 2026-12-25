"""Goals infrastructure models."""
import uuid
from decimal import Decimal
from django.db import models
from django.conf import settings
from django.utils import timezone
from shared.database.models import BaseModel
from modules.goals.domain.enums import GoalType, KeyResultType, MilestoneStatus


class Goal(BaseModel):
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
    # Phase 2 (40): strict form fields. ``outcome`` is the outcome
    # sentence, ``score`` the 0..1 self-score (0.7 = good), ``health``
    # the kanban column when set manually (else computed).
    outcome = models.CharField(max_length=500, blank=True)
    score = models.DecimalField(
        max_digits=3, decimal_places=2, null=True, blank=True)
    health = models.CharField(max_length=20, blank=True, choices=[
        ("on_track", "On track"), ("at_risk", "At risk"),
        ("off_track", "Off track"), ("done", "Done")])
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
    # Phase 3 (20): strategy-tree horizon. Blank = inferred from
    # parent/target span in the tree endpoint. Jalali year/quarter
    # pin year/quarter goals to the Shamsi calendar explicitly.
    horizon = models.CharField(
        max_length=20, blank=True, db_index=True,
        choices=[("life", "Life"), ("year", "Year"),
                 ("quarter", "Jalali quarter"), ("month", "Month")])
    jalali_year = models.IntegerField(null=True, blank=True)
    jalali_quarter = models.IntegerField(null=True, blank=True)  # 1..4
    completed_at = models.DateTimeField(null=True, blank=True)
    parent_goal = models.ForeignKey(
        "self",
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name="sub_goals",
    )
    # Real FK (was a loose UUID in the same column, project_id).
    project = models.ForeignKey(
        "projects.Project", on_delete=models.SET_NULL, null=True, blank=True,
        related_name="goals",
    )
    area = models.ForeignKey(
        "core.Area", on_delete=models.SET_NULL, null=True, blank=True,
        related_name="goals",
    )
    category = models.ForeignKey(
        "core.Category", on_delete=models.SET_NULL, null=True, blank=True,
        related_name="goals",
    )
    legacy_category = models.ForeignKey(
        "database.Category", on_delete=models.SET_NULL, null=True, blank=True,
        related_name="goals_legacy",
    )
    tags = models.ManyToManyField(
        "core.Tag", related_name="goals", blank=True,
    )
    legacy_tags = models.ManyToManyField(
        "database.Tag", related_name="goals_legacy", blank=True,
    )

    class Meta:
        db_table = "goals_goals"
        ordering = ["-created_at"]
        indexes = [
            models.Index(fields=["owner", "status"]),
            models.Index(fields=["owner", "goal_type"]),
            models.Index(fields=["owner", "target_date"]),
            models.Index(fields=["parent_goal"]),
            models.Index(fields=["project"]),
            models.Index(fields=["owner", "area"]),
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
        """Weighted KR progress with partial credit (feature 8)."""
        krs = list(self.key_results.filter(is_deleted=False))
        total = len(krs)
        weighted = Decimal("0")
        total_weight = 0
        completed = 0
        from modules.relations.application.phase2 import kr_computed_current
        for kr in krs:
            weight = max(1, kr.weight or 1)
            total_weight += weight
            current = kr_computed_current(self.owner, kr)
            if kr.key_result_type == KeyResultType.BOOLEAN.value:
                fraction = Decimal("1") if current > 0 else Decimal("0")
            elif kr.target_value == kr.initial_value:
                fraction = Decimal("1") if current >= kr.target_value else Decimal("0")
            else:
                fraction = (current - kr.initial_value) / (
                    kr.target_value - kr.initial_value)
                fraction = max(Decimal("0"), min(Decimal("1"), fraction))
            weighted += fraction * weight
            if fraction >= 1:
                completed += 1
        percentage = (weighted / total_weight * Decimal("100")).quantize(
            Decimal("0.01")) if total_weight else Decimal("0")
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
    # Phase 2 (12): auto-source. source_type in manual|habit_adherence|
    # habit_completions|budget_balance|budget_spent|project_progress|
    # tasks_done|note_count|goal_progress|account_balance; source_id
    # is the habit/budget/project/goal/account id (null = goal scope).
    source_type = models.CharField(max_length=40, default="manual")
    source_id = models.UUIDField(null=True, blank=True)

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


class KeyResultCheckIn(BaseModel):
    """Phase 3 (42): weekly KR check-in + confidence series.

    ``week_start`` is the Saturday of the Jalali week; one check-in
    per KR per week (re-posting updates it). ``confidence`` is 0..1
    (also exposed as on_track/at_risk/off_track bands).
    """

    key_result = models.ForeignKey(
        KeyResult, on_delete=models.CASCADE, related_name="check_ins")
    week_start = models.DateField(db_index=True)
    confidence = models.DecimalField(max_digits=3, decimal_places=2)
    current_value = models.DecimalField(
        max_digits=20, decimal_places=2, null=True, blank=True)
    note = models.TextField(blank=True)

    class Meta:
        db_table = "goals_kr_check_ins"
        ordering = ["week_start"]
        constraints = [models.UniqueConstraint(
            fields=["owner", "key_result", "week_start"],
            name="uniq_kr_checkin_owner_kr_week")]

    def __str__(self):
        return f"{self.key_result} {self.week_start} {self.confidence}"


class StandingKPI(BaseModel):
    """Phase 3 (41): standing KPI per Area (kept-healthy metric,
    distinct from a change goal). ``source_type`` reuses the KR
    auto-source vocabulary; manual KPIs take KPIReading rows."""

    area = models.ForeignKey(
        "core.Area", on_delete=models.SET_NULL, null=True, blank=True,
        related_name="kpis")
    name = models.CharField(max_length=300)
    unit = models.CharField(max_length=50, blank=True)
    target_value = models.DecimalField(
        max_digits=20, decimal_places=2, null=True, blank=True)
    direction = models.CharField(
        max_length=20, default="higher_better",
        choices=[("higher_better", "Higher is better"),
                 ("lower_better", "Lower is better")])
    source_type = models.CharField(max_length=40, default="manual")
    source_id = models.UUIDField(null=True, blank=True)
    is_active = models.BooleanField(default=True, db_index=True)
    sort_order = models.IntegerField(default=0)

    class Meta:
        db_table = "goals_standing_kpis"
        ordering = ["sort_order", "name"]
        indexes = [models.Index(fields=["owner", "area", "is_active"])]

    def __str__(self):
        return self.name


class KPIReading(BaseModel):
    """One dated reading of a standing KPI (manual or snapshot)."""

    kpi = models.ForeignKey(
        StandingKPI, on_delete=models.CASCADE, related_name="readings")
    date = models.DateField(db_index=True)
    value = models.DecimalField(max_digits=20, decimal_places=2)
    note = models.TextField(blank=True)

    class Meta:
        db_table = "goals_kpi_readings"
        ordering = ["date"]
        constraints = [models.UniqueConstraint(
            fields=["owner", "kpi", "date"],
            name="uniq_kpi_reading_owner_kpi_date")]

    def __str__(self):
        return f"{self.kpi} {self.date} {self.value}"
