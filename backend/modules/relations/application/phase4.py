"""Phase 4: canvas boards (24), estimate bias (33), habit shrink (45),
Age of Money / Sankey / treemap (54), small rule engine (59),
notification intelligence helpers (61), DailySummary correlation +
heatmap (66), weekly plan-adherence score (67).

Conventions inherited from phases 1-3: money is IRR decimal strings,
dates are stored Gregorian with computed Jalali labels, the Jalali
week is Saturday-Friday, rollups are computed on read, and every
generator is idempotent (Notification.dedupe_key / RuleRun.dedupe_key).
Cross-module models are loaded lazily via the app registry.
"""
from __future__ import annotations

import hashlib
import math
import statistics
import uuid
from collections import defaultdict, deque
from datetime import date, datetime, time, timedelta
from decimal import Decimal

from django.apps import apps
from django.db import transaction
from django.db.models import Q, Sum
from django.utils import timezone

from modules.relations.application import phase2, phase3, registry, services
from modules.relations.application.phase3 import _iso, _money, parse_date
from modules.relations.infrastructure.models import (
    AutomationRule, BoardCard, BoardEdge, CanvasBoard, Link, RuleRun)
from shared.domain.exceptions import (
    ConflictError, NotFoundError, ValidationError)
from shared.utilities.jalali import (
    MONTH_NAMES_FA, from_jalali, jalali_dict, jalali_month_length,
    to_jalali, week_start_saturday, weekday_index_saturday)

__all__ = ["parse_date"]


def _m(app, name):
    return apps.get_model(app, name)


def _dec(value) -> Decimal:
    try:
        return Decimal(str(value))
    except Exception:
        raise ValidationError(f"Invalid amount: {value!r}")


def _float(value, field, default=None):
    if value is None or value == "":
        return default
    try:
        return float(value)
    except (TypeError, ValueError):
        raise ValidationError(f"{field} must be a number")


def _int(value, field, default=None):
    if value is None or value == "":
        return default
    try:
        return int(float(value)) if isinstance(value, str) else int(value)
    except (TypeError, ValueError):
        raise ValidationError(f"{field} must be an integer")


def _bool(value, default=False):
    if value is None:
        return default
    if isinstance(value, bool):
        return value
    return str(value).strip().lower() in ("true", "1", "yes", "on")


def _notify(owner, **kwargs):
    from modules.notifications.application.services import notify
    return notify(owner, **kwargs)


def _settings(owner):
    return phase2.user_settings(owner)


# =====================================================================
# 24. Canvas boards / cards / edges
# =====================================================================

BOARD_KINDS = ("strategy", "project", "life", "custom")
# Edge relation vocabulary = Link vocabulary; dependency aliases fold
# into blocks (source must finish before target can start).
EDGE_ALIASES = {"dependency": "blocks", "depends_on": "blocks",
                "depend": "blocks", "next": "blocks", "feeds": "serves"}
DONE_STATUSES = {"done", "completed", "complete", "archived"}


def _normalize_relation(raw):
    value = str(raw or "related").strip().lower()
    value = EDGE_ALIASES.get(value, value)
    if value not in services.RELATION_TYPES:
        raise ValidationError(f"Unknown relation_type: {raw!r}")
    return value


def _resolve_board(owner, board_id):
    try:
        board_id = uuid.UUID(str(board_id))
    except (ValueError, TypeError):
        raise NotFoundError("board not found")
    board = CanvasBoard.objects.for_owner(owner).filter(id=board_id).first()
    if board is None:
        raise NotFoundError("board not found")
    return board


def _resolve_card(owner, card_id, board=None):
    try:
        card_id = uuid.UUID(str(card_id))
    except (ValueError, TypeError):
        raise NotFoundError("card not found")
    qs = BoardCard.objects.for_owner(owner)
    if board is not None:
        qs = qs.filter(board=board)
    card = qs.filter(id=card_id).first()
    if card is None:
        raise NotFoundError("card not found")
    return card


def _resolve_edge(owner, edge_id, board=None):
    try:
        edge_id = uuid.UUID(str(edge_id))
    except (ValueError, TypeError):
        raise NotFoundError("edge not found")
    qs = BoardEdge.objects.for_owner(owner)
    if board is not None:
        qs = qs.filter(board=board)
    edge = qs.filter(id=edge_id).first()
    if edge is None:
        raise NotFoundError("edge not found")
    return edge


def _live_entity(owner, card):
    """(entity_type, obj|None) for a live card; None obj = deleted."""
    if not card.entity_type or not card.entity_id:
        return "", None
    entity_type = registry.normalize_type(card.entity_type)
    if entity_type not in registry.ENTITY_TYPES:
        return entity_type, None
    return entity_type, registry.resolve(
        owner, entity_type, card.entity_id, required=False)


def _entity_live_fields(owner, entity_type, obj):
    """Status snapshot read live from the entity (never stored)."""
    fields = {"status": getattr(obj, "status", "") or ""}
    if entity_type == "task":
        fields.update({
            "horizon": obj.horizon, "priority": obj.priority,
            "due_date": _iso(obj.due_date),
            "jalali_due": jalali_dict(obj.due_date.date())["label"]
            if obj.due_date else None,
            "is_overdue": bool(obj.is_overdue),
            "project_id": str(obj.project_id) if obj.project_id else None,
            "goal_id": str(obj.goal_id) if obj.goal_id else None,
            "estimate_minutes": int(obj.estimated_duration.total_seconds()
                                    // 60) if obj.estimated_duration
            else None,
        })
    elif entity_type == "project":
        from modules.relations.application.rollups import project_rollup
        rollup = project_rollup(owner, obj)
        fields.update({
            "progress_percent": rollup["progress_percent"],
            "target_date": _iso(obj.target_date),
            "outcome": getattr(obj, "outcome", "") or "",
        })
    elif entity_type == "goal":
        progress = phase2.goal_progress(owner, obj)
        fields.update({
            "health": phase2.goal_health(owner, obj),
            "progress_percent": progress["percent"],
            "target_date": _iso(obj.target_date),
            "outcome": getattr(obj, "outcome", "") or "",
        })
    elif entity_type == "habit":
        fields.update({
            "strength": round(phase2.habit_strength(owner, obj), 3),
            "kind": obj.kind, "cue": obj.cue,
            "routine_stack": obj.routine_stack,
        })
    elif entity_type == "contact":
        fields.update(phase2.contact_cadence(owner, obj))
    elif entity_type == "note":
        fields.update({"para_bucket": obj.para_bucket,
                       "is_archived": bool(obj.archived_at),
                       "status": "archived" if obj.archived_at else "open"})
    elif entity_type == "milestone":
        fields.update({"due_date": _iso(obj.due_date)})
    elif entity_type == "project_node":
        fields.update({"status": obj.workflow_stage,
                       "workflow_stage": obj.workflow_stage})
    elif entity_type == "envelope":
        from modules.relations.application.phase3_finance import (
            envelope_payload)
        payload = envelope_payload(owner, obj)
        fields.update({"status": payload["funding_status"],
                       "balance": payload["balance"],
                       "percent_funded": payload["percent_funded"]})
    return fields


def _card_is_done(owner, card, live_cache=None):
    if live_cache is not None and card.id in live_cache:
        return live_cache[card.id][1]
    entity_type, obj = _live_entity(owner, card)
    if obj is None:
        # Free-text card: done flag lives in metadata; deleted entity
        # counts as done so it cannot block the path forever.
        done = bool((card.metadata or {}).get("done")) \
            if not card.entity_id else True
        return done
    if entity_type == "task":
        return obj.status == "done"
    if entity_type in ("project", "goal", "milestone", "goal_milestone"):
        return obj.status == "completed"
    if entity_type == "project_node":
        return obj.workflow_stage == "done"
    if entity_type == "note":
        return bool(obj.archived_at)
    if entity_type == "habit":
        Record = _m("habits", "HabitCompletionRecord")
        return Record.objects.filter(
            owner=owner, habit=obj, is_deleted=False,
            completion_date=timezone.localdate(),
            status="completed").exists()
    status = str(getattr(obj, "status", "") or "").lower()
    return status in DONE_STATUSES


def _board_graph(owner, board):
    """Cards/edges with dependency state computed once per read."""
    cards = list(board.cards.filter(is_deleted=False).order_by(
        "z_index", "created_at"))
    edges = list(board.edges.filter(is_deleted=False).select_related(
        "source_card", "target_card", "link"))
    done = {card.id: _card_is_done(owner, card) for card in cards}
    predecessors = defaultdict(list)   # card_id -> [card_id] via blocks
    successors = defaultdict(list)
    for edge in edges:
        if edge.relation_type == "blocks":
            predecessors[edge.target_card_id].append(edge.source_card_id)
            successors[edge.source_card_id].append(edge.target_card_id)
    blocked_by = {
        card.id: [str(pid) for pid in predecessors.get(card.id, [])
                  if not done.get(pid, True)]
        for card in cards}
    return cards, edges, done, predecessors, successors, blocked_by


def card_payload(owner, card, graph=None):
    if graph is None:
        graph = _board_graph(owner, card.board)
    _, _, done, predecessors, successors, blocked_by = graph
    entity_type, obj = _live_entity(owner, card)
    live = None
    title = card.title
    subtitle = ""
    if obj is not None:
        ref = registry.ref_of(entity_type, obj)
        title = ref["title"]
        subtitle = ref["subtitle"]
        live = {"entity": ref, **_entity_live_fields(owner, entity_type, obj)}
    is_done = done.get(card.id, False)
    blocked = blocked_by.get(card.id, [])
    return {
        "id": str(card.id), "board_id": str(card.board_id),
        "entity_type": entity_type or None,
        "entity_id": str(card.entity_id) if card.entity_id else None,
        "is_live": obj is not None,
        "entity_deleted": bool(card.entity_id and obj is None),
        "title": title, "subtitle": subtitle, "body": card.body,
        "x": card.x, "y": card.y, "width": card.width,
        "height": card.height, "z_index": card.z_index,
        "color": card.color, "collapsed": card.collapsed,
        "position": {"x": card.x, "y": card.y},
        "size": {"width": card.width, "height": card.height},
        "is_done": is_done, "done": is_done,
        "is_blocked": bool(blocked) and not is_done,
        "blocked_by": blocked,
        "depends_on": [str(p) for p in predecessors.get(card.id, [])],
        "frees": [str(s) for s in successors.get(card.id, [])],
        "next_cards": [str(s) for s in successors.get(card.id, [])],
        "live": live,
        "entity": live["entity"] if live else None,
        "status": live["status"] if live else
        ("done" if is_done else "open"),
        "metadata": card.metadata or {},
        "created_at": _iso(card.created_at),
        "updated_at": _iso(card.updated_at),
    }


def edge_payload(owner, edge, graph=None, cards_by_id=None):
    if cards_by_id is None:
        cards = graph[0] if graph else list(
            edge.board.cards.filter(is_deleted=False))
        cards_by_id = {c.id: c for c in cards}
    source = cards_by_id.get(edge.source_card_id)
    target = cards_by_id.get(edge.target_card_id)
    convertible = bool(
        source and target and source.entity_id and target.entity_id
        and not edge.link_id)
    return {
        "id": str(edge.id), "board_id": str(edge.board_id),
        "source_card_id": str(edge.source_card_id),
        "target_card_id": str(edge.target_card_id),
        "source": str(edge.source_card_id),
        "target": str(edge.target_card_id),
        "label": edge.label, "relation_type": edge.relation_type,
        "link_id": str(edge.link_id) if edge.link_id else None,
        "converted": bool(edge.link_id),
        "convertible": convertible,
        "metadata": edge.metadata or {},
        "created_at": _iso(edge.created_at),
        "updated_at": _iso(edge.updated_at),
    }


def conversion_suggestions(owner, board, graph=None):
    """Save-time suggestion: edges between two live cards that are not
    yet real Links (24). Free-text cards cannot convert."""
    if graph is None:
        graph = _board_graph(owner, board)
    cards, edges = graph[0], graph[1]
    cards_by_id = {c.id: c for c in cards}
    suggestions = []
    for edge in edges:
        source = cards_by_id.get(edge.source_card_id)
        target = cards_by_id.get(edge.target_card_id)
        if not source or not target or edge.link_id:
            continue
        if not source.entity_id or not target.entity_id:
            continue
        s_type, s_obj = _live_entity(owner, source)
        t_type, t_obj = _live_entity(owner, target)
        if s_obj is None or t_obj is None:
            continue
        suggestions.append({
            "edge_id": str(edge.id), "board_id": str(board.id),
            "relation_type": edge.relation_type, "label": edge.label,
            "source": registry.ref_of(s_type, s_obj),
            "target": registry.ref_of(t_type, t_obj),
            "message": (
                f"تبدیل یال «{edge.label or edge.relation_type}» به رابطه "
                f"واقعی {edge.relation_type} بین "
                f"«{registry.title_of(s_type, s_obj)}» و "
                f"«{registry.title_of(t_type, t_obj)}»؟"),
            "action": {
                "type": "convert_edge", "label": "تبدیل به رابطه واقعی",
                "method": "POST",
                "endpoint": f"/relations/canvas/boards/{board.id}"
                            f"/edges/{edge.id}/convert/",
            },
        })
    return suggestions


def board_payload(owner, board, *, detail=True):
    payload = {
        "id": str(board.id), "name": board.name, "title": board.name,
        "description": board.description, "kind": board.kind,
        "area_id": str(board.area_id) if board.area_id else None,
        "is_archived": board.is_archived,
        "viewport": board.viewport or {},
        "created_at": _iso(board.created_at),
        "updated_at": _iso(board.updated_at),
    }
    graph = _board_graph(owner, board)
    cards, edges, done, _, _, blocked_by = graph
    payload["card_count"] = len(cards)
    payload["edge_count"] = len(edges)
    payload["done_count"] = sum(1 for v in done.values() if v)
    payload["blocked_count"] = sum(
        1 for c in cards if blocked_by.get(c.id) and not done.get(c.id))
    payload["progress_percent"] = round(
        100 * payload["done_count"] / len(cards), 1) if cards else 0
    if detail:
        cards_by_id = {c.id: c for c in cards}
        payload["cards"] = [card_payload(owner, c, graph) for c in cards]
        payload["edges"] = [edge_payload(owner, e, graph, cards_by_id)
                            for e in edges]
        payload["suggestions"] = conversion_suggestions(owner, board, graph)
        payload["conversion_suggestions"] = payload["suggestions"]
    return payload


def list_boards(owner, *, include_archived=False):
    qs = CanvasBoard.objects.for_owner(owner)
    if not include_archived:
        qs = qs.filter(is_archived=False)
    return [board_payload(owner, b, detail=False)
            for b in qs.order_by("-updated_at")[:200]]


def _board_write(owner, board, data):
    if "name" in data or "title" in data:
        name = str(data.get("name") or data.get("title") or "").strip()
        if not name:
            raise ValidationError("name is required")
        board.name = name[:300]
    if "description" in data:
        board.description = str(data.get("description") or "")
    if "kind" in data:
        if data["kind"] not in BOARD_KINDS:
            raise ValidationError(f"Unknown board kind: {data['kind']!r}")
        board.kind = data["kind"]
    if "area_id" in data or "area" in data:
        area_id = data.get("area_id", data.get("area"))
        if area_id:
            board.area = registry.resolve(owner, "area", area_id)
        else:
            board.area = None
    if "is_archived" in data:
        board.is_archived = _bool(data["is_archived"])
    if "viewport" in data:
        if not isinstance(data["viewport"], dict):
            raise ValidationError("viewport must be an object")
        board.viewport = data["viewport"]
    return board


def create_board(owner, data):
    data = data or {}
    name = str(data.get("name") or data.get("title") or "").strip()
    if not name:
        raise ValidationError("name is required")
    board = CanvasBoard(owner=owner, name=name[:300])
    _board_write(owner, board, data)
    board.save()
    # Optional inline cards/edges so a strategy map can be created in
    # one save; the response carries conversion suggestions (24).
    card_map = {}
    for index, card_data in enumerate(data.get("cards") or []):
        card = create_card(owner, board, card_data, _payload=False)
        key = card_data.get("key") or card_data.get("client_id") \
            or str(index)
        card_map[str(key)] = card
        card_map[str(card.id)] = card
    for edge_data in data.get("edges") or []:
        edge_data = dict(edge_data)
        for side in ("source", "target"):
            ref = edge_data.get(f"{side}_card_id") or edge_data.get(side) \
                or edge_data.get(f"{side}_key")
            if ref is not None and str(ref) in card_map:
                edge_data[f"{side}_card_id"] = str(card_map[str(ref)].id)
        create_edge(owner, board, edge_data, _payload=False)
    if _bool(data.get("convert_edges")):
        convert_all_edges(owner, board)
    services.record_activity(
        owner, "board_created", "board", board.id, title=board.name,
        dedupe_seconds=0)
    return board_payload(owner, board)


def update_board(owner, board_id, data):
    board = _resolve_board(owner, board_id)
    _board_write(owner, board, data or {})
    board.save()
    return board_payload(owner, board)


def delete_board(owner, board_id):
    board = _resolve_board(owner, board_id)
    for card in board.cards.filter(is_deleted=False):
        card.delete()
    for edge in board.edges.filter(is_deleted=False):
        edge.delete()
    board.delete()


def _card_write(owner, card, data):
    if "entity_type" in data or "entity_id" in data or "type" in data:
        entity_type = registry.normalize_type(
            data.get("entity_type") or data.get("type")
            or card.entity_type)
        entity_id = data.get("entity_id", card.entity_id)
        if entity_id:
            obj = registry.resolve(owner, entity_type, entity_id)
            card.entity_type, card.entity_id = entity_type, obj.id
        else:
            card.entity_type, card.entity_id = "", None
    for field in ("title", "body", "color"):
        if field in data:
            setattr(card, field, str(data.get(field) or ""))
    position = data.get("position") or {}
    size = data.get("size") or {}
    for field, source in (("x", position), ("y", position),
                          ("width", size), ("height", size)):
        if field in data:
            setattr(card, field, _float(data[field], field, 0))
        elif field in source:
            setattr(card, field, _float(source[field], field, 0))
    if "z_index" in data:
        card.z_index = _int(data["z_index"], "z_index", 0)
    if "collapsed" in data:
        card.collapsed = _bool(data["collapsed"])
    if "metadata" in data:
        if not isinstance(data["metadata"], dict):
            raise ValidationError("metadata must be an object")
        card.metadata = {**(card.metadata or {}), **data["metadata"]}
    if "done" in data and not card.entity_id:
        card.metadata = {**(card.metadata or {}),
                         "done": _bool(data["done"])}
    return card


def create_card(owner, board, data, *, _payload=True):
    data = data or {}
    card = BoardCard(owner=owner, board=board)
    _card_write(owner, card, data)
    if not card.entity_id and not card.title.strip():
        raise ValidationError(
            "card needs entity_type+entity_id or a title")
    if card.entity_id:
        existing = BoardCard.objects.for_owner(owner).filter(
            board=board, entity_type=card.entity_type,
            entity_id=card.entity_id).first()
        if existing is not None:
            raise ConflictError("entity already has a card on this board")
    card.save()
    return card_payload(owner, card) if _payload else card


def update_card(owner, card_id, data, board=None):
    card = _resolve_card(owner, card_id, board)
    _card_write(owner, card, data or {})
    card.save()
    return card_payload(owner, card)


def delete_card(owner, card_id, board=None):
    card = _resolve_card(owner, card_id, board)
    BoardEdge.objects.for_owner(owner).filter(
        Q(source_card=card) | Q(target_card=card)).update(
        is_deleted=True, deleted_at=timezone.now())
    card.delete()


def create_edge(owner, board, data, *, _payload=True):
    data = data or {}
    source = _resolve_card(
        owner, data.get("source_card_id") or data.get("source")
        or data.get("from_card_id"), board)
    target = _resolve_card(
        owner, data.get("target_card_id") or data.get("target")
        or data.get("to_card_id"), board)
    if source.id == target.id:
        raise ValidationError("an edge cannot connect a card to itself")
    relation = _normalize_relation(
        data.get("relation_type") or data.get("type"))
    existing = BoardEdge.objects.for_owner(owner).filter(
        board=board, source_card=source, target_card=target,
        relation_type=relation).first()
    if existing is not None:
        if data.get("label"):
            existing.label = str(data["label"])[:300]
            existing.save(update_fields=["label", "updated_at"])
        edge = existing
    else:
        edge = BoardEdge.objects.create(
            owner=owner, board=board, source_card=source,
            target_card=target, relation_type=relation,
            label=str(data.get("label") or "")[:300],
            metadata=data.get("metadata") or {})
    if _bool(data.get("convert")):
        convert_edge(owner, edge)
        edge.refresh_from_db()
    if not _payload:
        return edge
    payload = edge_payload(owner, edge)
    payload["suggestions"] = conversion_suggestions(owner, board)
    return payload


def update_edge(owner, edge_id, data, board=None):
    edge = _resolve_edge(owner, edge_id, board)
    data = data or {}
    if "label" in data:
        edge.label = str(data.get("label") or "")[:300]
    if "relation_type" in data or "type" in data:
        edge.relation_type = _normalize_relation(
            data.get("relation_type") or data.get("type"))
    if "metadata" in data and isinstance(data["metadata"], dict):
        edge.metadata = {**(edge.metadata or {}), **data["metadata"]}
    edge.save()
    return edge_payload(owner, edge)


def delete_edge(owner, edge_id, board=None):
    _resolve_edge(owner, edge_id, board).delete()


def convert_edge(owner, edge, relation_type=None):
    """Convert a canvas edge into a real typed Link (24)."""
    source, target = edge.source_card, edge.target_card
    if not source.entity_id or not target.entity_id:
        raise ValidationError(
            "only edges between two live entity cards can convert")
    relation = _normalize_relation(relation_type or edge.relation_type)
    link, created = services.create_link(
        owner, source.entity_type, source.entity_id,
        target.entity_type, target.entity_id, relation,
        metadata={"board_id": str(edge.board_id),
                  "edge_id": str(edge.id), "label": edge.label})
    edge.link = link
    edge.relation_type = relation
    edge.save(update_fields=["link", "relation_type", "updated_at"])
    return link, created


def convert_edge_payload(owner, edge_id, data=None, board=None):
    edge = _resolve_edge(owner, edge_id, board)
    link, created = convert_edge(
        owner, edge, (data or {}).get("relation_type"))
    return {"edge": edge_payload(owner, edge),
            "link": services.link_payload(owner, link),
            "link_id": str(link.id), "created": created,
            "converted": True}


def convert_all_edges(owner, board):
    converted, skipped = [], []
    for suggestion in conversion_suggestions(owner, board):
        edge = _resolve_edge(owner, suggestion["edge_id"], board)
        try:
            link, _ = convert_edge(owner, edge)
            converted.append({"edge_id": str(edge.id),
                              "link_id": str(link.id)})
        except (ConflictError, ValidationError, NotFoundError) as exc:
            skipped.append({"edge_id": str(edge.id),
                            "error": str(exc)})
    return {"converted": converted, "skipped": skipped,
            "converted_count": len(converted)}


def save_board(owner, board_id, data):
    """Bulk save: positions/sizes/viewport (+ optional new cards/edges).

    The response always carries conversion suggestions for edges that
    are not real Links yet; ``convert_edges=true`` converts them all.
    """
    board = _resolve_board(owner, board_id)
    data = data or {}
    _board_write(owner, board, data)
    board.save()
    with transaction.atomic():
        for card_data in data.get("cards") or []:
            card_id = card_data.get("id") or card_data.get("card_id")
            if card_id:
                card = _resolve_card(owner, card_id, board)
                _card_write(owner, card, card_data)
                card.save()
            else:
                create_card(owner, board, card_data, _payload=False)
        for edge_data in data.get("edges") or []:
            if edge_data.get("id") or edge_data.get("edge_id"):
                update_edge(owner, edge_data.get("id")
                            or edge_data.get("edge_id"), edge_data, board)
            else:
                create_edge(owner, board, edge_data, _payload=False)
    result = board_payload(owner, board)
    if _bool(data.get("convert_edges")):
        result["conversion"] = convert_all_edges(owner, board)
        result = {**board_payload(owner, board),
                  "conversion": result["conversion"]}
    result["saved"] = True
    return result


def _complete_entity(owner, entity_type, obj):
    now = timezone.now()
    if entity_type == "task":
        if obj.status != "done":
            obj.status, obj.completed_at = "done", now
            obj.horizon = "logbook"
            obj.save(update_fields=["status", "completed_at", "horizon",
                                    "updated_at"])
    elif entity_type in ("project", "goal"):
        if obj.status != "completed":
            obj.status = "completed"
            obj.completed_at = now
            obj.save(update_fields=["status", "completed_at", "updated_at"])
            if entity_type == "project":
                phase2.auto_archive_project_notes(owner, obj)
    elif entity_type in ("milestone", "goal_milestone"):
        if obj.status != "completed":
            obj.status, obj.completed_at = "completed", now
            obj.save(update_fields=["status", "completed_at", "updated_at"])
    elif entity_type == "project_node":
        obj.workflow_stage = "done"
        obj.save(update_fields=["workflow_stage", "updated_at"])
    elif entity_type == "note":
        if not obj.archived_at:
            obj.archived_at, obj.para_bucket = now, "archive"
            obj.save(update_fields=["archived_at", "para_bucket",
                                    "updated_at"])
    elif entity_type == "habit":
        Record = _m("habits", "HabitCompletionRecord")
        Record.objects.update_or_create(
            habit=obj, completion_date=timezone.localdate(),
            defaults={"owner": owner, "status": "completed",
                      "completed_at": now, "is_deleted": False,
                      "deleted_at": None})
    else:
        raise ValidationError(
            f"cannot complete a {entity_type} card directly")


def _freed_cards(owner, board, graph=None):
    """Cards whose dependency predecessors are all done (and at least
    one predecessor exists) and which are not done themselves."""
    if graph is None:
        graph = _board_graph(owner, board)
    cards, _, done, predecessors, _, blocked_by = graph
    return [c for c in cards
            if predecessors.get(c.id) and not done.get(c.id)
            and not blocked_by.get(c.id)]


def _notify_freed(owner, board, card, *, via_card=None):
    graph = _board_graph(owner, board)
    predecessors = sorted(str(p) for p in graph[3].get(card.id, []))
    digest = hashlib.sha1(
        ",".join(predecessors).encode()).hexdigest()[:12]
    payload = card_payload(owner, card, graph)
    notification, created = _notify(
        owner, kind="canvas",
        title=f"کارت بعدی آزاد شد: {payload['title']}",
        body=f"روی بوم «{board.name}» وابستگی‌هایش کامل شدند.",
        entity_type="board", entity_id=board.id,
        url=f"/relations/canvas/boards/{board.id}/",
        data={"board_id": str(board.id), "card_id": str(card.id),
              "freed_card_id": str(card.id),
              "via_card_id": str(via_card.id) if via_card else None,
              "entity_type": payload["entity_type"],
              "entity_id": payload["entity_id"]},
        dedupe_key=f"canvas_freed:{board.id}:{card.id}:{digest}",
        action={"type": "open_card", "label": "شروع کارت بعدی",
                "method": "GET",
                "endpoint": f"/relations/canvas/boards/{board.id}/",
                "url": f"/relations/canvas/boards/{board.id}/",
                "entity_type": payload["entity_type"] or "board",
                "entity_id": payload["entity_id"] or str(board.id)},
        context={"entity_type": payload["entity_type"] or "board",
                 "entity_id": payload["entity_id"] or str(board.id),
                 "board_id": str(board.id), "card_id": str(card.id),
                 "kind": "canvas"})
    return notification, created


def complete_card(owner, card_id, board=None):
    """Complete a card's live entity; downstream cards whose last
    predecessor just finished are freed and notified (phase-4 scenario)."""
    card = _resolve_card(owner, card_id, board)
    board = card.board
    before = {c.id for c in _freed_cards(owner, board)}
    entity_type, obj = _live_entity(owner, card)
    if obj is not None:
        _complete_entity(owner, entity_type, obj)
    elif card.entity_id:
        raise NotFoundError("card entity not found")
    else:
        card.metadata = {**(card.metadata or {}), "done": True}
        card.save(update_fields=["metadata", "updated_at"])
    graph = _board_graph(owner, board)
    freed = [c for c in _freed_cards(owner, board, graph)
             if c.id not in before]
    notifications = []
    for freed_card in freed:
        notification, created = _notify_freed(
            owner, board, freed_card, via_card=card)
        notifications.append({
            "id": str(notification.id), "created": created,
            "card_id": str(freed_card.id),
            "title": notification.title})
    services.record_activity(
        owner, "card_completed", entity_type or "board",
        card.entity_id or board.id,
        title=card_payload(owner, card, graph)["title"],
        detail=f"board {board.name}", dedupe_seconds=0)
    return {
        "card": card_payload(owner, card, graph),
        "board": board_payload(owner, board),
        "freed_next": [card_payload(owner, c, graph) for c in freed],
        "freed": [str(c.id) for c in freed],
        "notifications": notifications,
    }


# =====================================================================
# 33. Estimate vs actual bias + auto pad
# =====================================================================

def _task_actual_minutes(owner, task):
    if task.actual_duration:
        return task.actual_duration.total_seconds() / 60
    TimeEntry = _m("planner", "TimeEntry")
    total = 0.0
    for entry in TimeEntry.objects.filter(
            owner=owner, task=task, is_deleted=False):
        if entry.duration:
            total += entry.duration.total_seconds() / 60
        elif entry.end_time and entry.start_time:
            total += (entry.end_time - entry.start_time).total_seconds() / 60
    return total or None


def _bias_stats(rows):
    """rows: [(estimated_minutes, actual_minutes)] -> bias summary."""
    if not rows:
        return {"sample_count": 0, "estimated_minutes": 0,
                "actual_minutes": 0, "bias_ratio": None,
                "bias_percent": None, "mean_ratio": None,
                "median_ratio": None, "pad_factor": 1.0,
                "suggested_pad_factor": 1.0, "confidence": "none",
                "direction": "unknown"}
    estimated = sum(r[0] for r in rows)
    actual = sum(r[1] for r in rows)
    ratios = [a / e for e, a in rows if e > 0]
    bias = actual / estimated if estimated else None
    # Pad is clamped so one wild task cannot triple every estimate;
    # below 3 samples it is shrunk halfway toward 1.0 (low confidence).
    pad = min(3.0, max(0.5, bias or 1.0))
    if len(rows) < 3:
        pad = 1.0 + (pad - 1.0) / 2
    return {
        "sample_count": len(rows),
        "estimated_minutes": round(estimated, 1),
        "actual_minutes": round(actual, 1),
        "bias_ratio": round(bias, 3) if bias else None,
        "bias_percent": round((bias - 1) * 100, 1) if bias else None,
        "mean_ratio": round(statistics.mean(ratios), 3) if ratios else None,
        "median_ratio": round(statistics.median(ratios), 3)
        if ratios else None,
        "pad_factor": round(pad, 3),
        "suggested_pad_factor": round(pad, 3),
        "confidence": ("high" if len(rows) >= 10 else
                       "medium" if len(rows) >= 3 else "low"),
        "direction": ("underestimate" if bias and bias > 1.05 else
                      "overestimate" if bias and bias < 0.95 else
                      "accurate"),
    }


def estimate_bias(owner, *, project_id=None, tag_id=None,
                  from_date=None, to_date=None):
    """Estimate-vs-actual bias overall, per project and per tag (33).

    Only done tasks with both an estimate and an actual (actual_duration
    or summed TimeEntry) count; that sample rule is stated in payload.
    """
    Task = _m("planner", "Task")
    qs = Task.objects.for_owner(owner).filter(
        status="done", estimated_duration__isnull=False).select_related(
        "project").prefetch_related("tags")
    if project_id:
        qs = qs.filter(project_id=registry.resolve(
            owner, "project", project_id).id)
    if tag_id:
        qs = qs.filter(tags__id=registry.resolve(owner, "tag", tag_id).id)
    if from_date:
        qs = qs.filter(completed_at__date__gte=from_date)
    if to_date:
        qs = qs.filter(completed_at__date__lte=to_date)
    overall, by_project, by_tag = [], defaultdict(list), defaultdict(list)
    project_names, tag_names = {}, {}
    tasks = []
    for task in qs[:2000]:
        estimated = task.estimated_duration.total_seconds() / 60
        actual = _task_actual_minutes(owner, task)
        if not estimated or not actual:
            continue
        row = (estimated, actual)
        overall.append(row)
        if task.project_id:
            by_project[str(task.project_id)].append(row)
            project_names[str(task.project_id)] = task.project.name
        for tag in task.tags.all():
            by_tag[str(tag.id)].append(row)
            tag_names[str(tag.id)] = tag.name
        tasks.append({
            "id": str(task.id), "title": task.title,
            "project_id": str(task.project_id) if task.project_id else None,
            "estimated_minutes": round(estimated, 1),
            "actual_minutes": round(actual, 1),
            "ratio": round(actual / estimated, 3),
            "completed_at": _iso(task.completed_at)})
    projects = [{"project_id": pid, "id": pid,
                 "name": project_names.get(pid, ""),
                 **_bias_stats(rows)}
                for pid, rows in by_project.items()]
    tags = [{"tag_id": tid, "id": tid, "name": tag_names.get(tid, ""),
             **_bias_stats(rows)} for tid, rows in by_tag.items()]
    projects.sort(key=lambda p: -(p["bias_ratio"] or 0))
    tags.sort(key=lambda t: -(t["bias_ratio"] or 0))
    settings = _settings(owner)
    return {
        "overall": _bias_stats(overall),
        "by_project": projects, "projects": projects,
        "by_tag": tags, "tags": tags,
        "tasks": tasks[:100],
        "auto_pad_enabled": bool(
            getattr(settings, "estimate_auto_pad_enabled", True)),
        "method": "done tasks with estimate and actual "
                  "(actual_duration or summed time entries); "
                  "pad = clamp(actual/estimated, 0.5, 3.0), "
                  "shrunk halfway to 1.0 below 3 samples",
        "from": from_date.isoformat() if from_date else None,
        "to": to_date.isoformat() if to_date else None,
    }


def estimate_pad(owner, data):
    """Auto-pad one estimate using the most specific bias available:
    project, then tag, then overall (33)."""
    data = data or {}
    estimate = data.get("estimate_minutes", data.get("estimated_minutes",
                        data.get("minutes", data.get("estimate"))))
    task = None
    if data.get("task_id"):
        task = registry.resolve(owner, "task", data["task_id"])
        if estimate is None and task.estimated_duration:
            estimate = task.estimated_duration.total_seconds() / 60
        data = {**data,
                "project_id": data.get("project_id") or
                (str(task.project_id) if task.project_id else None)}
    estimate = _float(estimate, "estimate_minutes")
    if not estimate or estimate <= 0:
        raise ValidationError("estimate_minutes must be positive")
    bias = estimate_bias(owner)
    chosen, based_on = bias["overall"], "overall"
    if data.get("project_id"):
        match = next((p for p in bias["by_project"]
                      if p["project_id"] == str(data["project_id"])), None)
        if match and match["sample_count"]:
            chosen, based_on = match, "project"
    if based_on == "overall" and data.get("tag_id"):
        match = next((t for t in bias["by_tag"]
                      if t["tag_id"] == str(data["tag_id"])), None)
        if match and match["sample_count"]:
            chosen, based_on = match, "tag"
    enabled = bias["auto_pad_enabled"] or _bool(data.get("force"))
    pad = chosen["pad_factor"] if enabled else 1.0
    padded = int(math.ceil(estimate * pad))
    return {
        "estimate_minutes": estimate,
        "original_minutes": estimate,
        "pad_factor": pad,
        "padded_minutes": padded,
        "padded_estimate_minutes": padded,
        "based_on": based_on,
        "sample_count": chosen["sample_count"],
        "bias_ratio": chosen["bias_ratio"],
        "bias_percent": chosen["bias_percent"],
        "confidence": chosen["confidence"],
        "direction": chosen["direction"],
        "auto_pad_enabled": bias["auto_pad_enabled"],
        "applied": enabled and pad != 1.0,
        "project_id": data.get("project_id"),
        "tag_id": data.get("tag_id"),
        "task_id": str(task.id) if task else data.get("task_id"),
    }


# =====================================================================
# 45. Habit shrink suggestion after 3 misses
# =====================================================================

def habit_misses(owner, habit, today=None, *, lookback_days=90):
    """Consecutive missed due days ending at the most recent due day.

    Today never counts (it is still pending). Freeze/rest days and
    rest weekdays are not misses; failed/skipped/absent records are.
    """
    today = today or timezone.localdate()
    Record = _m("habits", "HabitCompletionRecord")
    records = {r.completion_date: r for r in Record.objects.filter(
        owner=owner, habit=habit, is_deleted=False,
        completion_date__lt=today,
        completion_date__gte=today - timedelta(days=lookback_days))}
    # Absent records only count as misses once tracking has started
    # (a record exists on/before that day); before the first record
    # the habit simply was not being tracked yet.
    first_record = min(records) if records else None
    misses, due_days = [], []
    day = today - timedelta(days=1)
    while day >= today - timedelta(days=lookback_days) \
            and day >= habit.start_date:
        if habit.end_date and day > habit.end_date:
            day -= timedelta(days=1)
            continue
        # is_due_today also checks status; schedule check only here.
        due = _habit_due_on(habit, day)
        if due and day.weekday() not in (habit.rest_weekdays or []):
            record = records.get(day)
            if record and (record.is_freeze or record.is_rest):
                pass  # excused: neither miss nor streak break
            elif record and record.status == "completed":
                due_days.append((day, "completed"))
                break
            elif record is None and first_record is not None \
                    and day < first_record:
                break
            else:
                due_days.append((day, record.status if record
                                  else "missed"))
                misses.append(day)
        day -= timedelta(days=1)
    return {"consecutive_misses": len(misses),
            "miss_dates": [d.isoformat() for d in misses],
            "last_miss_date": misses[0].isoformat() if misses else None,
            "due_days_checked": len(due_days)}


def _habit_due_on(habit, day):
    if day < habit.start_date:
        return False
    if habit.end_date and day > habit.end_date:
        return False
    if habit.schedule_type == "weekly":
        return day.weekday() in (habit.weekdays or [])
    if habit.schedule_type == "monthly":
        return day.day in (habit.month_days or [])
    return True  # daily / custom_rrule


def shrink_suggestion(owner, habit, today=None):
    today = today or timezone.localdate()
    misses = habit_misses(owner, habit, today)
    dismissed = bool(habit.shrink_dismissed_until
                     and habit.shrink_dismissed_until >= today)
    suggested = bool(misses["consecutive_misses"] >= 3
                     and habit.status == "active" and not dismissed)
    current = habit.goal_target_value
    # Halve the target (floor 1); with no numeric target, suggest
    # halving frequency via interval instead.
    suggested_target = max(1, math.ceil(current / 2)) if current else None
    return {
        "habit_id": str(habit.id), "id": str(habit.id),
        "title": habit.title,
        "suggested": suggested,
        "has_suggestion": suggested,
        "consecutive_misses": misses["consecutive_misses"],
        "miss_dates": misses["miss_dates"],
        "last_miss_date": misses["last_miss_date"],
        "threshold": 3,
        "dismissed": dismissed,
        "dismissed_until": _iso(habit.shrink_dismissed_until),
        "current_target_value": current,
        "suggested_target_value": suggested_target,
        "goal_type": habit.goal_type,
        "current_interval": habit.interval,
        "suggested_interval": (habit.interval * 2
                               if not current else habit.interval),
        "strength": round(phase2.habit_strength(owner, habit, today), 3),
        "message": (
            f"«{habit.title}» {misses['consecutive_misses']} بار پشت سر هم "
            "از دست رفته؛ هدف را کوچک‌تر کن تا زنجیره برگردد."
            if suggested else ""),
        "action": {
            "type": "apply_shrink", "label": "کوچک‌کردن هدف",
            "method": "POST",
            "endpoint": f"/habits/habits/{habit.id}/shrink-suggestion"
                        "/apply/",
            "entity_type": "habit", "entity_id": str(habit.id)},
    }


def shrink_suggestions(owner, today=None):
    Habit = _m("habits", "Habit")
    rows = [shrink_suggestion(owner, habit, today)
            for habit in Habit.objects.for_owner(owner).filter(
                status="active")]
    return {"suggestions": [r for r in rows if r["suggested"]],
            "all": rows,
            "count": sum(1 for r in rows if r["suggested"])}


def apply_shrink(owner, habit, data=None):
    data = data or {}
    suggestion = shrink_suggestion(owner, habit)
    target = _int(data.get("suggested_target_value",
                           data.get("suggested_target",
                                    data.get("target_value"))),
                  "target_value", suggestion["suggested_target_value"])
    if target is not None:
        habit.goal_target_value = max(1, target)
    elif suggestion["suggested_interval"] != habit.interval:
        habit.interval = suggestion["suggested_interval"]
    habit.shrink_dismissed_until = None
    habit.save(update_fields=["goal_target_value", "interval",
                              "shrink_dismissed_until", "updated_at"])
    services.record_activity(
        owner, "habit_shrunk", "habit", habit.id, title=habit.title,
        detail=f"target -> {habit.goal_target_value}", dedupe_seconds=0)
    return {"applied": True, "habit_id": str(habit.id),
            "goal_target_value": habit.goal_target_value,
            "interval": habit.interval,
            "suggestion": shrink_suggestion(owner, habit)}


def dismiss_shrink(owner, habit, data=None):
    days = _int((data or {}).get("days"), "days", 14)
    habit.shrink_dismissed_until = timezone.localdate() + timedelta(
        days=max(1, days))
    habit.save(update_fields=["shrink_dismissed_until", "updated_at"])
    return {"dismissed": True, "habit_id": str(habit.id),
            "dismissed_until": habit.shrink_dismissed_until.isoformat(),
            "suggestion": shrink_suggestion(owner, habit)}


# =====================================================================
# 54. Age of Money (Rial) + Sankey + treemap
# =====================================================================

def age_of_money(owner, from_date=None, to_date=None):
    """FIFO Age of Money in Rial, with buffer-days context (54).

    Extends the phase-2 basic chart: Jalali labels on points, average
    daily spend and how many days unspent income covers (buffer).
    """
    Transaction = _m("finance", "Transaction")
    end_day = to_date or timezone.localdate()
    txns = Transaction.objects.for_owner(owner).filter(
        currency_code="IRR", date__lte=end_day,
        transaction_type__in=("income", "expense")).order_by(
        "date", "created_at")
    lots = deque()  # [date, remaining Decimal]
    weighted_age, spent_total = Decimal("0"), Decimal("0")
    points = []
    for txn in txns:
        if txn.transaction_type == "income":
            if txn.amount > 0:
                lots.append([txn.date, Decimal(txn.amount)])
            continue
        remaining, age_sum, consumed = Decimal(txn.amount), \
            Decimal("0"), Decimal("0")
        while remaining > 0 and lots:
            lot_date, lot_amount = lots[0]
            take = min(remaining, lot_amount)
            age_sum += Decimal((txn.date - lot_date).days) * take
            consumed += take
            remaining -= take
            lot_amount -= take
            if lot_amount <= 0:
                lots.popleft()
            else:
                lots[0][1] = lot_amount
        if consumed and (from_date is None or txn.date >= from_date):
            weighted_age += age_sum
            spent_total += consumed
            points.append({
                "date": txn.date.isoformat(),
                "jalali": jalali_dict(txn.date),
                "transaction_id": str(txn.id),
                "amount": _money(txn.amount),
                "age_days": round(float(age_sum / consumed), 2)})
    unspent = sum((amount for _, amount in lots), Decimal("0"))
    unspent_age = (float(sum(Decimal((end_day - d).days) * amount
                             for d, amount in lots) / unspent)
                   if unspent else None)
    # Buffer: unspent income / average daily spend of the last 90 days.
    window_start = end_day - timedelta(days=89)
    recent_spend = Transaction.objects.for_owner(owner).filter(
        currency_code="IRR", transaction_type="expense",
        date__gte=window_start, date__lte=end_day).aggregate(
        total=Sum("amount"))["total"] or Decimal("0")
    avg_daily = recent_spend / Decimal(90)
    buffer_days = float(unspent / avg_daily) if avg_daily > 0 else None
    average = (round(float(weighted_age / spent_total), 2)
               if spent_total else None)
    return {
        "currency_code": "IRR",
        "average_age_days": average,
        "age_of_money_days": average,
        "unspent_amount": _money(unspent),
        "unspent_average_age_days": round(unspent_age, 2)
        if unspent_age is not None else None,
        "buffer_days": round(buffer_days, 1)
        if buffer_days is not None else None,
        "average_daily_spend_irr": _money(avg_daily),
        "spent_in_window_irr": _money(spent_total),
        "points": points[-100:], "series": points[-100:],
        "from": from_date.isoformat() if from_date else None,
        "to": end_day.isoformat(),
        "jalali_to": jalali_dict(end_day),
        "interpretation": (
            "پول خرج‌شده به‌طور میانگین "
            f"{average} روز در حساب مانده بود." if average is not None
            else "داده کافی برای محاسبه Age of Money نیست."),
        "method": "FIFO income lots (IRR only) consumed by expenses; "
                  "buffer = unspent lots / 90-day average daily spend",
    }


def _period(owner, from_date, to_date, days=90):
    end_day = to_date or timezone.localdate()
    start_day = from_date or (end_day - timedelta(days=days - 1))
    if start_day > end_day:
        raise ValidationError("from must be before to")
    return start_day, end_day


def sankey(owner, from_date=None, to_date=None):
    """Income -> envelope -> spend flow data (54).

    Layer 0: income by category (or payee/description). Layer 1:
    envelopes by allocation entries in the period plus
    «تخصیص‌نیافته» for the unallocated remainder (allocations above
    period income are scaled down, stated in ``method``). Layer 2:
    spend by category from envelope spend entries, direct (non-
    envelope) spend from unassigned, and remainder/savings sinks so
    every Rial of income is accounted for exactly once.
    """
    from modules.relations.application.phase3_finance import (
        envelope_balance)
    Transaction, Envelope, EnvelopeEntry = (
        _m("finance", "Transaction"), _m("finance", "Envelope"),
        _m("finance", "EnvelopeEntry"))
    start_day, end_day = _period(owner, from_date, to_date)
    txns = list(Transaction.objects.for_owner(owner).filter(
        currency_code="IRR", date__gte=start_day, date__lte=end_day,
        transaction_type__in=("income", "expense")).select_related(
        "category", "payee", "project"))
    incomes = [t for t in txns if t.transaction_type == "income"]
    expenses = [t for t in txns if t.transaction_type == "expense"]
    total_income = sum((Decimal(t.amount) for t in incomes), Decimal("0"))
    total_expense = sum((Decimal(t.amount) for t in expenses), Decimal("0"))

    nodes, node_index = [], {}

    def node(key, name, layer, kind):
        if key not in node_index:
            node_index[key] = len(nodes)
            nodes.append({"id": key, "name": name, "label": name,
                          "layer": layer, "kind": kind, "value": "0"})
        return node_index[key]

    links = []

    def link(source, target, value):
        value = Decimal(value)
        if value <= 0:
            return
        links.append({"source": source, "target": target,
                      "source_index": node_index[source],
                      "target_index": node_index[target],
                      "value": _money(value),
                      "amount": _money(value)})

    # Layer 0 -> 1.
    income_by_source = defaultdict(lambda: Decimal("0"))
    for txn in incomes:
        name = (txn.category.name if txn.category else
                txn.payee.name if txn.payee else
                txn.description or "درآمد")
        income_by_source[name] += Decimal(txn.amount)
    for name in income_by_source:
        node(f"income:{name}", name, 0, "income")
    envelopes = list(Envelope.objects.for_owner(owner).filter(
        is_active=True))
    allocations, envelope_spend = {}, {}
    spend_entry_txn_ids = set()
    for envelope in envelopes:
        entries = EnvelopeEntry.objects.filter(
            owner=owner, envelope=envelope, is_deleted=False,
            date__gte=start_day, date__lte=end_day)
        allocations[envelope.id] = sum(
            (Decimal(e.amount) for e in entries
             if e.kind in ("allocation", "refill") and e.amount > 0),
            Decimal("0"))
        spend_rows = [e for e in entries if e.kind == "spend"]
        envelope_spend[envelope.id] = sum(
            (abs(Decimal(e.amount)) for e in spend_rows), Decimal("0"))
        spend_entry_txn_ids.update(
            e.transaction_id for e in spend_rows if e.transaction_id)
        node(f"envelope:{envelope.id}", envelope.name, 1, "envelope")
    node("unassigned", "تخصیص‌نیافته", 1, "unassigned")
    total_allocated = sum(allocations.values(), Decimal("0"))
    scale = (total_income / total_allocated
             if total_allocated > total_income > 0 else Decimal("1"))
    allocated_flow = {}
    for envelope in envelopes:
        flow = allocations[envelope.id] * scale
        allocated_flow[envelope.id] = flow
        # Attribute each envelope's allocation across income sources
        # proportionally (allocations are not tied to one income row).
        for name, amount in income_by_source.items():
            share = amount / total_income if total_income else Decimal("0")
            link(f"income:{name}", f"envelope:{envelope.id}", flow * share)
    unassigned_flow = max(Decimal("0"),
                          total_income - sum(allocated_flow.values(),
                                             Decimal("0")))
    for name, amount in income_by_source.items():
        share = amount / total_income if total_income else Decimal("0")
        link(f"income:{name}", "unassigned", unassigned_flow * share)

    # Layer 1 -> 2.
    node("sink:envelope_remaining", "باقی‌مانده پاکت‌ها", 2, "remaining")
    node("sink:savings", "پس‌انداز / باقی‌مانده", 2, "savings")
    envelope_spend_by_category = defaultdict(lambda: Decimal("0"))
    txn_by_id = {t.id: t for t in expenses}
    for txn_id in spend_entry_txn_ids:
        txn = txn_by_id.get(txn_id)
        if txn:
            name = txn.category.name if txn.category else "بدون دسته"
            envelope_spend_by_category[name] += Decimal(txn.amount)
    categorized_envelope_spend = sum(
        envelope_spend_by_category.values(), Decimal("0"))
    for envelope in envelopes:
        flow_in = allocated_flow[envelope.id]
        spend = min(envelope_spend[envelope.id], flow_in) \
            if flow_in else Decimal("0")
        if categorized_envelope_spend and spend:
            for name, amount in envelope_spend_by_category.items():
                key = f"spend:{name}"
                node(key, name, 2, "spend")
                link(f"envelope:{envelope.id}", key,
                     spend * amount / categorized_envelope_spend)
        elif spend:
            key = f"spend:{envelope.name}"
            node(key, envelope.name, 2, "spend")
            link(f"envelope:{envelope.id}", key, spend)
        link(f"envelope:{envelope.id}", "sink:envelope_remaining",
             flow_in - spend)
    direct_expenses = [t for t in expenses
                       if t.id not in spend_entry_txn_ids]
    direct_by_category = defaultdict(lambda: Decimal("0"))
    for txn in direct_expenses:
        name = txn.category.name if txn.category else "بدون دسته"
        direct_by_category[name] += Decimal(txn.amount)
    direct_total = sum(direct_by_category.values(), Decimal("0"))
    direct_flow = min(direct_total, unassigned_flow)
    if direct_total and direct_flow:
        for name, amount in direct_by_category.items():
            key = f"spend:{name}"
            node(key, name, 2, "spend")
            link("unassigned", key, direct_flow * amount / direct_total)
    link("unassigned", "sink:savings", unassigned_flow - direct_flow)

    # Node values = max(inflow, outflow) for chart sizing.
    inflow, outflow = defaultdict(lambda: Decimal("0")), \
        defaultdict(lambda: Decimal("0"))
    for row in links:
        outflow[row["source"]] += Decimal(row["value"])
        inflow[row["target"]] += Decimal(row["value"])
    for row in nodes:
        row["value"] = _money(max(inflow[row["id"]], outflow[row["id"]]))
        row["inflow"] = _money(inflow[row["id"]])
        row["outflow"] = _money(outflow[row["id"]])
    return {
        "currency_code": "IRR",
        "from": start_day.isoformat(), "to": end_day.isoformat(),
        "jalali_from": jalali_dict(start_day),
        "jalali_to": jalali_dict(end_day),
        "nodes": nodes, "links": links,
        "total_income_irr": _money(total_income),
        "total_expense_irr": _money(total_expense),
        "total_allocated_irr": _money(total_allocated),
        "unassigned_irr": _money(unassigned_flow),
        "envelopes": [{
            "id": str(e.id), "name": e.name,
            "allocated_irr": _money(allocations[e.id]),
            "spent_irr": _money(envelope_spend[e.id]),
            "balance_irr": _money(envelope_balance(owner, e)),
        } for e in envelopes],
        "method": "income by category -> envelope allocations in period "
                  "(scaled to income when allocations exceed it) + "
                  "unassigned -> category spend + remainder sinks",
    }


def treemap(owner, group_by="project", from_date=None, to_date=None):
    """Spend treemap per project / area / category (54), IRR only.

    Area attribution: transaction project area, else goal area, else
    «بدون حوزه». Children break each group down by finance category.
    """
    if group_by not in ("project", "area", "category"):
        raise ValidationError("group_by must be project|area|category")
    Transaction = _m("finance", "Transaction")
    start_day, end_day = _period(owner, from_date, to_date)
    expenses = Transaction.objects.for_owner(owner).filter(
        currency_code="IRR", transaction_type="expense",
        date__gte=start_day, date__lte=end_day).select_related(
        "category", "project", "project__area", "goal", "goal__area")
    groups = {}
    total = Decimal("0")
    for txn in expenses:
        amount = Decimal(txn.amount)
        total += amount
        if group_by == "project":
            key = str(txn.project_id) if txn.project_id else "none"
            name = txn.project.name if txn.project else "بدون پروژه"
        elif group_by == "area":
            area = None
            if txn.project and txn.project.area_id:
                area = txn.project.area
            elif txn.goal and txn.goal.area_id:
                area = txn.goal.area
            key = str(area.id) if area else "none"
            name = area.name if area else "بدون حوزه"
        else:
            key = str(txn.category_id) if txn.category_id else "none"
            name = txn.category.name if txn.category else "بدون دسته"
        group = groups.setdefault(key, {
            "id": key, "name": name, "label": name,
            "value_dec": Decimal("0"), "count": 0, "children": {}})
        group["value_dec"] += amount
        group["count"] += 1
        child_name = txn.category.name if txn.category else "بدون دسته"
        child = group["children"].setdefault(child_name, {
            "name": child_name, "label": child_name,
            "value_dec": Decimal("0"), "count": 0})
        child["value_dec"] += amount
        child["count"] += 1

    def finish(node):
        value = node.pop("value_dec")
        children = node.get("children")
        if isinstance(children, dict):
            node["children"] = sorted(
                (finish(c) for c in children.values()),
                key=lambda c: -Decimal(c["value"]))
        node["value"] = _money(value)
        node["amount"] = _money(value)
        node["percent"] = round(float(value / total * 100), 1) \
            if total else 0
        return node

    children = sorted((finish(g) for g in groups.values()),
                      key=lambda g: -Decimal(g["value"]))
    return {
        "currency_code": "IRR", "group_by": group_by,
        "from": start_day.isoformat(), "to": end_day.isoformat(),
        "jalali_from": jalali_dict(start_day),
        "jalali_to": jalali_dict(end_day),
        "total_irr": _money(total), "total": _money(total),
        "name": "خرج", "label": "خرج", "value": _money(total),
        "children": children, "groups": children,
    }


# =====================================================================
# 61. Notification intelligence: settings + morning digest
# =====================================================================

def notification_settings(owner):
    row = _settings(owner)
    from modules.notifications.application.services import quiet_window
    in_quiet, deliver_after, _ = quiet_window(owner)
    return {
        "quiet_hours_enabled": bool(row.quiet_hours_enabled),
        "quiet_start": row.quiet_start.strftime("%H:%M"),
        "quiet_end": row.quiet_end.strftime("%H:%M"),
        "morning_digest_enabled": bool(row.morning_digest_enabled),
        "morning_digest_time": row.morning_digest_time.strftime("%H:%M"),
        "timezone": str(phase3.scheduling_tz(owner)),
        "in_quiet_window": in_quiet,
        "deliver_after": _iso(deliver_after),
    }


def update_notification_settings(owner, data):
    row = _settings(owner)
    data = data or {}
    for field in ("quiet_hours_enabled", "morning_digest_enabled"):
        if field in data:
            setattr(row, field, _bool(data[field]))
    for field in ("quiet_start", "quiet_end", "morning_digest_time"):
        if field in data and data[field]:
            try:
                hour, minute = str(data[field])[:5].split(":")
                setattr(row, field, time(int(hour), int(minute)))
            except (ValueError, TypeError):
                raise ValidationError(f"{field} must be HH:MM")
    row.save()
    return notification_settings(owner)


def _notification_payload(notification):
    from modules.notifications.interfaces.api.serializers import (
        NotificationSerializer)
    return NotificationSerializer(notification).data


def digest_preview(owner, day=None):
    """Unread notifications grouped for the morning digest (61)."""
    Notification = _m("notifications", "Notification")
    day = day or timezone.localdate()
    rows = list(Notification.objects.for_owner(owner).filter(
        read_at__isnull=True).exclude(kind="digest").order_by(
        "-priority", "-created_at")[:200])
    groups = defaultdict(list)
    for row in rows:
        groups[row.kind].append(_notification_payload(row))
    return {
        "date": day.isoformat(), "jalali": jalali_dict(day),
        "settings": notification_settings(owner),
        "total": len(rows),
        "bundled_count": sum(1 for r in rows if r.bundled),
        "deferred_count": sum(
            1 for r in rows if r.deliver_after
            and r.deliver_after > timezone.now()),
        "groups": [{"kind": kind, "count": len(items), "items": items}
                   for kind, items in sorted(groups.items())],
        "items": [_notification_payload(r) for r in rows],
    }


def generate_digest(owner, day=None, *, force=False):
    """Bundle unread (deferred/bundled first) notifications into one
    morning-digest notification. Idempotent per Jalali/Gregorian day;
    bundled items are stamped, not marked read."""
    Notification = _m("notifications", "Notification")
    day = day or timezone.localdate()
    row = _settings(owner)
    if not row.morning_digest_enabled and not force:
        return {"generated": False, "reason": "digest_disabled",
                "date": day.isoformat(),
                "settings": notification_settings(owner)}
    existing = Notification.objects.for_owner(owner).filter(
        dedupe_key=f"digest:{day.isoformat()}").first()
    preview = digest_preview(owner, day)
    items = preview["items"]
    if existing is not None:
        return {"generated": False, "created": False,
                "digest": _notification_payload(existing),
                "date": day.isoformat(), "total": preview["total"],
                "groups": preview["groups"]}
    if not items:
        return {"generated": False, "created": False,
                "reason": "nothing_to_bundle", "date": day.isoformat(),
                "total": 0, "groups": []}
    summary = "، ".join(f"{g['kind']}: {g['count']}"
                         for g in preview["groups"])
    digest, created = _notify(
        owner, kind="digest",
        title=f"خلاصه صبحگاهی {jalali_dict(day)['label_fa']}",
        body=f"{preview['total']} اعلان ({summary})",
        url="/notifications/",
        data={"date": day.isoformat(), "jalali": jalali_dict(day),
              "total": preview["total"],
              "groups": [{"kind": g["kind"], "count": g["count"]}
                         for g in preview["groups"]],
              "item_ids": [item["id"] for item in items]},
        dedupe_key=f"digest:{day.isoformat()}",
        priority="normal", respect_quiet=False,
        action={"type": "open_digest", "label": "مشاهده خلاصه",
                "method": "GET", "endpoint": "/notifications/digest/",
                "url": "/notifications/"},
        context={"kind": "digest", "date": day.isoformat(),
                 "jalali": jalali_dict(day)})
    Notification.objects.for_owner(owner).filter(
        id__in=[item["id"] for item in items]).update(
        bundled=True, digest_date=day)
    return {"generated": created, "created": created,
            "digest": _notification_payload(digest),
            "date": day.isoformat(), "jalali": jalali_dict(day),
            "total": preview["total"], "groups": preview["groups"],
            "items": items}


# =====================================================================
# 59. Small rule engine: 8 fixed default rules, no generic builder
# =====================================================================

RULE_DEFINITIONS = [
    {"key": "task_done_kr_log", "name": "تسک کامل → ثبت در KR",
     "description": "Completing a task logs +1 to its linked manual KR "
                    "(or the goal's only manual KR); auto-sourced KRs "
                    "get a check-in snapshot.",
     "trigger": "task_done", "action": "kr_log",
     "config": {}},
    {"key": "envelope_overspend_review",
     "name": "خرج بیش از پاکت → تسک بازبینی",
     "description": "An envelope with a negative balance creates a "
                    "review task in Today (once per Jalali month).",
     "trigger": "envelope_overspent", "action": "create_review_task",
     "config": {}},
    {"key": "contact_cadence_today",
     "name": "ریتم تماس عقب‌افتاده → امروز",
     "description": "An overdue contact cadence creates a Today task "
                    "with the open-promise context.",
     "trigger": "contact_cadence_overdue", "action": "create_today_task",
     "config": {}},
    {"key": "habit_shrink_suggestion",
     "name": "عادت ۳ بار از دست‌رفته → پیشنهاد کوچک‌کردن",
     "description": "Three consecutive habit misses notify a shrink "
                    "suggestion with a direct apply action.",
     "trigger": "habit_3_misses", "action": "notify_shrink",
     "config": {"miss_threshold": 3}},
    {"key": "project_complete_archive_notes",
     "name": "پروژه کامل → بایگانی یادداشت‌ها",
     "description": "Notes of a completed project move to the PARA "
                    "archive bucket.",
     "trigger": "project_completed", "action": "archive_notes",
     "config": {}},
    {"key": "deadline_near_notification",
     "name": "مهلت نزدیک → اعلان",
     "description": "Tasks/goals/projects/milestones due within the "
                    "configured window notify once per due date.",
     "trigger": "deadline_near", "action": "notify",
     "config": {"task_days": 3, "goal_days": 7, "project_days": 7,
                "milestone_days": 7}},
    {"key": "canvas_next_freed",
     "name": "کارت بوم آزاد شد → اعلان",
     "description": "A canvas card whose dependency predecessors are "
                    "all done notifies as the next step.",
     "trigger": "canvas_card_freed", "action": "notify",
     "config": {}},
    {"key": "estimate_bias_alert",
     "name": "سوگیری برآورد بالا → اعلان ماهانه",
     "description": "A project whose actual/estimate bias exceeds the "
                    "threshold (enough samples) notifies once a Jalali "
                    "month with the suggested pad factor.",
     "trigger": "estimate_bias_high", "action": "notify",
     "config": {"bias_threshold": 1.3, "min_samples": 3}},
]
RULE_KEYS = [r["key"] for r in RULE_DEFINITIONS]
_RULE_CONFIG_KEYS = {r["key"]: set(r["config"]) for r in RULE_DEFINITIONS}


def ensure_rules(owner):
    rows = {}
    for definition in RULE_DEFINITIONS:
        row, _ = AutomationRule.objects.get_or_create(
            owner=owner, key=definition["key"],
            defaults={"enabled": True, "config": dict(definition["config"])})
        if row.is_deleted:
            row.is_deleted, row.deleted_at = False, None
            row.save(update_fields=["is_deleted", "deleted_at", "updated_at"])
        rows[definition["key"]] = row
    return rows


def rule_payload(owner, row):
    definition = next(r for r in RULE_DEFINITIONS if r["key"] == row.key)
    config = {**definition["config"], **(row.config or {})}
    runs = RuleRun.objects.for_owner(owner).filter(rule_key=row.key)
    return {
        "key": row.key, "id": str(row.id), "name": definition["name"],
        "title": definition["name"],
        "description": definition["description"],
        "trigger": definition["trigger"], "action": definition["action"],
        "enabled": row.enabled, "config": config,
        "last_run_at": _iso(row.last_run_at),
        "run_count": runs.count(),
        "last_run": rule_run_payload(runs.first()) if runs.exists()
        else None,
    }


def list_rules(owner):
    rows = ensure_rules(owner)
    return {"rules": [rule_payload(owner, rows[key]) for key in RULE_KEYS],
            "count": len(RULE_KEYS),
            "note": "fixed default rules only; no generic builder"}


def _resolve_rule(owner, key):
    if key not in RULE_KEYS:
        raise NotFoundError(f"unknown rule: {key!r}")
    return ensure_rules(owner)[key]


def update_rule(owner, key, data):
    row = _resolve_rule(owner, key)
    data = data or {}
    if "enabled" in data:
        row.enabled = _bool(data["enabled"])
    if "config" in data:
        if not isinstance(data["config"], dict):
            raise ValidationError("config must be an object")
        unknown = set(data["config"]) - _RULE_CONFIG_KEYS[key]
        if unknown:
            raise ValidationError(
                f"unknown config keys for {key}: {sorted(unknown)}")
        config = dict(row.config or {})
        for name, value in data["config"].items():
            number = _float(value, name)
            if number is None or number < 0:
                raise ValidationError(f"{name} must be >= 0")
            config[name] = int(number) if float(number).is_integer() \
                and name != "bias_threshold" else number
        row.config = config
    row.save()
    return rule_payload(owner, row)


def toggle_rule(owner, key, data=None):
    row = _resolve_rule(owner, key)
    if data and "enabled" in data:
        row.enabled = _bool(data["enabled"])
    else:
        row.enabled = not row.enabled
    row.save(update_fields=["enabled", "updated_at"])
    return rule_payload(owner, row)


def rule_run_payload(row):
    if row is None:
        return None
    return {"id": str(row.id), "rule_key": row.rule_key,
            "dedupe_key": row.dedupe_key, "status": row.status,
            "entity_type": row.entity_type,
            "entity_id": str(row.entity_id) if row.entity_id else None,
            "detail": row.detail, "result": row.result or {},
            "created_at": _iso(row.created_at)}


def list_rule_runs(owner, rule_key=None, limit=100):
    qs = RuleRun.objects.for_owner(owner)
    if rule_key:
        if rule_key not in RULE_KEYS:
            raise NotFoundError(f"unknown rule: {rule_key!r}")
        qs = qs.filter(rule_key=rule_key)
    return {"runs": [rule_run_payload(r) for r in qs[:max(1, min(limit, 500))]],
            "count": qs.count()}


def _fire(owner, rule_key, dedupe_key, *, entity_type="", entity_id=None,
          detail="", result=None):
    """Record a fired action iff its dedupe key is new.

    Returns (run, created). Callers perform the side effect only when
    created is True, inside the same transaction, so re-running the
    engine is a no-op (idempotent).
    """
    run, created = RuleRun.objects.get_or_create(
        owner=owner, dedupe_key=dedupe_key,
        defaults={"rule_key": rule_key, "status": "fired",
                  "entity_type": entity_type, "entity_id": entity_id,
                  "detail": detail[:500], "result": result or {}})
    return run, created


def _rule_task_done_kr_log(owner, config, today):
    Task, KeyResult = _m("planner", "Task"), _m("goals", "KeyResult")
    actions, evaluated = [], 0
    done_tasks = Task.objects.for_owner(owner).filter(
        status="done", goal__isnull=False).select_related("goal")[:500]
    # Explicit task -> KR links win; otherwise the goal's only manual KR.
    linked_krs = defaultdict(list)
    for link in Link.objects.for_owner(owner).filter(
            source_type="task", target_type="key_result"):
        linked_krs[link.source_id].append(link.target_id)
    for task in done_tasks:
        krs = list(KeyResult.objects.for_owner(owner).filter(
            id__in=linked_krs.get(task.id, [])))
        if not krs:
            manual = list(KeyResult.objects.for_owner(owner).filter(
                goal_id=task.goal_id, source_type="manual"))
            krs = manual if len(manual) == 1 else [
                kr for kr in KeyResult.objects.for_owner(owner).filter(
                    goal_id=task.goal_id)
                if (kr.source_type or "manual") != "manual"]
        for kr in krs:
            evaluated += 1
            with transaction.atomic():
                run, created = _fire(
                    owner, "task_done_kr_log",
                    f"rule:task_done_kr_log:{task.id}:{kr.id}",
                    entity_type="key_result", entity_id=kr.id,
                    detail=f"{task.title} -> KR {kr.title}",
                    result={"task_id": str(task.id),
                            "key_result_id": str(kr.id),
                            "goal_id": str(task.goal_id)})
                if not created:
                    continue
                if (kr.source_type or "manual") == "manual":
                    kr.current_value = Decimal(kr.current_value) + 1
                    kr.save(update_fields=["current_value", "updated_at"])
                    logged = str(kr.current_value)
                else:
                    logged = str(phase2.kr_computed_current(owner, kr))
                run.result = {**run.result, "logged_value": logged}
                run.save(update_fields=["result", "updated_at"])
            actions.append({"task_id": str(task.id),
                            "key_result_id": str(kr.id),
                            "logged_value": logged})
    return evaluated, actions


def _rule_envelope_overspend(owner, config, today):
    from modules.relations.application.phase3_finance import (
        envelope_balance)
    Envelope, Task = _m("finance", "Envelope"), _m("planner", "Task")
    jy, jm, _ = to_jalali(today)
    actions, evaluated = [], 0
    for envelope in Envelope.objects.for_owner(owner).filter(is_active=True):
        balance = envelope_balance(owner, envelope)
        if balance >= 0:
            continue
        evaluated += 1
        with transaction.atomic():
            run, created = _fire(
                owner, "envelope_overspend_review",
                f"rule:envelope_overspend:{envelope.id}:{jy}-{jm:02d}",
                entity_type="envelope", entity_id=envelope.id,
                detail=f"پاکت {envelope.name} منفی است",
                result={"envelope_id": str(envelope.id),
                        "balance_irr": _money(balance)})
            if not created:
                continue
            task = Task.objects.create(
                owner=owner, title=f"بازبینی پاکت «{envelope.name}»",
                description=f"موجودی پاکت {_money(balance)} ریال است؛ "
                            "پوشش از پاکت دیگر یا کاهش خرج را بررسی کن.",
                status="todo", horizon="today", priority="high",
                goal_id=envelope.goal_id,
                start_date=timezone.now(),
                due_date=timezone.now() + timedelta(days=1))
            services.create_link(owner, "task", task.id, "envelope",
                                 envelope.id, "related", record=False)
            run.result = {**run.result, "task_id": str(task.id)}
            run.save(update_fields=["result", "updated_at"])
        actions.append({"envelope_id": str(envelope.id),
                        "task_id": str(task.id),
                        "balance_irr": _money(balance)})
    return evaluated, actions


def _rule_contact_cadence(owner, config, today):
    Contact, Task = _m("people", "Contact"), _m("planner", "Task")
    actions, evaluated = [], 0
    for contact in Contact.objects.for_owner(owner).filter(
            archived_at__isnull=True, cadence_days__isnull=False):
        info = phase2.contact_cadence(owner, contact, today)
        if info["cadence_status"] != "overdue":
            continue
        evaluated += 1
        with transaction.atomic():
            run, created = _fire(
                owner, "contact_cadence_today",
                f"rule:contact_cadence:{contact.id}:{info['next_due']}",
                entity_type="contact", entity_id=contact.id,
                detail=f"تماس با {contact.display_name} عقب افتاده",
                result={"contact_id": str(contact.id), **{
                    k: info[k] for k in
                    ("next_due", "overdue_days", "open_promises")}})
            if not created:
                continue
            task = Task.objects.create(
                owner=owner, title=f"تماس با {contact.display_name}",
                description=f"ریتم تماس {info['overdue_days']} روز عقب "
                            f"است؛ قول باز: {info['open_promises']}.",
                status="todo", horizon="today", priority="medium",
                start_date=timezone.now(),
                due_date=timezone.now() + timedelta(days=1))
            services.create_link(owner, "task", task.id, "contact",
                                 contact.id, "involves", record=False)
            run.result = {**run.result, "task_id": str(task.id)}
            run.save(update_fields=["result", "updated_at"])
        actions.append({"contact_id": str(contact.id),
                        "task_id": str(task.id),
                        "overdue_days": info["overdue_days"]})
    return evaluated, actions


def _rule_habit_shrink(owner, config, today):
    Habit = _m("habits", "Habit")
    threshold = int(config.get("miss_threshold") or 3)
    actions, evaluated = [], 0
    for habit in Habit.objects.for_owner(owner).filter(status="active"):
        suggestion = shrink_suggestion(owner, habit, today)
        if suggestion["consecutive_misses"] < threshold \
                or suggestion["dismissed"]:
            continue
        evaluated += 1
        with transaction.atomic():
            run, created = _fire(
                owner, "habit_shrink_suggestion",
                f"rule:habit_shrink:{habit.id}:"
                f"{suggestion['last_miss_date']}",
                entity_type="habit", entity_id=habit.id,
                detail=suggestion["message"],
                result={"habit_id": str(habit.id),
                        "consecutive_misses":
                            suggestion["consecutive_misses"],
                        "suggested_target_value":
                            suggestion["suggested_target_value"]})
            if not created:
                continue
            notification, _ = _notify(
                owner, kind="habit_shrink",
                title=f"هدف «{habit.title}» را کوچک‌تر کن؟",
                body=suggestion["message"],
                entity_type="habit", entity_id=habit.id,
                url=f"/habits/{habit.id}",
                data={"rule_key": "habit_shrink_suggestion",
                      "consecutive_misses":
                          suggestion["consecutive_misses"],
                      "suggested_target_value":
                          suggestion["suggested_target_value"]},
                dedupe_key=f"habit_shrink:{habit.id}:"
                           f"{suggestion['last_miss_date']}",
                action=suggestion["action"])
            run.result = {**run.result,
                          "notification_id": str(notification.id)}
            run.save(update_fields=["result", "updated_at"])
        actions.append({"habit_id": str(habit.id),
                        "notification_id": str(notification.id)})
    return evaluated, actions


def _rule_project_archive(owner, config, today):
    Project, Note = _m("projects", "Project"), _m("notes", "Note")
    actions, evaluated = [], 0
    for project in Project.objects.for_owner(owner).filter(
            status="completed"):
        note_ids = set(Note.objects.filter(
            owner=owner, project_id=project.id, is_deleted=False,
            archived_at__isnull=True).values_list("id", flat=True))
        for link in Link.objects.for_owner(owner).filter(
                Q(source_type="note", target_type="project",
                  target_id=project.id)
                | Q(target_type="note", source_type="project",
                    source_id=project.id)):
            note_ids.add(link.source_id if link.source_type == "note"
                         else link.target_id)
        note_ids = set(Note.objects.filter(
            id__in=note_ids, archived_at__isnull=True,
            is_deleted=False).values_list("id", flat=True))
        if not note_ids:
            continue
        evaluated += 1
        digest = hashlib.sha1(
            ",".join(sorted(str(i) for i in note_ids)).encode()
        ).hexdigest()[:12]
        with transaction.atomic():
            run, created = _fire(
                owner, "project_complete_archive_notes",
                f"rule:project_archive:{project.id}:{digest}",
                entity_type="project", entity_id=project.id,
                detail=f"بایگانی یادداشت‌های {project.name}",
                result={"project_id": str(project.id),
                        "note_ids": [str(i) for i in note_ids]})
            if not created:
                continue
            archived = phase2.auto_archive_project_notes(owner, project)
            run.result = {**run.result, "archived": archived}
            run.save(update_fields=["result", "updated_at"])
        actions.append({"project_id": str(project.id),
                        "archived": archived})
    return evaluated, actions


def _rule_deadline_near(owner, config, today):
    Task, Goal, Project = (_m("planner", "Task"), _m("goals", "Goal"),
                           _m("projects", "Project"))
    Milestone = _m("projects", "Milestone")
    actions, evaluated = [], 0
    candidates = []
    for task in Task.objects.for_owner(owner).exclude(
            status__in=("done", "cancelled")).filter(
            due_date__isnull=False):
        due = task.due_date.date()
        if today <= due <= today + timedelta(
                days=int(config.get("task_days") or 3)):
            candidates.append(("task", task, task.title, due,
                               f"/planner/tasks/{task.id}"))
    for goal in Goal.objects.for_owner(owner).filter(
            status="in_progress", target_date__isnull=False):
        if today <= goal.target_date <= today + timedelta(
                days=int(config.get("goal_days") or 7)):
            candidates.append(("goal", goal, goal.title,
                               goal.target_date, f"/goals/{goal.id}"))
    for project in Project.objects.for_owner(owner).exclude(
            status__in=("completed", "cancelled")).filter(
            target_date__isnull=False):
        due = project.target_date.date() \
            if isinstance(project.target_date, datetime) \
            else project.target_date
        if today <= due <= today + timedelta(
                days=int(config.get("project_days") or 7)):
            candidates.append(("project", project, project.name, due,
                               f"/projects/{project.id}"))
    for milestone in Milestone.objects.for_owner(owner).exclude(
            status__in=("completed", "cancelled")).filter(
            due_date__isnull=False):
        due = milestone.due_date.date() \
            if isinstance(milestone.due_date, datetime) \
            else milestone.due_date
        if today <= due <= today + timedelta(
                days=int(config.get("milestone_days") or 7)):
            candidates.append(("milestone", milestone, milestone.title,
                               due, f"/projects/{milestone.project_id}"))
    for entity_type, obj, title, due, url in candidates:
        evaluated += 1
        with transaction.atomic():
            run, created = _fire(
                owner, "deadline_near_notification",
                f"rule:deadline_near:{entity_type}:{obj.id}:"
                f"{due.isoformat()}",
                entity_type=entity_type, entity_id=obj.id,
                detail=f"مهلت نزدیک: {title}",
                result={"entity_type": entity_type,
                        "entity_id": str(obj.id),
                        "due_date": due.isoformat(),
                        "days_left": (due - today).days})
            if not created:
                continue
            notification, _ = _notify(
                owner, kind="reminder",
                title=f"مهلت نزدیک: {title}",
                body=f"{(due - today).days} روز تا مهلت "
                     f"({jalali_dict(due)['label_fa']})",
                entity_type=entity_type, entity_id=obj.id, url=url,
                data={"rule_key": "deadline_near_notification",
                      "due_date": due.isoformat(),
                      "jalali": jalali_dict(due),
                      "days_left": (due - today).days},
                dedupe_key=f"deadline_near:{entity_type}:{obj.id}:"
                           f"{due.isoformat()}",
                priority="high" if (due - today).days <= 1 else "normal")
            run.result = {**run.result,
                          "notification_id": str(notification.id)}
            run.save(update_fields=["result", "updated_at"])
        actions.append({"entity_type": entity_type,
                        "entity_id": str(obj.id),
                        "notification_id": str(notification.id),
                        "days_left": (due - today).days})
    return evaluated, actions


def _rule_canvas_freed(owner, config, today):
    actions, evaluated = [], 0
    for board in CanvasBoard.objects.for_owner(owner).filter(
            is_archived=False):
        for card in _freed_cards(owner, board):
            evaluated += 1
            predecessors = sorted(
                str(e.source_card_id) for e in board.edges.filter(
                    is_deleted=False, relation_type="blocks",
                    target_card=card))
            digest = hashlib.sha1(
                ",".join(predecessors).encode()).hexdigest()[:12]
            with transaction.atomic():
                run, created = _fire(
                    owner, "canvas_next_freed",
                    f"rule:canvas_freed:{board.id}:{card.id}:{digest}",
                    entity_type="board", entity_id=board.id,
                    detail=f"کارت آزاد شد روی بوم {board.name}",
                    result={"board_id": str(board.id),
                            "card_id": str(card.id)})
                if not created:
                    continue
                notification, _ = _notify_freed(owner, board, card)
                run.result = {**run.result,
                              "notification_id": str(notification.id)}
                run.save(update_fields=["result", "updated_at"])
            actions.append({"board_id": str(board.id),
                            "card_id": str(card.id),
                            "notification_id": str(notification.id)})
    return evaluated, actions


def _rule_estimate_bias(owner, config, today):
    threshold = float(config.get("bias_threshold") or 1.3)
    min_samples = int(config.get("min_samples") or 3)
    jy, jm, _ = to_jalali(today)
    actions, evaluated = [], 0
    for project in estimate_bias(owner)["by_project"]:
        if project["sample_count"] < min_samples \
                or not project["bias_ratio"] \
                or project["bias_ratio"] < threshold:
            continue
        evaluated += 1
        with transaction.atomic():
            run, created = _fire(
                owner, "estimate_bias_alert",
                f"rule:estimate_bias:{project['project_id']}:"
                f"{jy}-{jm:02d}",
                entity_type="project",
                entity_id=uuid.UUID(project["project_id"]),
                detail=f"سوگیری برآورد {project['name']}",
                result={"project_id": project["project_id"],
                        "bias_ratio": project["bias_ratio"],
                        "pad_factor": project["pad_factor"]})
            if not created:
                continue
            notification, _ = _notify(
                owner, kind="estimate",
                title=f"برآوردهای «{project['name']}» کم‌اند",
                body=f"واقعی {project['bias_percent']}٪ بیشتر از برآورد "
                     f"است؛ پد خودکار ×{project['pad_factor']} اعمال "
                     "می‌شود.",
                entity_type="project",
                entity_id=uuid.UUID(project["project_id"]),
                url=f"/projects/{project['project_id']}",
                data={"rule_key": "estimate_bias_alert",
                      "bias_ratio": project["bias_ratio"],
                      "pad_factor": project["pad_factor"],
                      "sample_count": project["sample_count"]},
                dedupe_key=f"estimate_bias:{project['project_id']}:"
                           f"{jy}-{jm:02d}")
            run.result = {**run.result,
                          "notification_id": str(notification.id)}
            run.save(update_fields=["result", "updated_at"])
        actions.append({"project_id": project["project_id"],
                        "notification_id": str(notification.id),
                        "bias_ratio": project["bias_ratio"]})
    return evaluated, actions


_RULE_RUNNERS = {
    "task_done_kr_log": _rule_task_done_kr_log,
    "envelope_overspend_review": _rule_envelope_overspend,
    "contact_cadence_today": _rule_contact_cadence,
    "habit_shrink_suggestion": _rule_habit_shrink,
    "project_complete_archive_notes": _rule_project_archive,
    "deadline_near_notification": _rule_deadline_near,
    "canvas_next_freed": _rule_canvas_freed,
    "estimate_bias_alert": _rule_estimate_bias,
}


def run_rules(owner, rule_keys=None, today=None):
    """Run enabled default rules. Idempotent: a second run fires 0."""
    today = today or timezone.localdate()
    rows = ensure_rules(owner)
    keys = rule_keys or RULE_KEYS
    unknown = [k for k in keys if k not in RULE_KEYS]
    if unknown:
        raise ValidationError(f"unknown rules: {unknown}")
    results = []
    for key in keys:
        row = rows[key]
        definition = next(r for r in RULE_DEFINITIONS if r["key"] == key)
        config = {**definition["config"], **(row.config or {})}
        if not row.enabled:
            results.append({"key": key, "enabled": False,
                            "evaluated": 0, "fired": 0, "skipped": 0,
                            "actions": [], "status": "disabled"})
            continue
        evaluated, actions = _RULE_RUNNERS[key](owner, config, today)
        row.last_run_at = timezone.now()
        row.save(update_fields=["last_run_at", "updated_at"])
        results.append({"key": key, "enabled": True,
                        "evaluated": evaluated, "fired": len(actions),
                        "skipped": max(0, evaluated - len(actions)),
                        "actions": actions, "status": "ran",
                        "last_run_at": _iso(row.last_run_at)})
    return {"date": today.isoformat(), "jalali": jalali_dict(today),
            "results": results, "rules": results,
            "total_fired": sum(r["fired"] for r in results),
            "total_evaluated": sum(r["evaluated"] for r in results)}


# =====================================================================
# 66. DailySummary correlation card + year heatmap
# =====================================================================

def daily_series(owner, start_day, end_day, habit_id=None):
    """One row per day, bulk-aggregated (no per-day queries).

    Metrics: tasks_completed/created, focus_minutes (time entries +
    completed blocks), block_minutes, evening_block_minutes (blocks
    starting at/after 18:00 local), habit_completions/scheduled/score,
    german_adherence (the named habit when habit_id is given, else
    habits whose title mentions آلمانی/German/Deutsch, else overall
    habit score), spent/income IRR, people_touched, energy.
    Materialized DailySummary rows overlay energy/metrics when present.
    """
    Task, TimeEntry, TimeBlock = (_m("planner", "Task"),
                                  _m("planner", "TimeEntry"),
                                  _m("planner", "TimeBlock"))
    Habit, Record = _m("habits", "Habit"), _m("habits",
                                              "HabitCompletionRecord")
    Transaction, Interaction = (_m("finance", "Transaction"),
                                _m("people", "Interaction"))
    DailySummary, DailyPage = (_m("core", "DailySummary"),
                               _m("core", "DailyPage"))
    tz = phase3.scheduling_tz(owner)
    days = []
    day = start_day
    while day <= end_day:
        days.append(day)
        day += timedelta(days=1)
    rows = {d: {
        "date": d.isoformat(), "jalali": jalali_dict(d),
        "jalali_label": jalali_dict(d)["label"],
        "weekday_index": weekday_index_saturday(d),
        "tasks_completed": 0, "tasks_created": 0, "focus_minutes": 0,
        "block_minutes": 0, "evening_block_minutes": 0,
        "habit_completions": 0, "habit_scheduled": 0, "habit_score": 0.0,
        "german_completions": 0, "german_scheduled": 0,
        "german_adherence": None,
        "spent_irr": Decimal("0"), "income_irr": Decimal("0"),
        "people_touched": 0, "energy": None,
    } for d in days}
    start_dt = datetime.combine(start_day, time.min, tzinfo=tz)
    end_dt = datetime.combine(end_day + timedelta(days=1), time.min,
                              tzinfo=tz)

    def bucket(moment):
        if moment is None:
            return None
        local_day = moment.astimezone(tz).date() \
            if isinstance(moment, datetime) else moment
        return rows.get(local_day)

    for task in Task.objects.for_owner(owner).filter(
            Q(completed_at__gte=start_dt, completed_at__lt=end_dt)
            | Q(created_at__gte=start_dt, created_at__lt=end_dt)):
        row = bucket(task.completed_at)
        if row is not None and task.status == "done":
            row["tasks_completed"] += 1
        row = bucket(task.created_at)
        if row is not None:
            row["tasks_created"] += 1
    for entry in TimeEntry.objects.for_owner(owner).filter(
            start_time__gte=start_dt, start_time__lt=end_dt):
        row = bucket(entry.start_time)
        if row is None:
            continue
        if entry.duration:
            row["focus_minutes"] += int(
                entry.duration.total_seconds() // 60)
        elif entry.end_time:
            row["focus_minutes"] += int(
                (entry.end_time - entry.start_time).total_seconds() // 60)
    for block in TimeBlock.objects.for_owner(owner).filter(
            start__gte=start_dt, start__lt=end_dt, is_cancelled=False):
        row = bucket(block.start)
        if row is None:
            continue
        minutes = int((block.end - block.start).total_seconds() // 60)
        row["block_minutes"] += minutes
        if block.start.astimezone(tz).hour >= 18:
            row["evening_block_minutes"] += minutes
        if block.is_completed:
            row["focus_minutes"] += minutes
    if habit_id:
        german_ids = {registry.resolve(owner, "habit", habit_id).id}
    else:
        german_ids = {h.id for h in Habit.objects.for_owner(owner)
                      if any(word in h.title.lower() for word in
                             ("آلمان", "german", "deutsch"))}
    for record in Record.objects.for_owner(owner).filter(
            completion_date__gte=start_day, completion_date__lte=end_day):
        row = rows.get(record.completion_date)
        if row is None or record.is_freeze or record.is_rest:
            continue
        row["habit_scheduled"] += 1
        if record.status == "completed":
            row["habit_completions"] += 1
        if record.habit_id in german_ids:
            row["german_scheduled"] += 1
            if record.status == "completed":
                row["german_completions"] += 1
    for txn in Transaction.objects.for_owner(owner).filter(
            currency_code="IRR", date__gte=start_day, date__lte=end_day,
            transaction_type__in=("income", "expense")):
        row = rows.get(txn.date)
        if row is None:
            continue
        key = "income_irr" if txn.transaction_type == "income" \
            else "spent_irr"
        row[key] += Decimal(txn.amount)
    people = defaultdict(set)
    for interaction in Interaction.objects.for_owner(owner).filter(
            occurred_at__gte=start_dt, occurred_at__lt=end_dt):
        local_day = interaction.occurred_at.astimezone(tz).date()
        if local_day in rows:
            people[local_day].add(interaction.contact_id)
    for local_day, contacts in people.items():
        rows[local_day]["people_touched"] = len(contacts)
    for page in DailyPage.objects.for_owner(owner).filter(
            date__gte=start_day, date__lte=end_day):
        if page.date in rows and page.energy is not None:
            rows[page.date]["energy"] = page.energy
    for summary in DailySummary.objects.for_owner(owner).filter(
            date__gte=start_day, date__lte=end_day):
        row = rows.get(summary.date)
        if row is not None and row["energy"] is None \
                and summary.energy is not None:
            row["energy"] = summary.energy
    result = []
    for d in days:
        row = rows[d]
        row["habit_score"] = round(
            row["habit_completions"] / row["habit_scheduled"], 3) \
            if row["habit_scheduled"] else 0.0
        if german_ids:
            row["german_adherence"] = (
                round(row["german_completions"] / row["german_scheduled"], 3)
                if row["german_scheduled"] else None)
        else:
            row["german_adherence"] = row["habit_score"] \
                if row["habit_scheduled"] else None
        row["spent_irr"] = _money(row["spent_irr"])
        row["income_irr"] = _money(row["income_irr"])
        result.append(row)
    return result


def _pearson(xs, ys):
    pairs = [(x, y) for x, y in zip(xs, ys)
             if x is not None and y is not None]
    if len(pairs) < 3:
        return None, len(pairs)
    mean_x = statistics.mean(p[0] for p in pairs)
    mean_y = statistics.mean(p[1] for p in pairs)
    numerator = sum((x - mean_x) * (y - mean_y) for x, y in pairs)
    denominator = math.sqrt(
        sum((x - mean_x) ** 2 for x, _ in pairs)
        * sum((y - mean_y) ** 2 for _, y in pairs))
    if denominator == 0:
        return None, len(pairs)
    return round(numerator / denominator, 3), len(pairs)


def _correlation_card(key, title, x_key, x_label, y_key, y_label, rows):
    xs = [float(r[x_key]) if r.get(x_key) is not None else None
          for r in rows]
    ys = [float(r[y_key]) if r.get(y_key) is not None else None
          for r in rows]
    correlation, sample = _pearson(xs, ys)
    if correlation is None:
        strength, direction = "insufficient_data", "unknown"
        insight = "داده کافی برای همبستگی نیست (حداقل ۳ روز با هر دو مقدار)."
    else:
        magnitude = abs(correlation)
        strength = ("strong" if magnitude >= 0.7 else
                    "moderate" if magnitude >= 0.4 else
                    "weak" if magnitude >= 0.2 else "none")
        direction = "positive" if correlation > 0 else \
            "negative" if correlation < 0 else "none"
        insight = (
            f"همبستگی {correlation} بین {x_label} و {y_label} "
            f"در {sample} روز ({strength}/{direction})؛ "
            "همبستگی علیت نیست.")
    return {
        "key": key, "title": title,
        "x": x_key, "x_label": x_label, "y": y_key, "y_label": y_label,
        "correlation": correlation, "strength": strength,
        "direction": direction, "sample_days": sample,
        "insight": insight,
        "points": [{"date": r["date"], "jalali_label": r["jalali_label"],
                    "x": r.get(x_key), "y": r.get(y_key)}
                   for r in rows
                   if r.get(x_key) is not None
                   and r.get(y_key) is not None],
    }


def daily_correlation(owner, days=90, habit_id=None, end_day=None):
    """DailySummary correlation cards (66), e.g. German adherence vs
    evening block minutes."""
    days = max(7, min(int(days or 90), 366))
    end_day = end_day or timezone.localdate()
    start_day = end_day - timedelta(days=days - 1)
    rows = daily_series(owner, start_day, end_day, habit_id)
    cards = [
        _correlation_card(
            "german_vs_evening", "پایبندی آلمانی در برابر بلاک عصر",
            "german_adherence", "پایبندی آلمانی",
            "evening_block_minutes", "دقیقه بلاک عصر", rows),
        _correlation_card(
            "habit_vs_tasks", "امتیاز عادت در برابر تسک انجام‌شده",
            "habit_score", "امتیاز عادت",
            "tasks_completed", "تسک انجام‌شده", rows),
        _correlation_card(
            "focus_vs_tasks", "تمرکز در برابر تسک انجام‌شده",
            "focus_minutes", "دقیقه تمرکز",
            "tasks_completed", "تسک انجام‌شده", rows),
        _correlation_card(
            "energy_vs_spent", "انرژی در برابر خرج",
            "energy", "انرژی", "spent_irr", "خرج (ریال)", rows),
        _correlation_card(
            "people_vs_energy", "افراد لمس‌شده در برابر انرژی",
            "people_touched", "افراد لمس‌شده",
            "energy", "انرژی", rows),
    ]
    return {
        "from": start_day.isoformat(), "to": end_day.isoformat(),
        "jalali_from": jalali_dict(start_day),
        "jalali_to": jalali_dict(end_day), "days": days,
        "habit_id": habit_id,
        "cards": cards, "correlations": cards,
        "series": rows,
        "method": "Pearson correlation over daily rows; days missing "
                  "either metric are excluded per card",
    }


HEATMAP_METRICS = ("tasks_completed", "habit_score", "habit_completions",
                   "focus_minutes", "block_minutes",
                   "evening_block_minutes", "spent_irr", "income_irr",
                   "people_touched", "energy", "german_adherence")


def year_heatmap(owner, jalali_year=None, metric="habit_score"):
    """Jalali-year heatmap cells for one daily metric (66)."""
    if metric not in HEATMAP_METRICS:
        raise ValidationError(
            f"metric must be one of {', '.join(HEATMAP_METRICS)}")
    today = timezone.localdate()
    jalali_year = int(jalali_year or to_jalali(today)[0])
    start_day = from_jalali(jalali_year, 1, 1)
    end_day = from_jalali(jalali_year + 1, 1, 1) - timedelta(days=1)
    rows = daily_series(owner, start_day, end_day)
    values = [float(r[metric]) for r in rows if r.get(metric) is not None]
    maximum = max(values) if values else 0
    cells = []
    for row in rows:
        raw = row.get(metric)
        value = float(raw) if raw is not None else None
        if value is None or value == 0 or maximum == 0:
            level = 0
        else:
            level = min(4, max(1, math.ceil(value / maximum * 4)))
        jy, jm, jd = to_jalali(date.fromisoformat(row["date"]))
        cells.append({
            "date": row["date"], "jalali": row["jalali"],
            "jalali_label": row["jalali_label"],
            "jalali_year": jy, "jalali_month": jm, "jalali_day": jd,
            "weekday_index": row["weekday_index"],
            "value": raw, "level": level,
            "is_future": date.fromisoformat(row["date"]) > today})
    months = []
    for month in range(1, 13):
        month_cells = [c for c in cells if c["jalali_month"] == month]
        month_values = [float(c["value"]) for c in month_cells
                        if c["value"] is not None]
        months.append({
            "month": month, "month_name": MONTH_NAMES_FA[month - 1],
            "days": jalali_month_length(jalali_year, month),
            "total": round(sum(month_values), 2),
            "average": round(statistics.mean(month_values), 3)
            if month_values else 0,
            "active_days": sum(1 for v in month_values if v > 0),
            "cells": month_cells})
    return {
        "jalali_year": jalali_year, "year_jalali": jalali_year,
        "metric": metric,
        "start_date": start_day.isoformat(),
        "end_date": end_day.isoformat(),
        "max_value": maximum,
        "total": round(sum(values), 2),
        "active_days": sum(1 for v in values if v > 0),
        "cells": cells, "days": cells, "months": months,
    }


# =====================================================================
# 67. Weekly plan-adherence score + trend + disable setting
# =====================================================================

def _week_adherence(owner, week_start):
    """Score one Jalali week: block minutes kept 50%, tasks due done
    30%, habit adherence 20% (weights renormalize when a part has no
    plan). Work blocks do not count as personal plan."""
    week_end = week_start + timedelta(days=6)
    tz = phase3.scheduling_tz(owner)
    start_dt = datetime.combine(week_start, time.min, tzinfo=tz)
    end_dt = datetime.combine(week_end + timedelta(days=1), time.min,
                              tzinfo=tz)
    Task, TimeBlock, Record = (_m("planner", "Task"),
                               _m("planner", "TimeBlock"),
                               _m("habits", "HabitCompletionRecord"))
    planned = kept = 0
    for block in TimeBlock.objects.for_owner(owner).filter(
            start__gte=start_dt, start__lt=end_dt, is_cancelled=False
    ).exclude(kind="work").select_related("task"):
        minutes = int((block.end - block.start).total_seconds() // 60)
        planned += minutes
        if block.is_completed or (block.task_id
                                  and block.task.status == "done"):
            kept += minutes
    tasks_due = list(Task.objects.for_owner(owner).filter(
        due_date__gte=start_dt, due_date__lt=end_dt).exclude(
        status="cancelled"))
    tasks_done = sum(1 for t in tasks_due if t.status == "done")
    records = [r for r in Record.objects.for_owner(owner).filter(
        completion_date__gte=week_start, completion_date__lte=week_end)
        if not r.is_freeze and not r.is_rest]
    habit_done = sum(1 for r in records if r.status == "completed")
    parts = []
    if planned:
        parts.append(("blocks", 0.5, kept / planned))
    if tasks_due:
        parts.append(("tasks", 0.3, tasks_done / len(tasks_due)))
    if records:
        parts.append(("habits", 0.2, habit_done / len(records)))
    if parts:
        total_weight = sum(w for _, w, _ in parts)
        score = round(sum(w * v for _, w, v in parts) / total_weight
                      * 100, 1)
    else:
        score = None
    return {
        "week_start": week_start.isoformat(),
        "week_end": week_end.isoformat(),
        "jalali_week_start": jalali_dict(week_start),
        "jalali_week_end": jalali_dict(week_end),
        "score": score,
        "planned_block_minutes": planned,
        "kept_block_minutes": kept,
        "block_adherence": round(kept / planned, 3) if planned else None,
        "tasks_due": len(tasks_due), "tasks_done": tasks_done,
        "task_adherence": round(tasks_done / len(tasks_due), 3)
        if tasks_due else None,
        "habits_scheduled": len(records), "habits_done": habit_done,
        "habit_adherence": round(habit_done / len(records), 3)
        if records else None,
        "parts": [{"key": k, "weight": w, "value": round(v, 3)}
                  for k, w, v in parts],
    }


def plan_adherence(owner, anchor=None, weeks=8, *, force=False):
    """Weekly plan-adherence score (not raw task count) + trend (67).
    Disabled via settings: returns enabled=false and no score."""
    settings = _settings(owner)
    enabled = bool(getattr(settings, "plan_adherence_enabled", True))
    weeks = max(1, min(int(weeks or 8), 52))
    anchor = anchor or timezone.localdate()
    current_start = week_start_saturday(anchor)
    if not enabled and not force:
        return {"enabled": False, "score": None, "trend": [],
                "weeks": [], "current": None,
                "week_start": current_start.isoformat(),
                "message": "امتیاز پایبندی به برنامه خاموش است."}
    trend = [_week_adherence(owner, current_start
                             - timedelta(days=7 * offset))
             for offset in range(weeks - 1, -1, -1)]
    current = trend[-1]
    previous_scores = [w["score"] for w in trend[:-1]
                       if w["score"] is not None]
    delta = None
    if current["score"] is not None and previous_scores:
        delta = round(current["score"]
                      - statistics.mean(previous_scores), 1)
    return {
        "enabled": enabled, "score": current["score"],
        "current": current, "week": current,
        "week_start": current["week_start"],
        "week_end": current["week_end"],
        "jalali_week_start": current["jalali_week_start"],
        "trend": trend, "weeks": trend,
        "sparkline": [w["score"] for w in trend],
        "delta_vs_previous_average": delta,
        "method": "blocks kept 50% + tasks due done 30% + habit "
                  "adherence 20%, renormalized; work blocks excluded",
    }


def update_plan_adherence_setting(owner, data):
    row = _settings(owner)
    if data and "enabled" in data:
        row.plan_adherence_enabled = _bool(data["enabled"])
    elif data and "plan_adherence_enabled" in data:
        row.plan_adherence_enabled = _bool(data["plan_adherence_enabled"])
    else:
        row.plan_adherence_enabled = not row.plan_adherence_enabled
    row.save(update_fields=["plan_adherence_enabled", "updated_at"])
    return {"enabled": bool(row.plan_adherence_enabled),
            "plan_adherence_enabled": bool(row.plan_adherence_enabled)}
