"""Notifications infrastructure models (BR-06)."""
from django.db import models

from shared.database.models import BaseModel


class Notification(BaseModel):
    """One in-app notification for its owner.

    ``dedupe_key`` lets generators (e.g. due-task scan) create a
    notification at most once per real-world event: re-running the
    generator finds the existing row instead of spamming duplicates.
    """

    class Kind(models.TextChoices):
        INFO = "info", "Info"
        TASK_DUE = "task_due", "Task due"
        TASK_OVERDUE = "task_overdue", "Task overdue"
        REMINDER = "reminder", "Reminder"
        AI_APPROVAL = "ai_approval", "AI approval"
        SYSTEM = "system", "System"
        HABIT = "habit", "Habit"
        EVENT = "event", "Event"
        BUDGET = "budget", "Budget"
        GOAL = "goal", "Goal"
        MILESTONE = "milestone", "Milestone"
        BIRTHDAY = "birthday", "Birthday"
        FOLLOW_UP = "follow_up", "Follow up"
        RECURRING = "recurring", "Recurring"
        CONTACT_CADENCE = "contact_cadence", "Contact cadence"
        # Phase 4 (24/33/45/59/61).
        RULE = "rule", "Automation rule"
        CANVAS = "canvas", "Canvas board"
        DIGEST = "digest", "Morning digest"
        ESTIMATE = "estimate", "Estimate bias"
        HABIT_SHRINK = "habit_shrink", "Habit shrink suggestion"
        PLAN = "plan", "Plan adherence"

    kind = models.CharField(
        max_length=30, choices=Kind.choices, default=Kind.INFO, db_index=True
    )
    title = models.CharField(max_length=300)
    body = models.TextField(blank=True)
    # Optional deep link target, e.g. entity_type="task", entity_id=<uuid>,
    # url="/planner/tasks/<uuid>".
    entity_type = models.CharField(max_length=50, blank=True)
    entity_id = models.UUIDField(null=True, blank=True)
    url = models.CharField(max_length=500, blank=True)
    data = models.JSONField(default=dict, blank=True)
    dedupe_key = models.CharField(max_length=200, blank=True, db_index=True)
    read_at = models.DateTimeField(null=True, blank=True, db_index=True)
    # Phase 4 (61) notification intelligence: priority gates the quiet
    # window, deliver_after defers, bundled/digest_date track morning
    # digest bundling, context + action carry the direct-action payload
    # the client renders (derived in the service when not supplied).
    priority = models.CharField(
        max_length=10, default="normal", db_index=True,
        choices=[("low", "Low"), ("normal", "Normal"),
                 ("high", "High")])
    deliver_after = models.DateTimeField(null=True, blank=True,
                                         db_index=True)
    bundled = models.BooleanField(default=False, db_index=True)
    digest_date = models.DateField(null=True, blank=True)
    context = models.JSONField(default=dict, blank=True)
    action = models.JSONField(default=dict, blank=True)

    class Meta:
        db_table = "notifications_notifications"
        ordering = ["-created_at"]
        indexes = [
            models.Index(fields=["owner", "read_at", "created_at"]),
            models.Index(fields=["owner", "dedupe_key"]),
        ]
        constraints = [
            models.UniqueConstraint(
                fields=["owner", "dedupe_key"],
                condition=models.Q(dedupe_key__gt=""),
                name="uniq_notification_owner_dedupe_key",
            )
        ]

    def __str__(self):
        return self.title

    @property
    def is_read(self) -> bool:
        return self.read_at is not None
