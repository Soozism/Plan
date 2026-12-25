"""Notes infrastructure models (BR-05)."""
from django.db import models

from modules.core.infrastructure.models import Area
from modules.core.infrastructure.models import Category as CoreCategory
from modules.core.infrastructure.models import Tag as CoreTag
from shared.database.models import BaseModel


class NoteFolder(BaseModel):
    """A folder grouping notes. Folders may nest one level or more."""

    name = models.CharField(max_length=200)
    parent = models.ForeignKey(
        "self",
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name="children",
    )
    color = models.CharField(max_length=7, default="#6366f1")
    icon = models.CharField(max_length=50, blank=True)
    sort_order = models.IntegerField(default=0)

    class Meta:
        db_table = "notes_folders"
        ordering = ["sort_order", "name"]
        indexes = [models.Index(fields=["owner", "parent"])]

    def __str__(self):
        return self.name


class Note(BaseModel):
    """A note. ``content`` is plain/markdown text; versions snapshot it."""

    title = models.CharField(max_length=500, blank=True)
    content = models.TextField(blank=True)
    folder = models.ForeignKey(
        NoteFolder,
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name="notes",
    )
    area = models.ForeignKey(
        Area,
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name="notes",
    )
    category = models.ForeignKey(
        CoreCategory,
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name="notes",
    )
    tags = models.ManyToManyField(CoreTag, related_name="notes", blank=True)
    # Phase 2 (56/57): PARA bucket + template kind + project link.
    para_bucket = models.CharField(max_length=20, default="resource", choices=[
        ("project", "Project"), ("area", "Area"),
        ("resource", "Resource"), ("archive", "Archive"),
        ("inbox", "Inbox")], db_index=True)
    template_type = models.CharField(max_length=30, blank=True, choices=[
        ("meeting", "Meeting"), ("book", "Book"),
        ("decision", "Decision"), ("weekly_review", "Weekly review"),
        ("daily", "Daily"), ("blank", "Blank")])
    template_data = models.JSONField(default=dict, blank=True)
    project = models.ForeignKey(
        "projects.Project", on_delete=models.SET_NULL, null=True,
        blank=True, related_name="notes")
    is_pinned = models.BooleanField(default=False, db_index=True)
    archived_at = models.DateTimeField(null=True, blank=True, db_index=True)
    # Monotonic counter bumped on every content/title change; the previous
    # state is snapshotted into NoteVersion before the change is applied.
    version = models.PositiveIntegerField(default=1)

    class Meta:
        db_table = "notes_notes"
        ordering = ["-is_pinned", "-updated_at"]
        indexes = [
            models.Index(fields=["owner", "folder"]),
            models.Index(fields=["owner", "archived_at"]),
            models.Index(fields=["owner", "is_pinned", "updated_at"]),
            models.Index(fields=["owner", "area"]),
        ]

    def __str__(self):
        return self.title or "(untitled)"

    @property
    def is_archived(self) -> bool:
        return self.archived_at is not None

    @property
    def body(self) -> str:
        """Phase-1 alias for ``content`` (mentions read/write either)."""
        return self.content

    @body.setter
    def body(self, value) -> None:
        self.content = value or ""


class NoteVersion(BaseModel):
    """Immutable snapshot of a note's title/content at a past version."""

    note = models.ForeignKey(
        Note, on_delete=models.CASCADE, related_name="versions"
    )
    version = models.PositiveIntegerField()
    title = models.CharField(max_length=500, blank=True)
    content = models.TextField(blank=True)

    class Meta:
        db_table = "notes_note_versions"
        ordering = ["-version"]
        unique_together = [["note", "version"]]
        indexes = [models.Index(fields=["owner", "note", "version"])]

    def __str__(self):
        return f"{self.note_id} v{self.version}"
