"""
Core infrastructure models.
"""
import uuid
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
    default_currency = models.CharField(max_length=3, default="USD")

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

    # Privacy preferences
    analytics_enabled = models.BooleanField(default=True)
    crash_reporting = models.BooleanField(default=True)
    data_sharing = models.BooleanField(default=False)

    class Meta:
        db_table = "core_user_settings"

    def __str__(self):
        return f"Settings for {self.owner}"


class Tag(BaseModel):
    """Tag model (extends shared Tag with core-specific fields)."""
    # Inherits: id, owner, created_at, updated_at, deleted_at, is_deleted
    name = models.CharField(max_length=100)
    color = models.CharField(max_length=7, default="#6366f1")
    description = models.TextField(blank=True)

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
        current = self.parent
        while current:
            ancestors.append(current)
            current = current.parent
        return ancestors

    def get_descendants(self):
        descendants = []
        for child in self.children.all():
            descendants.append(child)
            descendants.extend(child.get_descendants())
        return descendants
