"""Voice transcription pipeline boundary.

Upload always stores the audio. What happens next depends on
``VOICE_STT_PROVIDER`` (env): unset/``none`` (the current reality --
no STT key is configured) leaves the row ``pending`` with an explicit
``status_reason``; nothing fabricates a transcript. A future provider
(e.g. ``openai`` with ``OPENAI_API_KEY``) implements
:func:`run_transcription` and flips status/text/provider.
"""
from __future__ import annotations

from django.conf import settings
from rest_framework.exceptions import ValidationError

from modules.voice.infrastructure.models import Transcription
from shared import storage

AUDIO_CONTENT_TYPES = {
    "audio/mpeg", "audio/mp3", "audio/wav", "audio/x-wav", "audio/ogg",
    "audio/webm", "audio/mp4", "audio/x-m4a", "audio/aac", "audio/flac",
}
AUDIO_EXTENSIONS = {".mp3", ".wav", ".ogg", ".webm", ".m4a", ".aac", ".flac", ".mp4"}


def stt_provider() -> str:
    return str(getattr(settings, "VOICE_STT_PROVIDER", "") or "").lower()


def _max_size_bytes() -> int:
    personal_os = getattr(settings, "PERSONAL_OS", {}) or {}
    return int(personal_os.get("VOICE_MAX_FILE_SIZE_MB", 25)) * 1024 * 1024


def create_transcription(owner, uploaded_file, *, language="",
                         duration_seconds=None) -> Transcription:
    if uploaded_file is None:
        raise ValidationError({"file": ["An audio file is required."]})
    if uploaded_file.size > _max_size_bytes():
        raise ValidationError(
            {"file": [f"Audio exceeds the {_max_size_bytes() // (1024 * 1024)} MB limit."]}
        )
    content_type = getattr(uploaded_file, "content_type", "") or ""
    name = uploaded_file.name or ""
    extension = "." + name.rsplit(".", 1)[-1].lower() if "." in name else ""
    if content_type not in AUDIO_CONTENT_TYPES and extension not in AUDIO_EXTENSIONS:
        raise ValidationError(
            {"file": ["File does not look like audio "
                      f"(content_type={content_type or 'unknown'})."]}
        )
    storage_key, backend = storage.save_file(
        owner.id, name, uploaded_file, prefix="voice"
    )
    transcription = Transcription.objects.create(
        owner=owner,
        filename=name,
        content_type=content_type,
        size=uploaded_file.size,
        duration_seconds=duration_seconds or None,
        language=language or "",
        storage_key=storage_key,
        storage_backend=backend,
    )
    run_transcription(transcription)
    transcription.refresh_from_db()
    return transcription


def run_transcription(transcription: Transcription) -> Transcription:
    """Advance the pipeline as far as configured providers allow."""
    provider = stt_provider()
    if provider in ("", "none"):
        transcription.status = Transcription.Status.PENDING
        transcription.status_reason = (
            "No speech-to-text provider is configured "
            "(VOICE_STT_PROVIDER is unset); audio is stored and will "
            "be transcribed once a provider is configured."
        )
        transcription.provider = ""
    else:
        # A provider name is configured but no implementation exists
        # yet -- fail honestly rather than leaving it pending forever.
        transcription.status = Transcription.Status.FAILED
        transcription.status_reason = (
            f"VOICE_STT_PROVIDER={provider!r} is configured but not "
            "implemented yet."
        )
        transcription.provider = provider
    transcription.save(
        update_fields=["status", "status_reason", "provider", "updated_at"]
    )
    return transcription


# --- Phase 5 (64): voice -> linked entity --------------------------------

def _link_transcription(owner, transcription, entity_type, obj):
    from django.utils import timezone as _tz
    from modules.relations.application.services import create_link
    create_link(owner, "transcription", transcription.id,
                entity_type, obj.id, "mentions")
    transcription.linked_at = _tz.now()
    if entity_type == "note":
        transcription.created_note = obj
    else:
        transcription.created_task = obj
    transcription.save(update_fields=[
        "created_note", "created_task", "linked_at", "updated_at"])


def entity_payload(transcription):
    """The linked note/task ref, or None."""
    from modules.ai.application.agent import citation
    if transcription.created_note_id:
        return citation("note", transcription.created_note)
    if transcription.created_task_id:
        return citation("task", transcription.created_task)
    return None


def create_entity_from_text(owner, text, *, kind=None,
                            transcription=None, intent_override=None,
                            entities_override=None):
    """Interpret ``text`` and create the linked note/task/reminder.

    Reminder = task with due date. Unknown intent needs an explicit
    ``kind`` (note|task) -- nothing is guessed silently.
    """
    from datetime import datetime, time as _time, timedelta

    from django.apps import apps
    from django.utils import timezone as _tz

    from modules.voice.application.intents import parse_intent

    parsed = parse_intent(text)
    intent = intent_override or parsed["intent"]
    entities = {**parsed["entities"], **(entities_override or {})}
    if intent_override:
        parsed = {**parsed, "intent": intent, "entities": entities}
    title = (entities.get("title") or text or "").strip()
    if kind in ("note", "task"):
        intent = f"create_{kind}"
    if intent == "unknown":
        raise ValidationError({"text": [
            "Could not interpret the command; pass kind=note|task to "
            "create that entity from the text as-is."]})
    if not title:
        raise ValidationError({"text": ["Nothing to create: empty title."]})
    if intent == "create_note":
        Note = apps.get_model("notes", "Note")
        obj = Note.objects.create(
            owner=owner, title=title[:500],
            content=entities.get("content") or title)
        entity_type = "note"
    else:  # create_task / create_reminder
        Task = apps.get_model("planner", "Task")
        due = None
        if entities.get("due_date"):
            from datetime import date as _date
            due_day = _date.fromisoformat(entities["due_date"])
            due = _tz.make_aware(
                datetime.combine(due_day, _time(9, 0)))
        obj = Task.objects.create(
            owner=owner, title=title[:500], status="todo",
            priority=entities.get("priority") or "medium",
            due_date=due,
            horizon="today" if entities.get("due_date") else "inbox")
        entity_type = "task"
    if transcription is not None:
        transcription.interpreted = parsed
        transcription.save(update_fields=["interpreted", "updated_at"])
        _link_transcription(owner, transcription, entity_type, obj)
    from modules.ai.application.agent import citation
    return {"intent": parsed, "entity": citation(entity_type, obj),
            "created": citation(entity_type, obj)}


def create_entity_from_transcription(owner, transcription, data=None):
    """Create + link the note/task a transcription describes.

    Honest STT boundary: a still-pending transcription has no text,
    so this fails unless the caller supplies the text manually
    (``{text: ...}``), which is then stored as the transcript.
    """
    data = data or {}
    if transcription.created_note_id or transcription.created_task_id:
        raise ValidationError({"transcription": [
            "This transcription already created "
            f"{entity_payload(transcription)}; refusing to duplicate."]})
    text = str(data.get("text") or transcription.text or "").strip()
    if not text:
        raise ValidationError({"text": [
            f"Transcription is {transcription.status} with no text "
            f"({transcription.status_reason or 'no STT provider'}); "
            "supply text manually or configure VOICE_STT_PROVIDER."]})
    if data.get("text") and not transcription.text:
        transcription.text = text
        transcription.save(update_fields=["text", "updated_at"])
    result = create_entity_from_text(
        owner, text, kind=data.get("kind"), transcription=transcription)
    transcription.refresh_from_db()
    result["transcription_id"] = str(transcription.id)
    result["linked_entity"] = entity_payload(transcription)
    return result


def link_transcription_to_entity(owner, transcription, entity_type,
                                 entity_id):
    """Link a transcription to an existing note/task (frontend
    /voice/transcriptions/{id}/link/)."""
    from modules.ai.application.agent import citation
    from modules.relations.application import registry
    entity_type = registry.normalize_type(entity_type)
    if entity_type not in ("note", "task"):
        raise ValidationError({"entity_type": [
            "Only note/task can be linked to a transcription."]})
    obj = registry.resolve(owner, entity_type, entity_id)
    _link_transcription(owner, transcription, entity_type, obj)
    transcription.refresh_from_db()
    return {"transcription_id": str(transcription.id),
            "linked_entity": citation(entity_type, obj)}
