"""
Planner infrastructure models.
"""
import uuid
from django.db import models
from django.conf import settings
from django.utils import timezone
from shared.database.models import BaseModel
from modules.core.infrastructure.models import Category as CoreCategory, Tag as CoreTag


class Task(BaseModel):
    """Task model."""
    STATUS_CHOICES = [
        ("inbox", "Inbox"),
        ("todo", "Todo"),
        ("in_progress", "In Progress"),
        ("done", "Done"),
        ("cancelled", "Cancelled"),
    ]

    PRIORITY_CHOICES = [
        ("low", "Low"),
        ("medium", "Medium"),
        ("high", "High"),
        ("urgent", "Urgent"),
    ]

    title = models.CharField(max_length=500)
    description = models.TextField(blank=True)
    status = models.CharField(max_length=20, choices=STATUS_CHOICES, default="inbox", db_index=True)
    priority = models.CharField(max_length=10, choices=PRIORITY_CHOICES, default="medium", db_index=True)

    # Dates
    start_date = models.DateTimeField(null=True, blank=True, db_index=True)
    due_date = models.DateTimeField(null=True, blank=True, db_index=True)
    completed_at = models.DateTimeField(null=True, blank=True)
    cancelled_at = models.DateTimeField(null=True, blank=True)
    archived_at = models.DateTimeField(null=True, blank=True)

    # Duration
    estimated_duration = models.DurationField(null=True, blank=True)
    actual_duration = models.DurationField(null=True, blank=True)

    # Relationships
    project = models.ForeignKey(
        "projects.Project",
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name="tasks",
    )
    project_node = models.ForeignKey(
        "projects.ProjectNode",
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name="tasks",
    )
    # goal = models.ForeignKey(
    #     "goals.Goal",
    #     on_delete=models.SET_NULL,
    #     null=True,
    #     blank=True,
    #     related_name="tasks",
    # )
    parent_task = models.ForeignKey(
        "self",
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name="subtasks",
    )
    category = models.ForeignKey(
        CoreCategory,
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name="tasks",
    )
    tags = models.ManyToManyField(
        CoreTag,
        related_name="tasks",
        blank=True,
    )

    class Meta:
        db_table = "planner_tasks"
        ordering = ["-priority", "due_date", "-created_at"]
        indexes = [
            models.Index(fields=["owner", "status"]),
            models.Index(fields=["owner", "due_date"]),
            models.Index(fields=["owner", "project"]),
            models.Index(fields=["owner", "parent_task"]),
            models.Index(fields=["owner", "is_deleted", "status"]),
        ]

    def __str__(self):
        return self.title

    @property
    def is_overdue(self) -> bool:
        if self.due_date and self.status not in ("done", "cancelled"):
            return timezone.now() > self.due_date
        return False

    def complete(self) -> None:
        """Mark task as completed."""
        if self.status == "done":
            raise ValueError("Task is already completed")
        if self.status == "cancelled":
            raise ValueError("Cannot complete a cancelled task")

        self.status = "done"
        self.completed_at = timezone.now()
        self.save(update_fields=["status", "completed_at", "updated_at"])

    def cancel(self) -> None:
        """Cancel the task."""
        if self.status == "done":
            raise ValueError("Cannot cancel a completed task")
        if self.status == "cancelled":
            raise ValueError("Task is already cancelled")

        self.status = "cancelled"
        self.cancelled_at = timezone.now()
        self.save(update_fields=["status", "cancelled_at", "updated_at"])

    def reopen(self) -> None:
        """Reopen a completed task."""
        if self.status != "done":
            raise ValueError("Only completed tasks can be reopened")

        self.status = "todo"
        self.completed_at = None
        self.save(update_fields=["status", "completed_at", "updated_at"])

    def archive(self) -> None:
        """Archive the task."""
        if self.archived_at:
            return
        self.archived_at = timezone.now()
        self.save(update_fields=["archived_at", "updated_at"])


class TaskDependency(models.Model):
    """Task dependency model."""
    DEPENDENCY_TYPES = [
        ("finish_to_start", "Finish to Start"),
        ("start_to_start", "Start to Start"),
        ("finish_to_finish", "Finish to Finish"),
        ("start_to_finish", "Start to Finish"),
    ]

    id = models.UUIDField(primary_key=True, default=uuid.uuid4, editable=False)
    owner = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name="task_dependencies",
    )
    predecessor = models.ForeignKey(
        Task,
        on_delete=models.CASCADE,
        related_name="successor_dependencies",
    )
    successor = models.ForeignKey(
        Task,
        on_delete=models.CASCADE,
        related_name="predecessor_dependencies",
    )
    dependency_type = models.CharField(max_length=20, choices=DEPENDENCY_TYPES, default="finish_to_start")
    lag = models.DurationField(default=timezone.timedelta(0))
    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        db_table = "planner_task_dependencies"
        unique_together = [["predecessor", "successor"]]
        indexes = [
            models.Index(fields=["owner", "predecessor"]),
            models.Index(fields=["owner", "successor"]),
        ]

    def __str__(self):
        return f"{self.predecessor} -> {self.successor} ({self.dependency_type})"


class CalendarEvent(BaseModel):
    """Calendar event model."""
    EVENT_TYPES = [
        ("personal", "Personal"),
        ("work", "Work"),
        ("meeting", "Meeting"),
        ("deadline", "Deadline"),
        ("appointment", "Appointment"),
        ("reminder", "Reminder"),
        ("blocked", "Blocked"),
        ("task_block", "Task Block"),
        ("habit", "Habit"),
        ("other", "Other"),
    ]

    title = models.CharField(max_length=500)
    description = models.TextField(blank=True)
    event_type = models.CharField(max_length=20, choices=EVENT_TYPES, default="personal")
    start = models.DateTimeField(db_index=True)
    end = models.DateTimeField(db_index=True)
    timezone = models.CharField(max_length=50, default="UTC")
    all_day = models.BooleanField(default=False)
    location = models.CharField(max_length=500, blank=True)
    contacts = models.ManyToManyField(
        "people.Contact",
        related_name="calendar_events",
        blank=True,
    )
    status = models.CharField(max_length=20, default="confirmed")

    # Recurrence
    recurrence_rule = models.TextField(blank=True, default="")  # RRULE string
    recurrence_exceptions = models.JSONField(default=list, blank=True)  # List of ISO datetime strings

    # Reminders
    reminder_minutes = models.JSONField(default=list, blank=True)  # e.g., [15, 60, 1440]

    # Links
    task = models.ForeignKey(
        Task,
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name="calendar_events",
    )
    # habit = models.ForeignKey(
    #     "habits.Habit",
    #     on_delete=models.SET_NULL,
    #     null=True,
    #     blank=True,
    #     related_name="calendar_events",
    # )

    class Meta:
        db_table = "planner_calendar_events"
        ordering = ["start"]
        indexes = [
            models.Index(fields=["owner", "start", "end"]),
            models.Index(fields=["owner", "event_type"]),
            models.Index(fields=["owner", "task"]),
            # models.Index(fields=["owner", "habit"]),
        ]

    def __str__(self):
        return f"{self.title} ({self.start})"

    @property
    def duration(self):
        return self.end - self.start


class TimeEntry(BaseModel):
    """Time entry model."""
    owner = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name="time_entries",
    )
    task = models.ForeignKey(
        Task,
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name="time_entries",
    )
    description = models.TextField(blank=True)
    start_time = models.DateTimeField(db_index=True, default=timezone.now)
    end_time = models.DateTimeField(null=True, blank=True)
    duration = models.DurationField(null=True, blank=True)
    is_running = models.BooleanField(default=False, db_index=True)

    class Meta:
        db_table = "planner_time_entries"
        ordering = ["-start_time"]
        indexes = [
            models.Index(fields=["owner", "is_running"]),
            models.Index(fields=["owner", "start_time"]),
            models.Index(fields=["owner", "task"]),
        ]

    def __str__(self):
        return f"{self.task} - {self.start_time}"

    def stop(self):
        if self.is_running:
            self.end_time = timezone.now()
            self.duration = self.end_time - self.start_time
            self.is_running = False
            self.save(update_fields=["end_time", "duration", "is_running", "updated_at"])


class TimeBlock(BaseModel):
    """Time block model for time blocking."""
    owner = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name="time_blocks",
    )
    task = models.ForeignKey(
        Task,
        on_delete=models.CASCADE,
        related_name="time_blocks",
    )
    start = models.DateTimeField(db_index=True)
    end = models.DateTimeField(db_index=True)
    timezone = models.CharField(max_length=50, default="UTC")
    is_completed = models.BooleanField(default=False)
    is_cancelled = models.BooleanField(default=False)

    class Meta:
        db_table = "planner_time_blocks"
        ordering = ["start"]
        indexes = [
            models.Index(fields=["owner", "start", "end"]),
            models.Index(fields=["owner", "task"]),
            models.Index(fields=["owner", "is_completed"]),
        ]

    def __str__(self):
        return f"{self.task} - {self.start} to {self.end}"

    @property
    def duration(self):
        return self.end - self.start
