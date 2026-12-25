"""
Core infrastructure models.
"""
import uuid
from datetime import time as _time
from decimal import Decimal
from django.db import models
from django.conf import settings
from shared.database.models import BaseModel, UUIDModel, TimestampedModel


class UserSettings(TimestampedModel):
    """User settings and preferences."""
    owner = models.OneToOneField(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name="settings",
        primary_key=True,
    )

    # Timezone and locale
    timezone = models.CharField(max_length=50, default="UTC")
    locale = models.CharField(max_length=10, default="en-US")
    week_start_day = models.IntegerField(default=0)  # 0=Monday, 6=Sunday (ISO)

    # Date/time formats
    date_format = models.CharField(max_length=20, default="YYYY-MM-DD")
    time_format = models.CharField(max_length=10, default="HH:mm")
    datetime_format = models.CharField(max_length=30, default="YYYY-MM-DD HH:mm")

    # Default currency
    default_currency = models.CharField(max_length=3, default="IRR")

    # Notification preferences
    email_notifications = models.BooleanField(default=True)
    push_notifications = models.BooleanField(default=True)
    task_reminders = models.BooleanField(default=True)
    deadline_reminders = models.BooleanField(default=True)
    calendar_reminders = models.BooleanField(default=True)
    budget_alerts = models.BooleanField(default=True)
    goal_reminders = models.BooleanField(default=True)
    habit_reminders = models.BooleanField(default=True)
    ai_approval_requests = models.BooleanField(default=True)

    # Planner preferences
    default_task_duration = models.IntegerField(default=60)  # minutes
    show_completed_tasks = models.BooleanField(default=True)
    auto_archive_completed = models.BooleanField(default=False)
    auto_archive_days = models.IntegerField(default=30)

    # AI preferences
    ai_enabled = models.BooleanField(default=True)
    ai_model = models.CharField(max_length=100, default="gpt-4o")
    ai_temperature = models.DecimalField(max_digits=3, decimal_places=2, default=0.7)
    ai_max_tokens = models.IntegerField(default=4000)
    ai_auto_execute_read = models.BooleanField(default=True)
    ai_auto_execute_controlled = models.BooleanField(default=False)
    ai_require_approval_sensitive = models.BooleanField(default=True)

    # Phase 2: habit cap + scheduling windows (defaults per spec:
    # work Sat-Wed 09:00-18:00, awake 08:00-01:00; weekday numbers are
    # Python weekday(): Mon=0 .. Sat=5, Sun=6).
    habit_active_cap = models.PositiveIntegerField(default=7)
    work_days = models.JSONField(default=list)  # empty = [5,6,0,1,2]
    work_start = models.TimeField(default=_time(9, 0))
    work_end = models.TimeField(default=_time(18, 0))
    awake_start = models.TimeField(default=_time(8, 0))
    awake_end = models.TimeField(default=_time(1, 0))
    scheduling_windows = models.JSONField(default=dict, blank=True)

    # Phase 3 (19/30/31/32): planned-focus capacity. Default 300 min
    # (5h) of time-blocked personal work per day; weekly defaults to
    # 7x daily when unset (0). capacity_by_weekday optionally overrides
    # per Python weekday(): {"5": 300, ...} (minutes).
    daily_capacity_minutes = models.PositiveIntegerField(default=300)
    weekly_capacity_minutes = models.PositiveIntegerField(default=0)
    capacity_by_weekday = models.JSONField(default=dict, blank=True)

    # Phase 4 (33/61/67): estimate auto-pad, notification quiet window
    # + morning digest bundling, weekly plan-adherence score toggle.
    # Quiet window is local wall-clock (settings timezone); it may wrap
    # midnight (default 23:00-08:00). High-priority notifications are
    # never deferred.
    estimate_auto_pad_enabled = models.BooleanField(default=True)
    quiet_hours_enabled = models.BooleanField(default=True)
    quiet_start = models.TimeField(default=_time(23, 0))
    quiet_end = models.TimeField(default=_time(8, 0))
    morning_digest_enabled = models.BooleanField(default=True)
    morning_digest_time = models.TimeField(default=_time(8, 0))
    plan_adherence_enabled = models.BooleanField(default=True)

    # Orbit dock layout (order/visibility/side/size/labels), synced
    # across devices; empty dict = client defaults.
    dock_config = models.JSONField(default=dict, blank=True)

    # Privacy preferences
    analytics_enabled = models.BooleanField(default=True)
    crash_reporting = models.BooleanField(default=True)
    data_sharing = models.BooleanField(default=False)

    class Meta:
        db_table = "core_user_settings"

    def __str__(self):
        return f"Settings for {self.owner}"


class Area(BaseModel):
    """Life area (Things/PARA): an ongoing responsibility, never "done".

    Optional parent of projects/goals/habits/contacts/notes/budgets;
    the integration thread across modules (design doc feature 1).
    """

    name = models.CharField(max_length=100)
    description = models.TextField(blank=True, default="")
    color = models.CharField(max_length=7, default="#6366f1")
    icon = models.CharField(max_length=50, blank=True)
    sort_order = models.IntegerField(default=0)
    archived = models.BooleanField(default=False, db_index=True)

    class Meta:
        db_table = "core_areas"
        unique_together = [["owner", "name"]]
        ordering = ["sort_order", "name"]
        indexes = [models.Index(fields=["owner", "archived", "sort_order"])]

    def __str__(self):
        return self.name


# NOTE: areas are user-created only. There is deliberately no default /
# seeded area set: a new user starts with zero areas (see the seed-cleanup
# data migration in core 0008).

class Tag(BaseModel):
    """Canonical unified tag (design doc feature 3).

    The legacy shared Tag table is dead; data migrations copy its rows
    here. ``kind`` distinguishes context/energy/area tags.
    """
    class Kind(models.TextChoices):
        GENERAL = "general", "General"
        CONTEXT = "context", "Context"
        ENERGY = "energy", "Energy"
        AREA = "area", "Area"

    # Inherits: id, owner, created_at, updated_at, deleted_at, is_deleted
    name = models.CharField(max_length=100)
    color = models.CharField(max_length=7, default="#6366f1")
    description = models.TextField(blank=True)
    kind = models.CharField(max_length=20, choices=Kind.choices, default=Kind.GENERAL)

    class Meta:
        db_table = "core_tags"
        unique_together = [["owner", "name"]]
        ordering = ["name"]

    def __str__(self):
        return self.name


class Category(BaseModel):
    """Category model (extends shared Category)."""
    # Inherits: id, owner, created_at, updated_at, deleted_at, is_deleted
    parent = models.ForeignKey(
        "self",
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name="children",
    )
    name = models.CharField(max_length=100)
    description = models.TextField(blank=True)
    color = models.CharField(max_length=7, default="#6366f1")
    icon = models.CharField(max_length=50, blank=True)
    is_active = models.BooleanField(default=True)
    sort_order = models.IntegerField(default=0)

    class Meta:
        db_table = "core_categories"
        unique_together = [["owner", "parent", "name"]]
        ordering = ["sort_order", "name"]
        verbose_name_plural = "Categories"

    def __str__(self):
        return self.name

    def get_ancestors(self):
        ancestors = []
        seen = {self.pk}
        current = self.parent
        # Guard against pre-existing cycles in the data: never loop forever.
        while current and current.pk not in seen:
            seen.add(current.pk)
            ancestors.append(current)
            current = current.parent
        return ancestors

    def get_descendants(self, _seen=None):
        if _seen is None:
            _seen = {self.pk}
        descendants = []
        for child in self.children.all():
            if child.pk in _seen:
                continue
            _seen.add(child.pk)
            descendants.append(child)
            descendants.extend(child.get_descendants(_seen))
        return descendants


def default_work_days():
    return [5, 6, 0, 1, 2]  # Sat, Sun, Mon, Tue, Wed


def default_scheduling_windows():
    return {
        "work": {"days": default_work_days(), "start": "09:00", "end": "18:00"},
        "awake": {"days": [0, 1, 2, 3, 4, 5, 6], "start": "08:00", "end": "01:00"},
    }


class SavedView(BaseModel):
    """Saved filter/layout for a module (feature 15/35).

    ``filter_json`` is the smart-filter grammar documented in the
    README; every board/dashboard widget is a SavedView, not new data.
    """

    class Layout(models.TextChoices):
        LIST = "list", "List"
        BOARD = "board", "Board"
        TIMELINE = "timeline", "Timeline"
        CALENDAR = "calendar", "Calendar"
        HEATMAP = "heatmap", "Heatmap"

    module = models.CharField(max_length=50, db_index=True)
    name = models.CharField(max_length=200)
    filter_json = models.JSONField(default=dict, blank=True)
    sort = models.CharField(max_length=200, blank=True)
    layout = models.CharField(
        max_length=20, choices=Layout.choices, default=Layout.LIST)
    group_by = models.CharField(max_length=50, blank=True)
    is_default = models.BooleanField(default=False)
    sort_order = models.IntegerField(default=0)

    class Meta:
        db_table = "core_saved_views"
        ordering = ["module", "sort_order", "name"]
        indexes = [models.Index(fields=["owner", "module", "sort_order"])]

    def __str__(self):
        return f"{self.module}: {self.name}"


class DailySummary(BaseModel):
    """One materialized row per (owner, Gregorian date) (feature 60).

    The Jalali label is computed/stored alongside; the Gregorian
    ``date`` is the key. Written nightly by Celery, recomputable on
    demand via POST /core/daily-summaries/generate/.
    """

    date = models.DateField(db_index=True)
    jalali_year = models.IntegerField(default=0)
    jalali_month = models.IntegerField(default=0)
    jalali_day = models.IntegerField(default=0)
    jalali_label = models.CharField(max_length=20, blank=True)
    tasks_completed = models.IntegerField(default=0)
    tasks_created = models.IntegerField(default=0)
    focus_minutes = models.IntegerField(default=0)
    habit_completions = models.IntegerField(default=0)
    habit_scheduled = models.IntegerField(default=0)
    habit_score = models.DecimalField(
        max_digits=5, decimal_places=2, default=Decimal("0"))
    spent_irr = models.DecimalField(
        max_digits=20, decimal_places=2, default=Decimal("0"))
    income_irr = models.DecimalField(
        max_digits=20, decimal_places=2, default=Decimal("0"))
    people_touched = models.IntegerField(default=0)
    energy = models.IntegerField(null=True, blank=True)
    metrics = models.JSONField(default=dict, blank=True)

    class Meta:
        db_table = "core_daily_summaries"
        ordering = ["-date"]
        constraints = [models.UniqueConstraint(
            fields=["owner", "date"], name="uniq_daily_summary_owner_date")]
        indexes = [models.Index(fields=["owner", "-date"])]

    def __str__(self):
        return f"{self.date} ({self.jalali_label})"


class DailyPage(BaseModel):
    """Phase 3 (26): free-text journal half of the Jalali daily page.

    The aggregate (blocks/habits/expenses/people) is computed on read;
    only the human-written parts persist here, one row per day.
    """

    date = models.DateField(db_index=True)
    free_text = models.TextField(blank=True)
    energy = models.IntegerField(null=True, blank=True)  # 1..5
    highlights = models.JSONField(default=list, blank=True)

    class Meta:
        db_table = "core_daily_pages"
        ordering = ["-date"]
        constraints = [models.UniqueConstraint(
            fields=["owner", "date"], name="uniq_daily_page_owner_date")]

    def __str__(self):
        return f"DailyPage {self.date}"


class CaptureItem(BaseModel):
    """Phase 3 (63): global one-line capture + inbox triage.

    ``kind`` is the deterministic rule classification (task|note|
    expense|person|project|event|unknown); ``parsed`` carries the
    extracted mention/date/amount. Conversion creates the real entity
    and stamps converted_type/converted_id.
    """

    text = models.TextField()
    kind = models.CharField(max_length=20, default="unknown", db_index=True)
    status = models.CharField(
        max_length=20, default="inbox", db_index=True,
        choices=[("inbox", "Inbox"), ("triaged", "Triaged"),
                 ("converted", "Converted"), ("dismissed", "Dismissed")])
    source = models.CharField(max_length=40, blank=True, default="manual")
    parsed = models.JSONField(default=dict, blank=True)
    converted_type = models.CharField(max_length=40, blank=True)
    converted_id = models.UUIDField(null=True, blank=True)

    class Meta:
        db_table = "core_capture_items"
        ordering = ["-created_at"]
        indexes = [models.Index(fields=["owner", "status", "-created_at"])]

    def __str__(self):
        return self.text[:80]
