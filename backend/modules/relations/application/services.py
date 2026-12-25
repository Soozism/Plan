"""Link + activity application services (features 2 and 7)."""
from __future__ import annotations

import re
import uuid
from datetime import timedelta

from django.db import transaction
from django.utils import timezone

from modules.relations.application import registry
from modules.relations.infrastructure.models import ActivityEvent, Link
from shared.domain.exceptions import ConflictError, NotFoundError, ValidationError

RELATION_TYPES = [c[0] for c in Link.RelationType.choices]


def record_activity(owner, verb, entity_type, entity_id, title="", detail="",
                    metadata=None, dedupe_seconds=2):
    """Write an ActivityEvent; dedupe identical writes in a short window
    (signal + event-bus subscriber can both fire for one change)."""
    entity_type = registry.normalize_type(entity_type)
    if dedupe_seconds:
        since = timezone.now() - timedelta(seconds=dedupe_seconds)
        if ActivityEvent.objects.filter(
            owner=owner, verb=verb, entity_type=entity_type,
            entity_id=entity_id, created_at__gte=since, is_deleted=False,
        ).exists():
            return None
    return ActivityEvent.objects.create(
        owner=owner, verb=verb, entity_type=entity_type, entity_id=entity_id,
        entity_title=(title or "")[:500], detail=(detail or "")[:500],
        metadata=metadata or {},
    )


def _would_cycle(owner, source_type, source_id, target_type, target_id) -> bool:
    """True if adding source -blocks-> target closes a blocks cycle."""
    adjacency: dict[tuple, list[tuple]] = {}
    for link in Link.objects.filter(
        owner=owner, relation_type="blocks", is_deleted=False
    ).values("source_type", "source_id", "target_type", "target_id"):
        adjacency.setdefault((link["source_type"], link["source_id"]), []).append(
            (link["target_type"], link["target_id"])
        )
    start, goal = (target_type, target_id), (source_type, source_id)
    stack, seen = [start], set()
    while stack:
        node = stack.pop()
        if node == goal:
            return True
        if node in seen:
            continue
        seen.add(node)
        stack.extend(adjacency.get(node, []))
    return False


@transaction.atomic
def create_link(owner, source_type, source_id, target_type, target_id,
                relation_type="related", *, record=True, role="",
                metadata=None):
    """Validate both ends exist + are owned, prevent blocks cycles.

    Idempotent: re-creating an existing (or soft-deleted) edge returns it.
    """
    source_type = registry.normalize_type(source_type)
    target_type = registry.normalize_type(target_type)
    if relation_type not in RELATION_TYPES:
        raise ValidationError(f"Unknown relation_type: {relation_type!r}")
    source = registry.resolve(owner, source_type, source_id)
    target = registry.resolve(owner, target_type, target_id)
    if source_type == target_type and str(source.id) == str(target.id):
        raise ValidationError("An entity cannot link to itself")
    existing = Link.objects.filter(
        owner=owner, source_type=source_type, source_id=source.id,
        target_type=target_type, target_id=target.id,
        relation_type=relation_type,
    ).first()
    if existing is not None:
        if role and existing.role != role:
            existing.role = role
            existing.save(update_fields=["role", "updated_at"])
        if existing.is_deleted:
            existing.is_deleted = False
            existing.deleted_at = None
            existing.save(update_fields=["is_deleted", "deleted_at", "updated_at"])
        return existing, False
    if relation_type == "blocks" and _would_cycle(
        owner, source_type, source.id, target_type, target.id
    ):
        raise ConflictError("blocks link would create a cycle")
    link = Link.objects.create(
        owner=owner, source_type=source_type, source_id=source.id,
        target_type=target_type, target_id=target.id,
        relation_type=relation_type, role=role or "",
        metadata=metadata or {},
    )
    if record:
        record_activity(
            owner, "link_created", source_type, source.id,
            title=registry.title_of(source_type, source),
            detail=f"{relation_type} → {registry.title_of(target_type, target)}",
            metadata={"link_id": str(link.id), "relation_type": relation_type,
                      "target_type": target_type, "target_id": str(target.id)},
            dedupe_seconds=0,
        )
    return link, True


def delete_link(owner, link_id):
    try:
        link = Link.objects.filter(
            owner=owner, id=uuid.UUID(str(link_id)), is_deleted=False
        ).first()
    except (ValueError, TypeError):
        link = None
    if link is None:
        raise NotFoundError("Link not found")
    link.delete()  # soft
    return link


def link_payload(owner, link: Link) -> dict:
    source = registry.resolve(owner, link.source_type, link.source_id, required=False)
    target = registry.resolve(owner, link.target_type, link.target_id, required=False)
    return {
        "id": str(link.id),
        "relation_type": link.relation_type,
        "role": getattr(link, "role", "") or "",
        "metadata": getattr(link, "metadata", {}) or {},
        "source_type": link.source_type,
        "source_id": str(link.source_id),
        "source_title": registry.title_of(link.source_type, source) if source else "",
        "source": registry.ref_of(link.source_type, source) if source else None,
        "target_type": link.target_type,
        "target_id": str(link.target_id),
        "target_title": registry.title_of(link.target_type, target) if target else "",
        "target": registry.ref_of(link.target_type, target) if target else None,
        "created_at": link.created_at.isoformat() if link.created_at else None,
    }


def links_for_entity(owner, entity_type, entity_id) -> dict:
    """Incoming + outgoing links, grouped by direction and relation."""
    entity_type = registry.normalize_type(entity_type)
    entity = registry.resolve(owner, entity_type, entity_id)
    outgoing = Link.objects.filter(
        owner=owner, source_type=entity_type, source_id=entity.id, is_deleted=False
    )
    incoming = Link.objects.filter(
        owner=owner, target_type=entity_type, target_id=entity.id, is_deleted=False
    )
    out_payload = [link_payload(owner, link) for link in outgoing]
    in_payload = [link_payload(owner, link) for link in incoming]

    def grouped(payloads):
        groups: dict[str, list] = {}
        for payload in payloads:
            groups.setdefault(payload["relation_type"], []).append(payload)
        return groups

    return {
        "entity": registry.ref_of(entity_type, entity),
        "outgoing": out_payload,
        "incoming": in_payload,
        "grouped": {"outgoing": grouped(out_payload), "incoming": grouped(in_payload)},
    }


def replace_links(owner, source_type, source_id, relation_type, targets):
    """Replace outgoing links of one relation type to given (type, id)s.

    Used by task payloads (contact_ids/note_ids/habit_id): an explicit
    list in the payload is the new full set for that relation+type.
    """
    source_type = registry.normalize_type(source_type)
    source = registry.resolve(owner, source_type, source_id)
    wanted = []
    for target_type, target_id in targets:
        target_type = registry.normalize_type(target_type)
        target = registry.resolve(owner, target_type, target_id)
        wanted.append((target_type, target.id))
    existing = Link.objects.filter(
        owner=owner, source_type=source_type, source_id=source.id,
        relation_type=relation_type, is_deleted=False,
    )
    wanted_set = set(wanted)
    for link in existing:
        if (link.target_type, link.target_id) in wanted_set and \
                all(link.target_type == t for t, _ in wanted):
            continue
        # Only prune links whose target type is being replaced.
        if any(link.target_type == t for t, _ in wanted) or not wanted:
            link.delete()
    for target_type, target_id in wanted:
        create_link(owner, source_type, source.id, target_type, target_id,
                    relation_type)


# --- Mentions / backlinks (feature 6) ---------------------------------------

MENTION_RE = re.compile(r"\[\[([^\[\]|]+)(?:\|[^\]]*)?\]\]")


def parse_mentions(text: str):
    """Yield (entity_type|None, title) for [[Title]] / [[type:Title]]."""
    for match in MENTION_RE.finditer(text or ""):
        raw = match.group(1).strip()
        if ":" in raw:
            maybe_type, _, title = raw.partition(":")
            if registry.normalize_type(maybe_type) in registry.ENTITY_TYPES:
                yield registry.normalize_type(maybe_type), title.strip()
                continue
        yield None, raw


@transaction.atomic
def sync_mentions(owner, source_type, source_obj):
    """Rebuild ``mentions`` links from the source entity's text fields."""
    source_type = registry.normalize_type(source_type)
    text = registry.text_of(source_type, source_obj)
    wanted = set()
    for entity_type, title in parse_mentions(text):
        found = registry.find_by_title(owner, title, entity_type)
        if found is None:
            continue
        target_type, target = found
        if target_type == source_type and target.id == source_obj.id:
            continue
        wanted.add((target_type, target.id))
    existing = Link.objects.filter(
        owner=owner, source_type=source_type, source_id=source_obj.id,
        relation_type="mentions", is_deleted=False,
    )
    for link in existing:
        if (link.target_type, link.target_id) not in wanted:
            link.delete()
    for target_type, target_id in wanted:
        create_link(owner, source_type, source_obj.id, target_type, target_id,
                    "mentions", record=False)
    return wanted


def _snippet(text: str, needle: str, width: int = 160) -> str:
    text = " ".join((text or "").split())
    index = text.lower().find(needle.lower())
    if index < 0:
        return text[:width]
    start = max(0, index - width // 3)
    end = min(len(text), index + len(needle) + width // 3)
    prefix = "…" if start else ""
    suffix = "…" if end < len(text) else ""
    return f"{prefix}{text[start:end]}{suffix}"


def backlinks(owner, entity_type, entity_id) -> list[dict]:
    entity_type = registry.normalize_type(entity_type)
    entity = registry.resolve(owner, entity_type, entity_id)
    title = registry.title_of(entity_type, entity)
    rows = []
    links = Link.objects.filter(
        owner=owner, target_type=entity_type, target_id=entity.id,
        relation_type="mentions", is_deleted=False,
    ).order_by("-created_at")
    for link in links:
        source = registry.resolve(owner, link.source_type, link.source_id,
                                  required=False)
        if source is None:
            continue
        rows.append({
            "id": str(link.id),
            "source_type": link.source_type,
            "source_id": str(link.source_id),
            "source_title": registry.title_of(link.source_type, source),
            "source": registry.ref_of(link.source_type, source),
            "snippet": _snippet(registry.text_of(link.source_type, source), title),
            "created_at": link.created_at.isoformat() if link.created_at else None,
        })
    return rows


def unlinked_mentions(owner, entity_type, entity_id) -> list[dict]:
    """Known entity names appearing in the text without a [[link]]."""
    entity_type = registry.normalize_type(entity_type)
    entity = registry.resolve(owner, entity_type, entity_id)
    text = registry.text_of(entity_type, entity)
    if not text:
        return []
    linked = {
        (link.target_type, str(link.target_id))
        for link in Link.objects.filter(
            owner=owner, source_type=entity_type, source_id=entity.id,
            is_deleted=False,
        )
    }
    mentioned_titles = {title.lower() for _, title in parse_mentions(text)}
    suggestions = []
    lowered = text.lower()
    for candidate_type in registry.PICKER_TYPES:
        for obj in registry.owned_queryset(owner, candidate_type)[:500]:
            if candidate_type == entity_type and obj.id == entity.id:
                continue
            title = registry.title_of(candidate_type, obj)
            if len(title) < 3 or title.lower() in mentioned_titles:
                continue
            if (candidate_type, str(obj.id)) in linked:
                continue
            if title.lower() in lowered:
                ref = registry.ref_of(candidate_type, obj)
                ref["snippet"] = _snippet(text, title)
                suggestions.append(ref)
    return suggestions


def activity_payload(event: ActivityEvent) -> dict:
    return {
        "id": str(event.id),
        "verb": event.verb,
        "action": event.verb,
        "entity_type": event.entity_type,
        "entity_id": str(event.entity_id),
        "title": event.entity_title,
        "entity_title": event.entity_title,
        "detail": event.detail,
        "metadata": event.metadata or {},
        "created_at": event.created_at.isoformat() if event.created_at else None,
        "occurred_at": event.created_at.isoformat() if event.created_at else None,
    }
