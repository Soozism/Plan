"""Notes application services: version snapshotting on update."""
from __future__ import annotations

from django.db import transaction
from django.utils import timezone

from modules.notes.infrastructure.models import Note, NoteVersion


@transaction.atomic
def update_note(note: Note, **fields) -> Note:
    """Apply ``fields`` to ``note``, snapshotting prior title/content.

    A snapshot (and version bump) happens only when title or content
    actually changes, so pin/archive/folder/tag-only edits do not create
    noise versions. ``tags`` is handled by the caller (M2M).
    """
    tags = fields.pop("tags", None)
    content_changed = (
        ("title" in fields and fields["title"] != note.title)
        or ("content" in fields and fields["content"] != note.content)
    )
    if content_changed:
        NoteVersion.objects.create(
            owner=note.owner,
            note=note,
            version=note.version,
            title=note.title,
            content=note.content,
        )
        note.version += 1
    for key, value in fields.items():
        setattr(note, key, value)
    note.save()
    if tags is not None:
        note.tags.set(tags)
    return note


def set_pinned(note: Note, pinned: bool) -> Note:
    note.is_pinned = pinned
    note.save(update_fields=["is_pinned", "updated_at"])
    return note


def set_archived(note: Note, archived: bool) -> Note:
    note.archived_at = timezone.now() if archived else None
    note.para_bucket = "archive" if archived else (
        "project" if note.project_id else "resource")
    note.save(update_fields=["archived_at", "para_bucket", "updated_at"])
    return note
