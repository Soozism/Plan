"""Entity registry: type name -> model + title/subtitle/search mapping.

Single place that knows every linkable entity type. Models are loaded
lazily via the app registry so relations never imports other modules at
module load (no cycles).
"""
from __future__ import annotations

import uuid

from django.apps import apps
from django.core.exceptions import ValidationError as DjangoValidationError
from django.db.models import Q

from shared.domain.exceptions import NotFoundError, ValidationError

# type -> (app_label, model_name, title_fields, subtitle_fields,
#          search_fields, text_fields)
ENTITY_TYPES = {
    "task": ("planner", "Task", ("title",), ("status", "priority"),
             ("title", "description"), ("description",)),
    "project": ("projects", "Project", ("name",), ("status",),
                ("name", "description"), ("description",)),
    "project_node": ("projects", "ProjectNode", ("name",), ("workflow_stage",),
                     ("name", "description"), ("description",)),
    "goal": ("goals", "Goal", ("title",), ("status",),
             ("title", "description"), ("description",)),
    "key_result": ("goals", "KeyResult", ("title",), ("unit",),
                   ("title", "description"), ("description",)),
    "habit": ("habits", "Habit", ("title",), ("status",),
              ("title", "description"), ("description",)),
    "contact": ("people", "Contact", ("display_name", "first_name"),
                ("relationship_type", "email"),
                ("first_name", "last_name", "display_name", "email"),
                ("description", "notes")),
    "note": ("notes", "Note", ("title",), (),
             ("title", "content"), ("content",)),
    "event": ("planner", "CalendarEvent", ("title",), ("event_type", "location"),
              ("title", "description", "location"), ("description",)),
    "transaction": ("finance", "Transaction", ("description",),
                    ("transaction_type",),
                    ("description", "notes"), ("notes",)),
    "budget": ("finance", "Budget", ("name",), ("period",),
               ("name", "description"), ("description",)),
    "area": ("core", "Area", ("name",), (), ("name",), ()),
    "tag": ("core", "Tag", ("name",), ("kind",), ("name", "description"), ()),
    "category": ("core", "Category", ("name",), (), ("name", "description"), ()),
    "milestone": ("projects", "Milestone", ("title",), ("status",),
                  ("title", "description"), ("description",)),
    "attachment": ("attachments", "Attachment", ("filename",), ("content_type",),
                   ("filename", "description"), ("description",)),
    # Phase 2 types (search 65, involvement, money).
    "payee": ("finance", "Payee", ("name",), ("email",),
              ("name", "email", "phone", "notes"), ("notes",)),
    "account": ("finance", "FinancialAccount", ("name",), ("account_type",),
                ("name", "institution", "description"), ("description",)),
    "interaction": ("people", "Interaction", ("title",), ("interaction_type",),
                    ("title", "description"), ("description",)),
    "contact_event": ("people", "ContactEvent", ("title",), ("event_type", "location"),
                      ("title", "description", "location"), ("description",)),
    "journal_entry": ("finance", "JournalEntry", ("description",), ("status",),
                      ("description", "entry_number"), ("description",)),
    "recurring_transaction": ("finance", "RecurringTransaction", ("name",),
                              ("status",), ("name", "description"),
                              ("description",)),
    "reconciliation": ("finance", "Reconciliation", ("notes",), ("status",),
                       ("notes",), ("notes",)),
    "goal_milestone": ("goals", "Milestone", ("title",), ("status",),
                       ("title", "description"), ("description",)),
    # Phase 3 types (envelopes, capture inbox, contact groups).
    "envelope": ("finance", "Envelope", ("name",), ("kind",),
                 ("name",), ()),
    "finance_category": ("finance", "Category", ("name",),
                         ("category_type",), ("name",), ()),
    "capture": ("core", "CaptureItem", ("text",), ("kind", "status"),
                ("text",), ("text",)),
    "contact_group": ("people", "ContactGroup", ("name",), (),
                      ("name", "description"), ("description",)),
    # Phase 4 types (canvas boards).
    "board": ("relations", "CanvasBoard", ("name",), ("kind",),
              ("name", "description"), ("description",)),
    # Phase 5 types (AI approvals/day plans, voice transcriptions) so
    # they can be linked, cited and audited like any other entity.
    "ai_approval": ("ai", "Approval", ("title",), ("action_type", "status"),
                    ("title", "description"), ("description",)),
    "day_plan": ("ai", "DayPlanProposal", (), ("status",), (), ("narrative",)),
    "transcription": ("voice", "Transcription", ("filename",), ("status",),
                      ("filename", "text"), ("text",)),
}

ALIASES = {
    "calendar_event": "event", "events": "event", "tasks": "task",
    "projects": "project", "goals": "goal", "habits": "habit",
    "contacts": "contact", "person": "contact", "people": "contact",
    "notes": "note", "transactions": "transaction", "budgets": "budget",
    "areas": "area", "tags": "tag", "node": "project_node",
    "projectnode": "project_node", "attachments": "attachment",
    "payees": "payee", "accounts": "account", "interactions": "interaction",
    "contact_events": "contact_event", "events_people": "contact_event",
    "journal_entries": "journal_entry", "journal": "journal_entry",
    "recurring": "recurring_transaction",
    "recurring_transactions": "recurring_transaction",
    "reconciliations": "reconciliation",
    "canvas_board": "board", "canvas": "board", "boards": "board",
    "finance_categories": "finance_category",
}

PICKER_TYPES = ["task", "project", "goal", "habit", "contact", "note", "event"]


def normalize_type(raw) -> str:
    value = str(raw or "").strip().lower()
    return ALIASES.get(value, value)


def model_for(entity_type: str):
    entity_type = normalize_type(entity_type)
    spec = ENTITY_TYPES.get(entity_type)
    if spec is None:
        raise ValidationError(f"Unknown entity_type: {entity_type!r}")
    return apps.get_model(spec[0], spec[1])


def title_of(entity_type: str, obj) -> str:
    spec = ENTITY_TYPES[normalize_type(entity_type)]
    for field in spec[2]:
        value = getattr(obj, field, None)
        if value:
            return str(value)
    return str(obj)


def subtitle_of(entity_type: str, obj) -> str:
    spec = ENTITY_TYPES[normalize_type(entity_type)]
    parts = []
    for field in spec[3]:
        value = getattr(obj, field, None)
        if value:
            parts.append(str(getattr(value, "value", value)))
    if entity_type == "transaction":
        parts.append(f"{obj.amount} {obj.currency_code}")
    if entity_type == "event":
        parts.append(obj.start.isoformat() if obj.start else "")
    return " · ".join(p for p in parts if p)


def text_of(entity_type: str, obj) -> str:
    spec = ENTITY_TYPES[normalize_type(entity_type)]
    return "\n".join(str(getattr(obj, f, "") or "") for f in spec[5])


def ref_of(entity_type: str, obj) -> dict:
    entity_type = normalize_type(entity_type)
    return {
        "type": entity_type,
        "entity_type": entity_type,
        "id": str(obj.id),
        "entity_id": str(obj.id),
        "title": title_of(entity_type, obj),
        "subtitle": subtitle_of(entity_type, obj),
    }


def owned_queryset(owner, entity_type: str):
    model = model_for(entity_type)
    qs = model.objects.filter(owner=owner)
    if hasattr(model, "is_deleted"):
        qs = qs.filter(is_deleted=False)
    return qs


def resolve(owner, entity_type: str, entity_id, *, required: bool = True):
    """Return the owned, non-deleted entity or None / raise NotFound."""
    entity_type = normalize_type(entity_type)
    model_for(entity_type)  # validates type
    try:
        entity_id = uuid.UUID(str(entity_id))
    except (ValueError, TypeError, AttributeError):
        if required:
            raise NotFoundError(f"{entity_type} not found")
        return None
    try:
        obj = owned_queryset(owner, entity_type).filter(id=entity_id).first()
    except (DjangoValidationError, ValueError):
        obj = None
    if obj is None and required:
        raise NotFoundError(f"{entity_type} not found")
    return obj


def search_entities(owner, query: str = "", types=None, limit: int = 50) -> list[dict]:
    """Picker search across entity types; exact-title hits first."""
    types = [normalize_type(t) for t in (types or PICKER_TYPES)]
    types = [t for t in types if t in ENTITY_TYPES]
    query = (query or "").strip()
    results = []
    per_type = max(5, limit // max(1, len(types)) + 5)
    for entity_type in types:
        spec = ENTITY_TYPES[entity_type]
        qs = owned_queryset(owner, entity_type)
        if query:
            condition = Q()
            for field in spec[4]:
                condition |= Q(**{f"{field}__icontains": query})
            qs = qs.filter(condition)
        for obj in qs[:per_type]:
            ref = ref_of(entity_type, obj)
            ref["_exact"] = bool(query) and ref["title"].lower() == query.lower()
            ref["_prefix"] = bool(query) and ref["title"].lower().startswith(query.lower())
            results.append(ref)
    results.sort(key=lambda r: (not r["_exact"], not r["_prefix"], r["title"].lower()))
    for ref in results:
        ref.pop("_exact"), ref.pop("_prefix")
    return results[:limit]


def find_by_title(owner, title: str, entity_type: str | None = None):
    """Resolve a [[mention]] title to (type, obj); exact case-insensitive."""
    title = (title or "").strip()
    if not title:
        return None
    types = [normalize_type(entity_type)] if entity_type else PICKER_TYPES + [
        "project_node", "transaction", "budget", "area",
    ]
    for candidate in types:
        if candidate not in ENTITY_TYPES:
            continue
        spec = ENTITY_TYPES[candidate]
        for field in spec[2]:
            obj = owned_queryset(owner, candidate).filter(
                **{f"{field}__iexact": title}
            ).first()
            if obj is not None:
                return candidate, obj
        if candidate == "contact":
            obj = owned_queryset(owner, candidate).filter(
                first_name__iexact=title.split(" ")[0],
                last_name__iexact=" ".join(title.split(" ")[1:]),
            ).first() if " " in title else None
            if obj is not None:
                return candidate, obj
    return None
