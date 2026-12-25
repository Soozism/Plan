"""AI infrastructure models (BR-08).

Conversations/messages/approvals are stored regardless of which
responder produced the reply (local rule-based today, an LLM provider
later). ``provider``/``model`` on each assistant message record that.
"""
from django.db import models

from shared.database.models import BaseModel


class Conversation(BaseModel):
    title = models.CharField(max_length=300, blank=True)
    # Bumped whenever a message is added, for list ordering.
    last_message_at = models.DateTimeField(null=True, blank=True, db_index=True)

    class Meta:
        db_table = "ai_conversations"
        ordering = ["-last_message_at", "-created_at"]
        indexes = [models.Index(fields=["owner", "last_message_at"])]

    def __str__(self):
        return self.title or str(self.id)


class Message(BaseModel):
    class Role(models.TextChoices):
        USER = "user", "User"
        ASSISTANT = "assistant", "Assistant"
        SYSTEM = "system", "System"

    conversation = models.ForeignKey(
        Conversation, on_delete=models.CASCADE, related_name="messages"
    )
    role = models.CharField(max_length=20, choices=Role.choices)
    content = models.TextField()
    # Which responder produced an assistant message, e.g.
    # provider="local", model="rule-based-v1". Empty for user messages.
    provider = models.CharField(max_length=50, blank=True)
    model = models.CharField(max_length=100, blank=True)
    # Structured payload behind the text (counts, lists) for rich UI.
    data = models.JSONField(default=dict, blank=True)

    class Meta:
        db_table = "ai_messages"
        ordering = ["created_at"]
        indexes = [models.Index(fields=["owner", "conversation", "created_at"])]

    def __str__(self):
        return f"{self.role}: {self.content[:60]}"


class Approval(BaseModel):
    """A proposed action awaiting the owner's approve/reject decision."""

    class Status(models.TextChoices):
        PENDING = "pending", "Pending"
        APPROVED = "approved", "Approved"
        REJECTED = "rejected", "Rejected"
        EXPIRED = "expired", "Expired"

    conversation = models.ForeignKey(
        Conversation,
        on_delete=models.CASCADE,
        related_name="approvals",
        null=True,
        blank=True,
    )
    action_type = models.CharField(max_length=100)
    title = models.CharField(max_length=300)
    description = models.TextField(blank=True)
    payload = models.JSONField(default=dict, blank=True)
    status = models.CharField(
        max_length=20, choices=Status.choices,
        default=Status.PENDING, db_index=True,
    )
    decided_at = models.DateTimeField(null=True, blank=True)
    expires_at = models.DateTimeField(null=True, blank=True)
    # Phase 5 (62): approval has a real executor. On approve the action
    # runs in the same transaction; these record what actually happened
    # (created entity refs) or why it could not run.
    executed_at = models.DateTimeField(null=True, blank=True)
    execution_result = models.JSONField(default=dict, blank=True)
    execution_error = models.TextField(blank=True)

    class Meta:
        db_table = "ai_approvals"
        ordering = ["-created_at"]
        indexes = [models.Index(fields=["owner", "status", "created_at"])]

    def __str__(self):
        return f"{self.action_type} ({self.status})"


class DayPlanProposal(BaseModel):
    """Phase 5 (62): a generated day plan awaiting tweak + accept.

    ``items`` is the proposed block list (work window, task blocks in
    awake-minus-work windows, due habits, fixed events); accepting --
    optionally with a tweaked ``items`` list -- materializes real
    planner TimeBlocks and records them in ``created_block_ids``.
    Generation is local/rule-based behind the responder boundary; no
    LLM key is required.
    """

    class Status(models.TextChoices):
        PROPOSED = "proposed", "Proposed"
        ACCEPTED = "accepted", "Accepted"
        REJECTED = "rejected", "Rejected"

    date = models.DateField(db_index=True)
    status = models.CharField(
        max_length=20, choices=Status.choices,
        default=Status.PROPOSED, db_index=True)
    items = models.JSONField(default=list, blank=True)
    unscheduled = models.JSONField(default=list, blank=True)
    constraints = models.JSONField(default=dict, blank=True)
    capacity = models.JSONField(default=dict, blank=True)
    narrative = models.TextField(blank=True)
    provider = models.CharField(max_length=50, default="local")
    model = models.CharField(max_length=100, default="rule-based-v1")
    decided_at = models.DateTimeField(null=True, blank=True)
    created_block_ids = models.JSONField(default=list, blank=True)

    class Meta:
        db_table = "ai_day_plan_proposals"
        ordering = ["-date", "-created_at"]
        indexes = [models.Index(fields=["owner", "date", "status"])]

    def __str__(self):
        return f"day plan {self.date} ({self.status})"


class WeeklyReview(BaseModel):
    """Phase 5 (62): narrative weekly review over real data.

    ``data`` carries the structured facts and ``entity_refs`` the real
    entities the narrative cites, so the UI can link every claim.
    """

    week_start = models.DateField(db_index=True)  # Saturday
    week_end = models.DateField()
    narrative = models.TextField(blank=True)
    data = models.JSONField(default=dict, blank=True)
    entity_refs = models.JSONField(default=list, blank=True)
    provider = models.CharField(max_length=50, default="local")
    model = models.CharField(max_length=100, default="rule-based-v1")

    class Meta:
        db_table = "ai_weekly_reviews"
        ordering = ["-week_start", "-created_at"]
        indexes = [models.Index(fields=["owner", "week_start"])]

    def __str__(self):
        return f"weekly review {self.week_start}"
