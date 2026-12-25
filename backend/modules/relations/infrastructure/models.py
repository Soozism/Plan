"""Relations infrastructure models: typed Link edges + ActivityEvent.

Design doc features 2 and 7. A Link is a directed, typed edge between
any two owned entities (``source_type/source_id -> target_type/target_id``).
Direction semantics (source reads first):
  task belongs_to project/goal, task blocks task, task waiting_on contact
  (the contact owes something), transaction funds project/goal,
  project serves goal, task involves contact, note mentions task.
Rollups accept ``funds``/``waiting_on`` in either direction defensively.
"""
from django.db import models

from shared.database.models import BaseModel


class Link(BaseModel):
    class RelationType(models.TextChoices):
        BELONGS_TO = "belongs_to", "Belongs to"
        BLOCKS = "blocks", "Blocks"
        RELATED = "related", "Related"
        MENTIONS = "mentions", "Mentions"
        WAITING_ON = "waiting_on", "Waiting on"
        FUNDS = "funds", "Funds"
        SERVES = "serves", "Serves"
        INVOLVES = "involves", "Involves"

    source_type = models.CharField(max_length=50, db_index=True)
    source_id = models.UUIDField(db_index=True)
    target_type = models.CharField(max_length=50, db_index=True)
    target_id = models.UUIDField(db_index=True)
    relation_type = models.CharField(
        max_length=20, choices=RelationType.choices, default=RelationType.RELATED,
        db_index=True,
    )
    # Phase 2 (feature 11): involvement role, e.g. owner/reviewer/
    # referrer/approver on an involves/waiting_on edge.
    role = models.CharField(max_length=80, blank=True)
    metadata = models.JSONField(default=dict, blank=True)

    class Meta:
        db_table = "relations_links"
        ordering = ["-created_at"]
        constraints = [
            models.UniqueConstraint(
                fields=["owner", "source_type", "source_id",
                        "target_type", "target_id", "relation_type"],
                name="unique_link_edge",
            ),
        ]
        indexes = [
            models.Index(fields=["owner", "source_type", "source_id", "relation_type"]),
            models.Index(fields=["owner", "target_type", "target_id", "relation_type"]),
            models.Index(fields=["owner", "relation_type", "created_at"]),
        ]

    def __str__(self):
        return (f"{self.source_type}:{self.source_id} -{self.relation_type}-> "
                f"{self.target_type}:{self.target_id}")


class ActivityEvent(BaseModel):
    """Unified activity timeline row (replaces the dead AuditLog).

    Written by signals on key models, by the event-bus subscriber, and
    explicitly by the link service. ``verb`` is a snake_case event kind
    (task_created, task_completed, link_created, ...).
    """

    verb = models.CharField(max_length=80, db_index=True)
    entity_type = models.CharField(max_length=50, db_index=True)
    entity_id = models.UUIDField(db_index=True)
    entity_title = models.CharField(max_length=500, blank=True)
    detail = models.CharField(max_length=500, blank=True)
    metadata = models.JSONField(default=dict, blank=True)

    class Meta:
        db_table = "relations_activity_events"
        ordering = ["-created_at"]
        indexes = [
            models.Index(fields=["owner", "entity_type", "entity_id", "-created_at"]),
            models.Index(fields=["owner", "-created_at"]),
            models.Index(fields=["owner", "verb", "-created_at"]),
        ]

    def __str__(self):
        return f"{self.verb} {self.entity_type}:{self.entity_id}"


class CanvasBoard(BaseModel):
    """Phase 4 (24): spatial canvas board. Cards are live entity refs
    (or free-text notes); edges are labeled and may convert to Links."""

    name = models.CharField(max_length=300)
    description = models.TextField(blank=True)
    kind = models.CharField(
        max_length=30, default="strategy", db_index=True,
        choices=[("strategy", "Strategy"), ("project", "Project"),
                 ("life", "Life areas"), ("custom", "Custom")])
    area = models.ForeignKey(
        "core.Area", on_delete=models.SET_NULL, null=True, blank=True,
        related_name="canvas_boards")
    is_archived = models.BooleanField(default=False, db_index=True)
    viewport = models.JSONField(default=dict, blank=True)  # {x,y,zoom}

    class Meta:
        db_table = "relations_canvas_boards"
        ordering = ["-updated_at"]
        indexes = [models.Index(fields=["owner", "is_archived", "-updated_at"])]

    def __str__(self):
        return self.name


class BoardCard(BaseModel):
    """One card on a canvas. Live when entity_type/entity_id set (title
    and status are read from the entity on every read, never copied);
    free-text otherwise. Position/size are canvas units (floats)."""

    board = models.ForeignKey(
        CanvasBoard, on_delete=models.CASCADE, related_name="cards")
    entity_type = models.CharField(max_length=50, blank=True, db_index=True)
    entity_id = models.UUIDField(null=True, blank=True, db_index=True)
    title = models.CharField(max_length=500, blank=True)  # free-text only
    body = models.TextField(blank=True)
    x = models.FloatField(default=0)
    y = models.FloatField(default=0)
    width = models.FloatField(default=240)
    height = models.FloatField(default=120)
    z_index = models.IntegerField(default=0)
    color = models.CharField(max_length=20, blank=True)
    collapsed = models.BooleanField(default=False)
    metadata = models.JSONField(default=dict, blank=True)

    class Meta:
        db_table = "relations_board_cards"
        ordering = ["z_index", "created_at"]
        indexes = [
            models.Index(fields=["owner", "board", "z_index"]),
            models.Index(fields=["owner", "entity_type", "entity_id"]),
        ]
        constraints = [
            models.UniqueConstraint(
                fields=["board", "entity_type", "entity_id"],
                condition=models.Q(entity_id__isnull=False, is_deleted=False),
                name="uniq_board_live_card_entity"),
        ]

    def __str__(self):
        return self.title or f"{self.entity_type}:{self.entity_id}"


class BoardEdge(BaseModel):
    """Labeled edge between two cards. ``relation_type`` uses the Link
    vocabulary (blocks = source must finish before target); once
    converted, ``link`` points at the real relations.Link row."""

    board = models.ForeignKey(
        CanvasBoard, on_delete=models.CASCADE, related_name="edges")
    source_card = models.ForeignKey(
        BoardCard, on_delete=models.CASCADE, related_name="outgoing_edges")
    target_card = models.ForeignKey(
        BoardCard, on_delete=models.CASCADE, related_name="incoming_edges")
    label = models.CharField(max_length=300, blank=True)
    relation_type = models.CharField(
        max_length=20, default="related", db_index=True,
        choices=Link.RelationType.choices)
    link = models.ForeignKey(
        Link, on_delete=models.SET_NULL, null=True, blank=True,
        related_name="board_edges")
    metadata = models.JSONField(default=dict, blank=True)

    class Meta:
        db_table = "relations_board_edges"
        ordering = ["created_at"]
        indexes = [models.Index(fields=["owner", "board", "relation_type"])]
        constraints = [
            models.UniqueConstraint(
                fields=["board", "source_card", "target_card",
                        "relation_type"],
                condition=models.Q(is_deleted=False),
                name="uniq_board_edge"),
        ]

    def __str__(self):
        return f"{self.source_card_id} -{self.relation_type}-> {self.target_card_id}"


class AutomationRule(BaseModel):
    """Phase 4 (59): one of the fixed default rules, per owner. There is
    deliberately no generic rule builder: ``key`` must be a known rule
    and ``config`` only carries that rule's whitelisted knobs."""

    key = models.CharField(max_length=60, db_index=True)
    enabled = models.BooleanField(default=True, db_index=True)
    config = models.JSONField(default=dict, blank=True)
    last_run_at = models.DateTimeField(null=True, blank=True)

    class Meta:
        db_table = "relations_automation_rules"
        ordering = ["key"]
        constraints = [models.UniqueConstraint(
            fields=["owner", "key"], name="uniq_rule_owner_key")]

    def __str__(self):
        return self.key


class RuleRun(BaseModel):
    """One fired rule action. ``dedupe_key`` is the idempotency key:
    re-running the engine finds the existing row and does not re-fire."""

    rule_key = models.CharField(max_length=60, db_index=True)
    dedupe_key = models.CharField(max_length=300, db_index=True)
    status = models.CharField(
        max_length=20, default="fired",
        choices=[("fired", "Fired"), ("skipped", "Skipped")])
    entity_type = models.CharField(max_length=50, blank=True)
    entity_id = models.UUIDField(null=True, blank=True)
    detail = models.CharField(max_length=500, blank=True)
    result = models.JSONField(default=dict, blank=True)

    class Meta:
        db_table = "relations_rule_runs"
        ordering = ["-created_at"]
        constraints = [models.UniqueConstraint(
            fields=["owner", "dedupe_key"], name="uniq_rule_run_dedupe")]
        indexes = [models.Index(
            fields=["owner", "rule_key", "-created_at"])]

    def __str__(self):
        return f"{self.rule_key}: {self.detail}"


class BoardShareLink(BaseModel):
    """Phase 6 (68): read-only public share link for a canvas board.

    Only the SHA-256 hash of the token is stored; the raw token is
    returned once at creation. Revoking (or expiry) kills access
    immediately. The public endpoint serves the live board payload
    read-only -- no auth, no writes.
    """

    board = models.ForeignKey(
        CanvasBoard, on_delete=models.CASCADE, related_name="share_links")
    token_hash = models.CharField(max_length=64, unique=True, db_index=True)
    label = models.CharField(max_length=200, blank=True)
    expires_at = models.DateTimeField(null=True, blank=True)
    revoked_at = models.DateTimeField(null=True, blank=True)
    last_accessed_at = models.DateTimeField(null=True, blank=True)
    access_count = models.PositiveIntegerField(default=0)

    class Meta:
        db_table = "relations_board_share_links"
        ordering = ["-created_at"]
        indexes = [models.Index(fields=["owner", "board", "revoked_at"])]

    def __str__(self):
        return f"share link for board {self.board_id}"

    @property
    def is_active(self):
        from django.utils import timezone
        if self.revoked_at or self.is_deleted:
            return False
        return not (self.expires_at and self.expires_at < timezone.now())
