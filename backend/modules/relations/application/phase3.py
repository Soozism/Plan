"""Phase-3 application layer: time & planning (features 18-20, 23,
26, 27, 29-32, 34, 37, 41, 42, 48, 49).

Cross-module by design, like phase2.py: models live in their own
modules, the computations that span modules live here. Defaults
(stated in README): scheduling timezone = UserSettings.timezone,
falling back to Asia/Tehran when unset/UTC (Jalali/Rial product);
planned-focus capacity 300 min/day (settings), work Sat-Wed
09:00-18:00, awake 08:00-01:00; personal scheduling window =
awake minus work; auto-scheduling is a deterministic greedy
earliest-fit proposal, never auto-applied unless ``apply=true``.
"""
from __future__ import annotations

import re
import uuid
from datetime import date, datetime, time, timedelta
from datetime import timezone as dt_timezone
from decimal import Decimal
from zoneinfo import ZoneInfo

from django.apps import apps
from django.db.models import Q, Sum
from django.utils import timezone

from modules.relations.application import phase2, registry
from modules.relations.infrastructure.models import Link
from shared.domain.exceptions import NotFoundError, ValidationError
from shared.utilities.jalali import (
    from_jalali, jalali_dict, jalali_month_length, to_jalali,
    week_start_saturday, weekday_index_saturday)

OPEN_TASK = ("inbox", "todo", "in_progress")
PRIORITY_WEIGHT = {"urgent": 0, "high": 1, "medium": 2, "low": 3}
FA_DIGITS = str.maketrans("۰۱۲۳۴۵۶۷۸۹٠١٢٣٤٥٦٧٨٩", "01234567890123456789")


def _m(app, name):
    return apps.get_model(app, name)


def _iso(value):
    return value.isoformat() if value else None


def _money(value) -> str:
    return str(Decimal(value or 0).quantize(Decimal("0.01")))


# --- parsing helpers ---------------------------------------------------------

def parse_date(value, *, jalali=False, default=None):
    """Accept date/datetime/'YYYY-MM-DD' (Gregorian, or Jalali when
    ``jalali=True`` or the year is < 1700)."""
    if value in (None, ""):
        return default
    if isinstance(value, datetime):
        return value.date()
    if isinstance(value, date):
        return value
    text = str(value).strip().translate(FA_DIGITS)
    match = re.match(r"^(\d{4})[-/](\d{1,2})[-/](\d{1,2})", text)
    if not match:
        raise ValidationError(f"Invalid date: {value!r} (want YYYY-MM-DD)")
    y, m, d = (int(g) for g in match.groups())
    if jalali or y < 1700:
        try:
            return from_jalali(y, m, d)
        except ValueError as exc:
            raise ValidationError(str(exc))
    try:
        return date(y, m, d)
    except ValueError as exc:
        raise ValidationError(str(exc))


def parse_datetime(value, tz=None):
    if value in (None, ""):
        return None
    if isinstance(value, datetime):
        dt = value
    else:
        text = str(value).strip().replace("Z", "+00:00")
        try:
            dt = datetime.fromisoformat(text)
        except ValueError:
            day = parse_date(text)
            dt = datetime.combine(day, time(9, 0))
    if timezone.is_naive(dt):
        dt = timezone.make_aware(dt, tz or ZoneInfo("Asia/Tehran"))
    return dt


def jalali_label(day):
    return jalali_dict(day) if day else None


def day_dict(day):
    return {"date": day.isoformat(), "jalali": jalali_dict(day),
            "weekday": day.strftime("%A"),
            "weekday_index": weekday_index_saturday(day)}


# --- settings / windows / capacity (19, 31, 32) ------------------------------

def scheduling_tz(owner):
    row = phase2.user_settings(owner)
    name = (row.timezone or "").strip()
    if not name or name.upper() == "UTC":
        name = "Asia/Tehran"
    try:
        return ZoneInfo(name)
    except Exception:
        return ZoneInfo("Asia/Tehran")


def capacity_settings(owner):
    row = phase2.user_settings(owner)
    daily = int(row.daily_capacity_minutes or 300)
    weekly = int(row.weekly_capacity_minutes or 0) or daily * 7
    return {"daily_capacity_minutes": daily,
            "weekly_capacity_minutes": weekly,
            "capacity_by_weekday": row.capacity_by_weekday or {},
            "timezone": str(scheduling_tz(owner))}


def capacity_for_date(owner, day) -> int:
    caps = capacity_settings(owner)
    override = caps["capacity_by_weekday"].get(str(day.weekday()))
    if override is not None:
        return int(override)
    return caps["daily_capacity_minutes"]


def _window(owner, name):
    """(days:set[int], start:time, end:time) for work/awake."""
    row = phase2.user_settings(owner)
    windows = (row.scheduling_windows or {}).get(name) or {}
    if name == "work":
        days = windows.get("days") or row.work_days or [5, 6, 0, 1, 2]
        start = windows.get("start") or row.work_start.strftime("%H:%M")
        end = windows.get("end") or row.work_end.strftime("%H:%M")
    else:
        days = windows.get("days") or list(range(7))
        start = windows.get("start") or row.awake_start.strftime("%H:%M")
        end = windows.get("end") or row.awake_end.strftime("%H:%M")

    def _t(value):
        if isinstance(value, time):
            return value
        parts = str(value).split(":")
        return time(int(parts[0]), int(parts[1]) if len(parts) > 1 else 0)
    return set(int(d) for d in days), _t(start), _t(end)


def _interval(day, start_t, end_t, tz):
    start = datetime.combine(day, start_t, tzinfo=tz)
    end = datetime.combine(day, end_t, tzinfo=tz)
    if end <= start:  # crosses midnight (awake 08:00-01:00)
        end += timedelta(days=1)
    return start, end


def windows_for_date(owner, day, kind="personal"):
    """Allowed scheduling intervals starting on ``day`` (aware, tz).

    kind: personal = awake minus work; work = work window;
    awake = whole awake window.
    """
    tz = scheduling_tz(owner)
    awake_days, awake_start, awake_end = _window(owner, "awake")
    work_days, work_start, work_end = _window(owner, "work")
    awake = _interval(day, awake_start, awake_end, tz) \
        if day.weekday() in awake_days else None
    work = _interval(day, work_start, work_end, tz) \
        if day.weekday() in work_days else None
    if kind == "work":
        return [work] if work else []
    if kind == "awake":
        return [awake] if awake else []
    if awake is None:
        return []
    if work is None:
        return [awake]
    out = []
    if awake[0] < work[0]:
        out.append((awake[0], min(work[0], awake[1])))
    if work[1] < awake[1]:
        out.append((max(work[1], awake[0]), awake[1]))
    return [(s, e) for s, e in out if e > s]


def _subtract(intervals, busy):
    """intervals minus busy [(start,end), ...] -> free intervals."""
    free = list(intervals)
    for b_start, b_end in sorted(busy):
        nxt = []
        for start, end in free:
            if b_end <= start or b_start >= end:
                nxt.append((start, end))
                continue
            if start < b_start:
                nxt.append((start, b_start))
            if b_end < end:
                nxt.append((b_end, end))
        free = nxt
    return [(s, e) for s, e in free if e > s]


def busy_intervals(owner, start, end, exclude_block_id=None):
    TimeBlock = _m("planner", "TimeBlock")
    CalendarEvent = _m("planner", "CalendarEvent")
    busy = []
    blocks = TimeBlock.objects.filter(
        owner=owner, is_deleted=False, is_cancelled=False,
        start__lt=end, end__gt=start)
    if exclude_block_id:
        blocks = blocks.exclude(id=exclude_block_id)
    for block in blocks:
        busy.append((block.start, block.end))
    for event in CalendarEvent.objects.filter(
            owner=owner, is_deleted=False, start__lt=end, end__gt=start) \
            .exclude(status="cancelled"):
        busy.append((event.start, event.end))
    return sorted(busy)


def conflicts_for(owner, start, end, exclude_block_id=None):
    """Overlapping blocks/events for a proposed slot (19)."""
    TimeBlock = _m("planner", "TimeBlock")
    CalendarEvent = _m("planner", "CalendarEvent")
    out = []
    blocks = TimeBlock.objects.filter(
        owner=owner, is_deleted=False, is_cancelled=False,
        start__lt=end, end__gt=start).select_related("task")
    if exclude_block_id:
        blocks = blocks.exclude(id=exclude_block_id)
    for block in blocks:
        out.append({"kind": "time_block", "id": str(block.id),
                    "title": block_title(block),
                    "start": _iso(block.start), "end": _iso(block.end),
                    "overlap_minutes": _overlap_minutes(
                        start, end, block.start, block.end)})
    for event in CalendarEvent.objects.filter(
            owner=owner, is_deleted=False, start__lt=end, end__gt=start) \
            .exclude(status="cancelled"):
        out.append({"kind": "calendar_event", "id": str(event.id),
                    "title": event.title, "start": _iso(event.start),
                    "end": _iso(event.end),
                    "overlap_minutes": _overlap_minutes(
                        start, end, event.start, event.end)})
    return sorted(out, key=lambda c: c["start"])


def _overlap_minutes(a_start, a_end, b_start, b_end):
    seconds = (min(a_end, b_end) - max(a_start, b_start)).total_seconds()
    return max(0, int(seconds // 60))


def block_title(block):
    if getattr(block, "title", ""):
        return block.title
    task = getattr(block, "task", None)
    return task.title if task else "Time block"


def block_payload(owner, block):
    tz = scheduling_tz(owner)
    return {
        "id": str(block.id), "type": "time_block",
        "task_id": str(block.task_id) if block.task_id else None,
        "task": str(block.task_id) if block.task_id else None,
        "title": block_title(block), "kind": block.kind,
        "start": _iso(block.start), "end": _iso(block.end),
        "start_local": block.start.astimezone(tz).isoformat(),
        "end_local": block.end.astimezone(tz).isoformat(),
        "date": block.start.astimezone(tz).date().isoformat(),
        "minutes": int((block.end - block.start).total_seconds() // 60),
        "duration_minutes": int(
            (block.end - block.start).total_seconds() // 60),
        "is_completed": block.is_completed,
        "is_cancelled": block.is_cancelled,
        "timezone": block.timezone,
        "created_at": _iso(block.created_at),
        "updated_at": _iso(block.updated_at),
    }


def _day_bounds(owner, day):
    tz = scheduling_tz(owner)
    start = datetime.combine(day, time.min, tzinfo=tz)
    return start, start + timedelta(days=1)


def planned_minutes(owner, day, *, kinds_exclude=("work",)):
    """Block minutes attributed to local ``day`` (split at midnight)."""
    TimeBlock = _m("planner", "TimeBlock")
    start, end = _day_bounds(owner, day)
    total = 0
    blocks = TimeBlock.objects.filter(
        owner=owner, is_deleted=False, is_cancelled=False,
        start__lt=end, end__gt=start)
    if kinds_exclude:
        blocks = blocks.exclude(kind__in=list(kinds_exclude))
    for block in blocks:
        total += _overlap_minutes(start, end, block.start, block.end)
    return total


def day_capacity(owner, day):
    """Capacity accounting for one local day (19/30/32)."""
    Task = _m("planner", "Task")
    tz = scheduling_tz(owner)
    capacity = capacity_for_date(owner, day)
    planned = planned_minutes(owner, day)
    work_planned = planned_minutes(owner, day, kinds_exclude=()) - planned
    start, end = _day_bounds(owner, day)
    estimate = 0
    for task in Task.objects.filter(
            owner=owner, is_deleted=False, status__in=OPEN_TASK,
            due_date__gte=start, due_date__lt=end):
        if task.estimated_duration:
            estimate += int(task.estimated_duration.total_seconds() // 60)
    personal_windows = windows_for_date(owner, day, "personal")
    window_minutes = sum(int((e - s).total_seconds() // 60)
                         for s, e in personal_windows)
    busy = busy_intervals(owner, start, end + timedelta(days=1))
    free_window = sum(int((e - s).total_seconds() // 60)
                      for s, e in _subtract(personal_windows, busy))
    over = planned > capacity
    ratio = round(planned / capacity, 3) if capacity else 0
    return {
        **day_dict(day),
        "capacity_minutes": capacity,
        "capacity_hours": round(capacity / 60, 2),
        "planned_minutes": planned,
        "planned_hours": round(planned / 60, 2),
        "work_block_minutes": work_planned,
        "estimate_due_minutes": estimate,
        "remaining_minutes": capacity - planned,
        "free_capacity_minutes": max(
            0, min(capacity - planned, free_window)),
        "window_minutes": window_minutes,
        "free_window_minutes": free_window,
        "utilization": ratio,
        "is_over": over, "overcommitted": over,
        "excess_minutes": max(0, planned - capacity),
        "status": "red" if over else ("amber" if ratio >= 0.85 else "green"),
        "color": "red" if over else ("amber" if ratio >= 0.85 else "green"),
        "windows": [{"start": s.isoformat(), "end": e.isoformat()}
                    for s, e in personal_windows],
        "work_window": [{"start": s.isoformat(), "end": e.isoformat()}
                        for s, e in windows_for_date(owner, day, "work")],
        "timezone": str(tz),
    }


def overcommit_dialog(owner, days):
    """Explicit overcommit dialog data (31): which days, by how
    much, which blocks, and deterministic move suggestions."""
    TimeBlock = _m("planner", "TimeBlock")
    out = []
    for day in days:
        cap = day_capacity(owner, day)
        if not cap["is_over"]:
            continue
        start, end = _day_bounds(owner, day)
        blocks = [block_payload(owner, b) for b in TimeBlock.objects.filter(
            owner=owner, is_deleted=False, is_cancelled=False,
            start__lt=end, end__gt=start).exclude(kind="work")
            .select_related("task").order_by("start")]
        # Suggest moving the latest blocks that cover the excess.
        excess, suggestions = cap["excess_minutes"], []
        for block in reversed(blocks):
            if excess <= 0:
                break
            suggestions.append({
                "action": "move_block", "block_id": block["id"],
                "title": block["title"], "minutes": block["minutes"],
                "reason": "latest block covering the excess"})
            excess -= block["minutes"]
        out.append({**cap, "blocks": blocks, "suggestions": suggestions,
                    "message": (
                        f"{cap['planned_hours']}h planned vs "
                        f"{cap['capacity_hours']}h capacity on "
                        f"{day.isoformat()} ({cap['jalali']['label']})")})
    return out


def workload(owner, anchor=None):
    """Workload capacity per Jalali day/week, red when over (32)."""
    anchor = anchor or timezone.localdate()
    week_start = week_start_saturday(anchor)
    days = [day_capacity(owner, week_start + timedelta(days=i))
            for i in range(7)]
    caps = capacity_settings(owner)
    planned = sum(d["planned_minutes"] for d in days)
    capacity = caps["weekly_capacity_minutes"]
    # Weekly capacity is the sum of daily caps unless overridden
    # above the daily sum.
    daily_sum = sum(d["capacity_minutes"] for d in days)
    if capacity == caps["daily_capacity_minutes"] * 7:
        capacity = daily_sum
    over = planned > capacity or any(d["is_over"] for d in days)
    return {
        "week_start": week_start.isoformat(),
        "week_end": (week_start + timedelta(days=6)).isoformat(),
        "jalali_week_start": jalali_dict(week_start),
        "jalali_week_end": jalali_dict(week_start + timedelta(days=6)),
        "anchor_date": anchor.isoformat(),
        "days": days,
        "capacity_minutes": capacity,
        "capacity_hours": round(capacity / 60, 2),
        "planned_minutes": planned,
        "planned_hours": round(planned / 60, 2),
        "remaining_minutes": capacity - planned,
        "free_capacity_minutes": sum(
            d["free_capacity_minutes"] for d in days),
        "is_over": over, "overcommitted": over,
        "status": "red" if over else "green",
        "color": "red" if over else "green",
        "overcommitted_days": [d["date"] for d in days if d["is_over"]],
        "overcommit": overcommit_dialog(
            owner, [week_start + timedelta(days=i) for i in range(7)]),
        "settings": {**phase2.settings_dict(owner), **caps},
    }


# --- hourly calendar + drag move (19) ----------------------------------------

def hourly_calendar(owner, anchor=None, days=7):
    """Hourly grid data: per day, blocks/events, capacity, conflicts."""
    TimeBlock = _m("planner", "TimeBlock")
    CalendarEvent = _m("planner", "CalendarEvent")
    anchor = anchor or timezone.localdate()
    days = max(1, min(31, int(days or 7)))
    tz = scheduling_tz(owner)
    out_days = []
    for offset in range(days):
        day = anchor + timedelta(days=offset)
        start, end = _day_bounds(owner, day)
        blocks = [block_payload(owner, b) for b in TimeBlock.objects.filter(
            owner=owner, is_deleted=False, is_cancelled=False,
            start__lt=end, end__gt=start).select_related("task")
            .order_by("start")]
        events = []
        for event in CalendarEvent.objects.filter(
                owner=owner, is_deleted=False, start__lt=end,
                end__gt=start).exclude(status="cancelled").order_by("start"):
            events.append({
                "id": str(event.id), "type": "calendar_event",
                "title": event.title, "event_type": event.event_type,
                "start": _iso(event.start), "end": _iso(event.end),
                "start_local": event.start.astimezone(tz).isoformat(),
                "end_local": event.end.astimezone(tz).isoformat(),
                "all_day": event.all_day, "location": event.location,
                "task_id": str(event.task_id) if event.task_id else None,
                "contact_ids": [str(c) for c in
                                event.contacts.values_list("id", flat=True)],
            })
        # Pairwise conflicts inside the day.
        items = [(b["start"], b["end"], b["id"], b["title"], "time_block")
                 for b in blocks] + \
                [(e["start"], e["end"], e["id"], e["title"],
                  "calendar_event") for e in events]
        day_conflicts = []
        parsed = [(parse_datetime(s), parse_datetime(e), i, t, k)
                  for s, e, i, t, k in items]
        for i in range(len(parsed)):
            for j in range(i + 1, len(parsed)):
                overlap = _overlap_minutes(
                    parsed[i][0], parsed[i][1], parsed[j][0], parsed[j][1])
                if overlap:
                    day_conflicts.append({
                        "a_id": parsed[i][2], "a_title": parsed[i][3],
                        "a_kind": parsed[i][4], "b_id": parsed[j][2],
                        "b_title": parsed[j][3], "b_kind": parsed[j][4],
                        "overlap_minutes": overlap})
        cap = day_capacity(owner, day)
        out_days.append({
            **day_dict(day), "is_today": day == timezone.localdate(),
            "blocks": blocks, "events": events,
            "hours": list(range(24)),
            "capacity": cap, "capacity_minutes": cap["capacity_minutes"],
            "planned_minutes": cap["planned_minutes"],
            "is_over": cap["is_over"], "status": cap["status"],
            "conflicts": day_conflicts,
            "has_conflicts": bool(day_conflicts),
        })
    return {"anchor_date": anchor.isoformat(), "days": out_days,
            "timezone": str(tz),
            "settings": {**phase2.settings_dict(owner),
                         **capacity_settings(owner)},
            "overcommit": overcommit_dialog(
                owner, [anchor + timedelta(days=i) for i in range(days)])}


def create_block(owner, data):
    """Create a time block (task or titled) with conflict reporting.

    Default keeps the legacy hard-conflict behaviour (409 with the
    conflict list in details); ``force``/``allow_conflict`` creates
    anyway and returns the conflicts alongside.
    """
    TimeBlock = _m("planner", "TimeBlock")
    Task = _m("planner", "Task")
    tz = scheduling_tz(owner)
    start = parse_datetime(data.get("start"), tz)
    end = parse_datetime(data.get("end"), tz)
    if not start or not end:
        raise ValidationError("start and end are required")
    if end <= start:
        raise ValidationError("end must be after start")
    task = None
    task_id = data.get("task_id") or data.get("task")
    if task_id:
        task = Task.objects.filter(
            owner=owner, id=task_id, is_deleted=False).first()
        if task is None:
            raise NotFoundError("task not found")
    title = (data.get("title") or "").strip()
    if not task and not title:
        raise ValidationError("task_id or title is required")
    kind = data.get("kind") or ("task" if task else "focus")
    if kind not in ("task", "focus", "work", "personal", "habit",
                    "event", "buffer"):
        raise ValidationError(f"Unknown block kind: {kind}")
    conflicts = conflicts_for(owner, start, end)
    force = bool(data.get("force") or data.get("allow_conflict"))
    if conflicts and not force:
        from shared.domain.exceptions import ConflictError
        raise ConflictError(
            f"Time slot conflicts with {len(conflicts)} existing item(s)",
            conflicts=conflicts)
    block = TimeBlock.objects.create(
        owner=owner, task=task, title=title, kind=kind, start=start,
        end=end, timezone=data.get("timezone") or str(tz))
    payload = block_payload(owner, block)
    payload["conflicts"] = conflicts
    payload["capacity"] = day_capacity(
        owner, start.astimezone(tz).date())
    return payload


def move_block(owner, block_id, data):
    """Drag move/resize a block; reports conflicts + capacity (19)."""
    TimeBlock = _m("planner", "TimeBlock")
    block = TimeBlock.objects.filter(
        owner=owner, id=block_id, is_deleted=False).first()
    if block is None:
        raise NotFoundError("time block not found")
    tz = scheduling_tz(owner)
    duration = block.end - block.start
    start = parse_datetime(data.get("start"), tz) or block.start
    end = parse_datetime(data.get("end"), tz)
    if end is None:
        end = start + duration
    if end <= start:
        raise ValidationError("end must be after start")
    conflicts = conflicts_for(owner, start, end, exclude_block_id=block.id)
    force = bool(data.get("force") or data.get("allow_conflict"))
    if conflicts and not force and not data.get("dry_run"):
        from shared.domain.exceptions import ConflictError
        raise ConflictError(
            f"Time slot conflicts with {len(conflicts)} existing item(s)",
            conflicts=conflicts)
    if not data.get("dry_run"):
        block.start, block.end = start, end
        if data.get("title") is not None:
            block.title = data["title"]
        if data.get("kind"):
            block.kind = data["kind"]
        block.save(update_fields=["start", "end", "title", "kind",
                                  "updated_at"])
    payload = block_payload(owner, block)
    if data.get("dry_run"):
        payload["start"], payload["end"] = _iso(start), _iso(end)
    payload["conflicts"] = conflicts
    payload["capacity"] = day_capacity(owner, start.astimezone(tz).date())
    payload["dry_run"] = bool(data.get("dry_run"))
    return payload


# --- Gantt (18) ----------------------------------------------------------------

def _range_for(owner, entity_type, obj):
    """(start_date, end_date) for a Gantt bar, derived when partial."""
    Task = _m("planner", "Task")
    if entity_type == "task":
        start = obj.start_date.date() if obj.start_date else None
        end = obj.due_date.date() if obj.due_date else None
        estimate_days = 1
        if obj.estimated_duration:
            estimate_days = max(
                1, round(obj.estimated_duration.total_seconds() / 3600 / 5))
        if start and not end:
            end = start + timedelta(days=estimate_days)
        if end and not start:
            start = end - timedelta(days=estimate_days)
        if not start and not end:
            start = obj.created_at.date()
            end = start + timedelta(days=estimate_days)
        return start, max(end, start + timedelta(days=1)) \
            if end == start else end
    if entity_type == "project":
        start = obj.start_date.date() if obj.start_date else None
        end = obj.target_date.date() if obj.target_date else None
        tasks = Task.objects.filter(
            owner=owner, project_id=obj.id, is_deleted=False)
        starts = [t.start_date.date() for t in tasks if t.start_date]
        ends = [t.due_date.date() for t in tasks if t.due_date]
        start = start or (min(starts) if starts else obj.created_at.date())
        end = end or (max(ends) if ends else start + timedelta(days=30))
        return start, max(end, start + timedelta(days=1))
    # goal
    start = obj.start_date or obj.created_at.date()
    end = obj.target_date or (start + timedelta(days=90))
    return start, max(end, start + timedelta(days=1))


def _dependencies(owner):
    """Task dependency edges from TaskDependency rows + blocks links."""
    TaskDependency = _m("planner", "TaskDependency")
    edges, seen = [], set()
    for dep in TaskDependency.objects.filter(owner=owner):
        key = (str(dep.predecessor_id), str(dep.successor_id))
        seen.add(key)
        edges.append({
            "source_type": "task", "source_id": key[0],
            "target_type": "task", "target_id": key[1],
            "relation_type": "blocks",
            "dependency_type": dep.dependency_type,
            "lag_days": round(dep.lag.total_seconds() / 86400, 2)
            if dep.lag else 0})
    for link in Link.objects.filter(
            owner=owner, is_deleted=False, relation_type="blocks",
            source_type="task", target_type="task"):
        key = (str(link.source_id), str(link.target_id))
        if key in seen:
            continue
        seen.add(key)
        edges.append({
            "source_type": "task", "source_id": key[0],
            "target_type": "task", "target_id": key[1],
            "relation_type": "blocks",
            "dependency_type": "finish_to_start", "lag_days": 0})
    return edges


def _critical_path(items, edges):
    """CPM longest path over task bars; returns (critical_ids, info)."""
    tasks = {i["id"]: i for i in items if i["type"] == "task"}
    duration = {tid: max(1.0, float(
        (parse_date(i["end_date"]) - parse_date(i["start_date"])).days))
        for tid, i in tasks.items()}
    preds = {tid: [] for tid in tasks}
    succs = {tid: [] for tid in tasks}
    for edge in edges:
        s, t = edge["source_id"], edge["target_id"]
        if s in tasks and t in tasks:
            preds[t].append(s)
            succs[s].append(t)
    # Kahn topological order (cycles: leftover nodes appended).
    indegree = {tid: len(preds[tid]) for tid in tasks}
    queue = sorted([t for t, d in indegree.items() if d == 0])
    order = []
    while queue:
        node = queue.pop(0)
        order.append(node)
        for nxt in sorted(succs[node]):
            indegree[nxt] -= 1
            if indegree[nxt] == 0:
                queue.append(nxt)
    order += [t for t in tasks if t not in order]
    earliest_start, earliest_finish, via = {}, {}, {}
    for node in order:
        best_pred, best_finish = None, 0.0
        for pred in preds[node]:
            if earliest_finish.get(pred, 0) > best_finish:
                best_finish = earliest_finish[pred]
                best_pred = pred
        earliest_start[node] = best_finish
        earliest_finish[node] = best_finish + duration[node]
        via[node] = best_pred
    project_duration = max(earliest_finish.values(), default=0.0)
    # Backward pass for slack.
    latest_finish = {}
    for node in reversed(order):
        if succs[node]:
            latest_finish[node] = min(
                latest_finish[s] - duration[s] for s in succs[node])
        else:
            latest_finish[node] = project_duration
    critical = set()
    if tasks:
        end_node = max(earliest_finish, key=lambda n: earliest_finish[n])
        node = end_node
        while node:
            critical.add(node)
            node = via.get(node)
    info = {}
    for tid in tasks:
        slack = round(latest_finish[tid] - earliest_finish[tid], 2)
        info[tid] = {"duration_days": duration[tid],
                     "earliest_start_offset": earliest_start[tid],
                     "slack_days": slack,
                     "is_critical": tid in critical}
    return critical, {"project_duration_days": project_duration,
                      "critical_path": [tid for tid in order
                                        if tid in critical],
                      "nodes": info}


def gantt(owner, from_date=None, to_date=None, types=None):
    """Gantt data: project/goal/task bars, dependency arrows,
    critical path, Jalali axis months (18)."""
    Project, Goal, Task = (_m("projects", "Project"), _m("goals", "Goal"),
                           _m("planner", "Task"))
    types = types or ["project", "goal", "task"]
    items = []
    if "project" in types:
        for project in Project.objects.filter(owner=owner, is_deleted=False):
            start, end = _range_for(owner, "project", project)
            tasks = Task.objects.filter(
                owner=owner, project_id=project.id, is_deleted=False)
            total = tasks.count()
            done = tasks.filter(status="done").count()
            items.append(_gantt_item(
                "project", project, project.name, start, end,
                status=project.status,
                progress=round(100 * done / total, 1) if total else 0,
                area_id=project.area_id))
    if "goal" in types:
        for goal in Goal.objects.filter(owner=owner, is_deleted=False):
            start, end = _range_for(owner, "goal", goal)
            progress = phase2.goal_progress(owner, goal)
            items.append(_gantt_item(
                "goal", goal, goal.title, start, end, status=goal.status,
                progress=progress.get("progress_percent", 0),
                parent_id=goal.parent_goal_id, area_id=goal.area_id,
                health=phase2.goal_health(owner, goal)))
    if "task" in types:
        for task in Task.objects.filter(owner=owner, is_deleted=False) \
                .exclude(status="cancelled"):
            start, end = _range_for(owner, "task", task)
            items.append(_gantt_item(
                "task", task, task.title, start, end, status=task.status,
                progress=100 if task.status == "done" else 0,
                parent_id=task.project_id or task.goal_id,
                project_id=task.project_id, goal_id=task.goal_id,
                priority=task.priority, horizon=task.horizon,
                rollover_count=task.rollover_count,
                estimate_minutes=int(
                    task.estimated_duration.total_seconds() // 60)
                if task.estimated_duration else None))
    if from_date:
        items = [i for i in items if parse_date(i["end_date"]) >= from_date]
    if to_date:
        items = [i for i in items if parse_date(i["start_date"]) <= to_date]
    item_ids = {i["id"] for i in items}
    edges = [e for e in _dependencies(owner)
             if e["source_id"] in item_ids and e["target_id"] in item_ids]
    # Hierarchy edges project/goal -> task, parent goal -> goal.
    for item in items:
        if item.get("parent_id") and str(item["parent_id"]) in item_ids:
            edges.append({
                "source_type": "project" if item["type"] == "task"
                else "goal",
                "source_id": str(item["parent_id"]),
                "target_type": item["type"], "target_id": item["id"],
                "relation_type": "contains", "dependency_type": "",
                "lag_days": 0})
    critical, cp_info = _critical_path(items, edges)
    for item in items:
        node = cp_info["nodes"].get(item["id"], {})
        item["is_critical"] = item["id"] in critical
        item["slack_days"] = node.get("slack_days")
        item["dependencies"] = [e["source_id"] for e in edges
                                if e["target_id"] == item["id"]
                                and e["relation_type"] == "blocks"]
        item["dependents"] = [e["target_id"] for e in edges
                              if e["source_id"] == item["id"]
                              and e["relation_type"] == "blocks"]
        # Dependency date violation: predecessor ends after start.
        item["dependency_violation"] = any(
            parse_date(next(i["end_date"] for i in items
                            if i["id"] == dep)) >
            parse_date(item["start_date"])
            for dep in item["dependencies"])
    # Jalali month axis covering the item range.
    axis = []
    if items:
        range_start = min(parse_date(i["start_date"]) for i in items)
        range_end = max(parse_date(i["end_date"]) for i in items)
        jy, jm, _ = to_jalali(range_start)
        while True:
            month_start = from_jalali(jy, jm, 1)
            month_end = month_start + timedelta(
                days=jalali_month_length(jy, jm) - 1)
            axis.append({"jalali_year": jy, "jalali_month": jm,
                         "label": f"{jy:04d}-{jm:02d}",
                         "month_name": jalali_dict(month_start)["month_name"],
                         "start_date": month_start.isoformat(),
                         "end_date": month_end.isoformat()})
            if month_end >= range_end or len(axis) >= 60:
                break
            jm += 1
            if jm > 12:
                jm, jy = 1, jy + 1
    else:
        range_start = range_end = timezone.localdate()
    return {"items": items, "bars": items, "edges": edges,
            "dependencies": [e for e in edges
                             if e["relation_type"] == "blocks"],
            "critical_path": cp_info["critical_path"],
            "critical_path_days": cp_info["project_duration_days"],
            "range": {"start_date": range_start.isoformat(),
                      "end_date": range_end.isoformat(),
                      "jalali_start": jalali_dict(range_start),
                      "jalali_end": jalali_dict(range_end)},
            "axis": axis, "jalali_months": axis,
            "today": timezone.localdate().isoformat(),
            "jalali_today": jalali_dict(timezone.localdate())}


def _gantt_item(entity_type, obj, title, start, end, **extra):
    item = {"id": str(obj.id), "type": entity_type,
            "entity_type": entity_type, "title": title,
            "start_date": start.isoformat(), "end_date": end.isoformat(),
            "start": start.isoformat(), "end": end.isoformat(),
            "jalali_start": jalali_dict(start),
            "jalali_end": jalali_dict(end),
            "duration_days": max(1, (end - start).days)}
    for key, value in extra.items():
        item[key] = str(value) if isinstance(value, uuid.UUID) else value
    return item


def gantt_shift(owner, data):
    """Drag-shift proposal: move an entity, cascade dependents (18).

    ``{entity_type, id, delta_days|new_start, apply=false,
    shift_all=false}``. Dependents shift only as much as needed to
    keep finish-to-start (+lag); ``shift_all`` moves the whole
    downstream chain by the same delta.
    """
    entity_type = registry.normalize_type(
        data.get("entity_type") or data.get("type") or "task")
    entity_id = data.get("id") or data.get("entity_id")
    if not entity_id:
        raise ValidationError("id is required")
    obj = registry.resolve(owner, entity_type, entity_id)
    start, end = _range_for(owner, entity_type, obj)
    if data.get("new_start") or data.get("start_date"):
        new_start = parse_date(data.get("new_start") or data.get("start_date"))
        delta = (new_start - start).days
    else:
        delta = int(data.get("delta_days") or 0)
    duration = end - start
    proposed = {str(obj.id): (entity_type, obj, start + timedelta(days=delta),
                               end + timedelta(days=delta), "dragged")}
    # Cascade over task dependencies (BFS in edge order, repeat till
    # stable so chains propagate).
    Task = _m("planner", "Task")
    edges = _dependencies(owner)
    shift_all = bool(data.get("shift_all"))
    changed = True
    rounds = 0
    while changed and rounds < 50:
        changed, rounds = False, rounds + 1
        for edge in edges:
            if edge["source_id"] not in proposed:
                continue
            succ = Task.objects.filter(
                owner=owner, id=edge["target_id"], is_deleted=False).first()
            if succ is None:
                continue
            s_start, s_end = _range_for(owner, "task", succ)
            if str(succ.id) in proposed:
                s_start, s_end = proposed[str(succ.id)][2:4]
            pred_end = proposed[edge["source_id"]][3]
            earliest = pred_end + timedelta(days=edge["lag_days"] or 0)
            if shift_all:
                target_start = s_start + timedelta(days=delta) \
                    if str(succ.id) not in proposed else s_start
            else:
                target_start = max(s_start, earliest)
            if target_start != s_start:
                proposed[str(succ.id)] = (
                    "task", succ, target_start,
                    target_start + (s_end - s_start),
                    f"depends on {edge['source_id']}")
                changed = True
    shifts = []
    for entity_id_key, (etype, entity, new_start, new_end, reason) \
            in proposed.items():
        old_start, old_end = _range_for(owner, etype, entity)
        shifts.append({
            "entity_type": etype, "id": entity_id_key,
            "title": registry.title_of(etype, entity),
            "old_start": old_start.isoformat(),
            "old_end": old_end.isoformat(),
            "new_start": new_start.isoformat(),
            "new_end": new_end.isoformat(),
            "jalali_new_start": jalali_dict(new_start),
            "jalali_new_end": jalali_dict(new_end),
            "delta_days": (new_start - old_start).days,
            "reason": reason})
    shifts.sort(key=lambda s: (s["reason"] != "dragged", s["new_start"]))
    applied = False
    if data.get("apply"):
        tz = scheduling_tz(owner)
        for shift in shifts:
            entity = proposed[shift["id"]][1]
            new_start = parse_date(shift["new_start"])
            new_end = parse_date(shift["new_end"])
            if shift["entity_type"] == "task":
                entity.start_date = datetime.combine(
                    new_start, time(9, 0), tzinfo=tz)
                entity.due_date = datetime.combine(
                    new_end, time(18, 0), tzinfo=tz)
                entity.save(update_fields=["start_date", "due_date",
                                           "updated_at"])
            elif shift["entity_type"] == "project":
                entity.start_date = datetime.combine(
                    new_start, time(9, 0), tzinfo=tz)
                entity.target_date = datetime.combine(
                    new_end, time(18, 0), tzinfo=tz)
                entity.save(update_fields=["start_date", "target_date",
                                           "updated_at"])
            elif shift["entity_type"] == "goal":
                entity.start_date, entity.target_date = new_start, new_end
                entity.save(update_fields=["start_date", "target_date",
                                           "updated_at"])
        applied = True
    return {"entity_type": entity_type, "id": str(obj.id),
            "delta_days": delta, "applied": applied, "shifts": shifts,
            "proposal": shifts, "affected_count": len(shifts)}


# --- goal tree / strategy map (20) + KR check-ins (42) ------------------------

def confidence_band(confidence):
    if confidence is None:
        return None
    value = float(confidence)
    return "on_track" if value >= 0.7 else (
        "at_risk" if value >= 0.4 else "off_track")


def kr_checkin_payload(row):
    return {"id": str(row.id), "key_result_id": str(row.key_result_id),
            "week_start": row.week_start.isoformat(),
            "jalali_week_start": jalali_dict(row.week_start),
            "confidence": float(row.confidence),
            "confidence_band": confidence_band(row.confidence),
            "current_value": str(row.current_value)
            if row.current_value is not None else None,
            "note": row.note, "created_at": _iso(row.created_at),
            "updated_at": _iso(row.updated_at)}


def upsert_kr_checkin(owner, kr, data):
    KeyResultCheckIn = _m("goals", "KeyResultCheckIn")
    week_start = week_start_saturday(
        parse_date(data.get("week_start") or data.get("date"),
                   default=timezone.localdate()))
    confidence = data.get("confidence")
    if confidence is None and data.get("confidence_band"):
        confidence = {"on_track": "0.85", "at_risk": "0.55",
                      "off_track": "0.2"}.get(data["confidence_band"])
    if confidence is None:
        raise ValidationError("confidence (0..1) is required")
    confidence = Decimal(str(confidence))
    if not Decimal("0") <= confidence <= Decimal("1"):
        raise ValidationError("confidence must be between 0 and 1")
    current = data.get("current_value")
    if current is None:
        current = phase2.kr_computed_current(owner, kr)
    row, _ = KeyResultCheckIn.objects.update_or_create(
        owner=owner, key_result=kr, week_start=week_start,
        defaults={"confidence": confidence,
                  "current_value": Decimal(str(current))
                  if current is not None else None,
                  "note": data.get("note") or "",
                  "is_deleted": False, "deleted_at": None})
    return row


def kr_confidence_series(owner, kr):
    KeyResultCheckIn = _m("goals", "KeyResultCheckIn")
    return [kr_checkin_payload(r) for r in KeyResultCheckIn.objects.filter(
        owner=owner, key_result=kr, is_deleted=False).order_by("week_start")]


def _goal_horizon(goal, depth):
    if goal.horizon:
        return goal.horizon
    if depth == 0:
        if goal.target_date and goal.start_date and \
                (goal.target_date - goal.start_date).days <= 100:
            return "quarter"
        if goal.target_date and \
                (goal.target_date - timezone.localdate()).days > 400:
            return "life"
        return "year" if goal.goal_type != "long_term" else "life"
    return {1: "year", 2: "quarter"}.get(depth, "quarter")


def goal_tree(owner):
    """life -> year -> Jalali quarter -> KR -> project/habit (20)."""
    Goal, Habit, Project = (_m("goals", "Goal"), _m("habits", "Habit"),
                            _m("projects", "Project"))
    goals = list(Goal.objects.filter(owner=owner, is_deleted=False))
    by_id = {str(g.id): g for g in goals}
    children = {}
    roots = []
    for goal in goals:
        parent = str(goal.parent_goal_id) if goal.parent_goal_id else None
        if parent and parent in by_id:
            children.setdefault(parent, []).append(goal)
        else:
            roots.append(goal)

    def node(goal, depth, seen):
        if str(goal.id) in seen:  # cycle guard
            return None
        seen = seen | {str(goal.id)}
        horizon = _goal_horizon(goal, depth)
        jy = goal.jalali_year
        jq = goal.jalali_quarter
        if goal.target_date:
            ty, tm, _ = to_jalali(goal.target_date)
            jy = jy or ty
            jq = jq or (tm - 1) // 3 + 1
        krs = []
        confidences = []
        for kr in goal.key_results.filter(is_deleted=False):
            series = kr_confidence_series(owner, kr)
            latest = series[-1]["confidence"] if series else None
            if latest is not None:
                confidences.append((latest, max(1, kr.weight or 1)))
            krs.append({
                **registry.ref_of("key_result", kr),
                "target_value": str(kr.target_value),
                "current_value": str(phase2.kr_computed_current(owner, kr)),
                "unit": kr.unit, "weight": kr.weight,
                "source_type": kr.source_type,
                "source_id": str(kr.source_id) if kr.source_id else None,
                "confidence": latest,
                "confidence_band": confidence_band(latest),
                "confidence_series": series,
                "projects": _kr_linked(owner, kr, "project"),
                "habits": _kr_linked(owner, kr, "habit"),
            })
        projects = []
        if goal.project_id:
            project = Project.objects.filter(
                owner=owner, id=goal.project_id, is_deleted=False).first()
            if project:
                projects.append(registry.ref_of("project", project))
        for link in Link.objects.filter(owner=owner, is_deleted=False).filter(
                Q(source_type="project", target_type="goal",
                  target_id=goal.id)
                | Q(source_type="goal", source_id=goal.id,
                    target_type="project")):
            pid = link.source_id if link.source_type == "project" \
                else link.target_id
            if all(p["id"] != str(pid) for p in projects):
                project = Project.objects.filter(
                    owner=owner, id=pid, is_deleted=False).first()
                if project:
                    projects.append(registry.ref_of("project", project))
        habits = [registry.ref_of("habit", h) for h in Habit.objects.filter(
            owner=owner, goal_id=goal.id, is_deleted=False)]
        progress = phase2.goal_progress(owner, goal)
        confidence = None
        if confidences:
            confidence = round(
                sum(c * w for c, w in confidences)
                / sum(w for _, w in confidences), 3)
        child_nodes = [n for n in (node(c, depth + 1, seen)
                                   for c in children.get(str(goal.id), []))
                       if n]
        return {
            **registry.ref_of("goal", goal),
            "horizon": horizon, "level": horizon, "depth": depth,
            "status": goal.status, "outcome": goal.outcome,
            "health": phase2.goal_health(owner, goal),
            "progress_percent": progress.get("progress_percent", 0),
            "start_date": _iso(goal.start_date),
            "target_date": _iso(goal.target_date),
            "jalali_target": jalali_dict(goal.target_date)
            if goal.target_date else None,
            "jalali_year": jy, "jalali_quarter": jq,
            "quarter_label": f"{jy} Q{jq}" if jy and jq else None,
            "area_id": str(goal.area_id) if goal.area_id else None,
            "project_id": str(goal.project_id) if goal.project_id else None,
            "confidence": confidence,
            "confidence_band": confidence_band(confidence),
            "key_results": krs, "projects": projects, "habits": habits,
            "children": child_nodes,
        }

    tree = [n for n in (node(g, 0, set()) for g in roots) if n]
    flat = []

    def flatten(nodes):
        for n in nodes:
            flat.append({k: v for k, v in n.items() if k != "children"})
            flatten(n["children"])
    flatten(tree)
    return {"tree": tree, "roots": tree, "goals": flat,
            "levels": ["life", "year", "quarter", "key_result",
                       "project", "habit"],
            "today": timezone.localdate().isoformat(),
            "jalali_today": jalali_dict(timezone.localdate())}


def _kr_linked(owner, kr, entity_type):
    """Projects/habits serving a KR via its auto-source or links."""
    out = []
    if kr.source_id and (
            (entity_type == "habit" and kr.source_type.startswith("habit"))
            or (entity_type == "project"
                and kr.source_type == "project_progress")):
        obj = registry.resolve(owner, entity_type, kr.source_id,
                               required=False)
        if obj:
            out.append(registry.ref_of(entity_type, obj))
    return out


# --- local graph depth 2 + global orphans graph (23) ---------------------------

_FK_EDGES = [
    # (entity_type, fk_attr, target_type, relation)
    ("task", "project_id", "project", "belongs_to"),
    ("task", "goal_id", "goal", "belongs_to"),
    ("task", "parent_task_id", "task", "belongs_to"),
    ("task", "milestone_id", "milestone", "belongs_to"),
    ("goal", "parent_goal_id", "goal", "belongs_to"),
    ("goal", "project_id", "project", "serves"),
    ("goal", "area_id", "area", "belongs_to"),
    ("habit", "goal_id", "goal", "serves"),
    ("habit", "area_id", "area", "belongs_to"),
    ("project", "area_id", "area", "belongs_to"),
    ("note", "project_id", "project", "belongs_to"),
    ("note", "area_id", "area", "belongs_to"),
    ("contact", "area_id", "area", "belongs_to"),
    ("budget", "goal_id", "goal", "funds"),
    ("budget", "project_id", "project", "funds"),
    ("budget", "area_id", "area", "belongs_to"),
    ("transaction", "project_id", "project", "funds"),
    ("transaction", "goal_id", "goal", "funds"),
    ("transaction", "contact_id", "contact", "involves"),
    ("key_result", "goal_id", "goal", "belongs_to"),
    ("envelope", "goal_id", "goal", "funds"),
    ("envelope", "key_result_id", "key_result", "funds"),
    ("envelope", "area_id", "area", "belongs_to"),
    ("event", "task_id", "task", "related"),
    ("event", "habit_id", "habit", "related"),
    ("task", "area_id", "area", "belongs_to"),
    ("event", "area_id", "area", "belongs_to"),
    ("account", "area_id", "area", "belongs_to"),
    ("transaction", "area_id", "area", "belongs_to"),
    ("finance_category", "area_id", "area", "belongs_to"),
]


def _neighbours(owner, entity_type, obj):
    """(type, obj, relation, direction) neighbours via Link + FKs."""
    out = []
    for link in Link.objects.filter(owner=owner, is_deleted=False).filter(
            Q(source_type=entity_type, source_id=obj.id)
            | Q(target_type=entity_type, target_id=obj.id)):
        if link.source_type == entity_type and link.source_id == obj.id:
            other = registry.resolve(owner, link.target_type,
                                     link.target_id, required=False)
            if other:
                out.append((link.target_type, other, link.relation_type,
                            "outgoing"))
        else:
            other = registry.resolve(owner, link.source_type,
                                     link.source_id, required=False)
            if other:
                out.append((link.source_type, other, link.relation_type,
                            "incoming"))
    for etype, attr, target_type, relation in _FK_EDGES:
        if etype == entity_type:
            target_id = getattr(obj, attr, None)
            if target_id:
                other = registry.resolve(owner, target_type, target_id,
                                         required=False)
                if other:
                    out.append((target_type, other, relation, "outgoing"))
        if target_type == entity_type:
            model = registry.model_for(etype)
            for other in model.objects.filter(
                    owner=owner, **{attr: obj.id})[:50]:
                if getattr(other, "is_deleted", False):
                    continue
                out.append((etype, other, relation, "incoming"))
    # Calendar event contacts M2M.
    if entity_type == "event":
        for contact in obj.contacts.filter(is_deleted=False):
            out.append(("contact", contact, "involves", "outgoing"))
    if entity_type == "contact":
        CalendarEvent = _m("planner", "CalendarEvent")
        for event in CalendarEvent.objects.filter(
                owner=owner, contacts=obj, is_deleted=False)[:50]:
            out.append(("event", event, "involves", "incoming"))
    return out


def local_graph(owner, entity_type, entity_id, depth=2):
    """Depth-limited local graph for detail pages (23)."""
    entity_type = registry.normalize_type(entity_type)
    root = registry.resolve(owner, entity_type, entity_id)
    depth = max(0, min(3, int(depth or 2)))
    nodes = {(entity_type, str(root.id)): {
        **registry.ref_of(entity_type, root), "depth": 0, "is_root": True}}
    edges, seen_edges = [], set()
    frontier = [(entity_type, root)]
    for level in range(1, depth + 1):
        next_frontier = []
        for etype, obj in frontier:
            for ntype, nobj, relation, direction in _neighbours(
                    owner, etype, obj):
                key = (ntype, str(nobj.id))
                if key not in nodes:
                    if len(nodes) >= 200:
                        continue
                    nodes[key] = {**registry.ref_of(ntype, nobj),
                                  "depth": level, "is_root": False}
                    next_frontier.append((ntype, nobj))
                if direction == "outgoing":
                    edge = (etype, str(obj.id), ntype, str(nobj.id),
                            relation)
                else:
                    edge = (ntype, str(nobj.id), etype, str(obj.id),
                            relation)
                if edge not in seen_edges:
                    seen_edges.add(edge)
                    edges.append({
                        "source_type": edge[0], "source_id": edge[1],
                        "target_type": edge[2], "target_id": edge[3],
                        "relation_type": edge[4],
                        "source": f"{edge[0]}:{edge[1]}",
                        "target": f"{edge[2]}:{edge[3]}"})
        frontier = next_frontier
    node_list = list(nodes.values())
    degree = {}
    for edge in edges:
        degree[edge["source_id"]] = degree.get(edge["source_id"], 0) + 1
        degree[edge["target_id"]] = degree.get(edge["target_id"], 0) + 1
    for node in node_list:
        node["degree"] = degree.get(node["id"], 0)
        node["key"] = f"{node['type']}:{node['id']}"
    return {"root": node_list[0], "nodes": node_list, "edges": edges,
            "depth": depth, "node_count": len(node_list),
            "edge_count": len(edges)}


def orphans_graph(owner, today=None):
    """Global graph restricted to orphan finding (23): orphan groups
    (phase 2) + degree-0 nodes across the main entity types."""
    report = phase2.orphans(owner, today)
    nodes, node_keys = [], set()
    for group, items in report["groups"].items():
        for item in items:
            key = (item["type"], item["id"])
            if key not in node_keys:
                node_keys.add(key)
                nodes.append({**item, "orphan_group": group,
                              "key": f"{item['type']}:{item['id']}"})
    # Degree-0: no Link and no FK edge in either direction.
    linked = set()
    for link in Link.objects.filter(owner=owner, is_deleted=False):
        linked.add((link.source_type, str(link.source_id)))
        linked.add((link.target_type, str(link.target_id)))
    degree_zero = []
    for entity_type in ("task", "project", "goal", "habit", "contact",
                        "note"):
        for obj in registry.owned_queryset(owner, entity_type)[:500]:
            if (entity_type, str(obj.id)) in linked:
                continue
            if _neighbours(owner, entity_type, obj):
                continue
            degree_zero.append({**registry.ref_of(entity_type, obj),
                                "key": f"{entity_type}:{obj.id}",
                                "degree": 0})
    edges = []
    for link in Link.objects.filter(owner=owner, is_deleted=False):
        if (link.source_type, str(link.source_id)) in node_keys and \
                (link.target_type, str(link.target_id)) in node_keys:
            edges.append({"source_type": link.source_type,
                          "source_id": str(link.source_id),
                          "target_type": link.target_type,
                          "target_id": str(link.target_id),
                          "relation_type": link.relation_type})
    return {**report, "nodes": nodes, "edges": edges,
            "degree_zero": degree_zero,
            "degree_zero_count": len(degree_zero),
            "graph": {"nodes": nodes, "edges": edges}}


# --- daily page (26) -----------------------------------------------------------

def daily_page(owner, day):
    """Auto-assembled Jalali daily page + stored free text (26)."""
    DailyPage = _m("core", "DailyPage")
    TimeBlock, Task, CalendarEvent = (
        _m("planner", "TimeBlock"), _m("planner", "Task"),
        _m("planner", "CalendarEvent"))
    Habit, HabitCompletionRecord = (
        _m("habits", "Habit"), _m("habits", "HabitCompletionRecord"))
    Transaction, Note, Interaction = (
        _m("finance", "Transaction"), _m("notes", "Note"),
        _m("people", "Interaction"))
    tz = scheduling_tz(owner)
    start, end = _day_bounds(owner, day)
    page = DailyPage.objects.filter(
        owner=owner, date=day, is_deleted=False).first()
    blocks = [block_payload(owner, b) for b in TimeBlock.objects.filter(
        owner=owner, is_deleted=False, is_cancelled=False,
        start__lt=end, end__gt=start).select_related("task")
        .order_by("start")]
    events = [{"id": str(e.id), "title": e.title,
               "start": _iso(e.start), "end": _iso(e.end),
               "contact_ids": [str(c) for c in
                               e.contacts.values_list("id", flat=True)]}
              for e in CalendarEvent.objects.filter(
                  owner=owner, is_deleted=False, start__lt=end,
                  end__gt=start).exclude(status="cancelled")
              .order_by("start")]
    records = {r.habit_id: r for r in HabitCompletionRecord.objects.filter(
        owner=owner, completion_date=day, is_deleted=False)}
    habits = []
    for habit in Habit.objects.filter(
            owner=owner, is_deleted=False, status="active"):
        record = records.get(habit.id)
        habits.append({
            "id": str(habit.id), "title": habit.title,
            "status": record.status if record else "pending",
            "is_freeze": bool(record and record.is_freeze),
            "is_rest": bool(record and record.is_rest),
            "routine_stack": habit.routine_stack, "cue": habit.cue,
            "goal_id": str(habit.goal_id) if habit.goal_id else None,
            "strength": phase2.habit_strength(owner, habit, day)})
    tasks_due = [phase2._task_ref(t) for t in Task.objects.filter(
        owner=owner, is_deleted=False, due_date__gte=start,
        due_date__lt=end)]
    tasks_done = [phase2._task_ref(t) for t in Task.objects.filter(
        owner=owner, is_deleted=False, status="done",
        completed_at__gte=start, completed_at__lt=end)]
    transactions = list(Transaction.objects.filter(
        owner=owner, is_deleted=False, date=day).order_by("-created_at"))
    expenses = [t for t in transactions if t.transaction_type == "expense"]
    income = [t for t in transactions if t.transaction_type == "income"]

    def tx_payload(t):
        return {"id": str(t.id), "description": t.description,
                "amount": _money(t.amount), "currency_code": t.currency_code,
                "transaction_type": t.transaction_type,
                "date": t.date.isoformat(),
                "project_id": str(t.project_id) if t.project_id else None,
                "goal_id": str(t.goal_id) if t.goal_id else None,
                "contact_id": str(t.contact_id) if t.contact_id else None}
    people = {}
    for interaction in Interaction.objects.filter(
            owner=owner, is_deleted=False, occurred_at__gte=start,
            occurred_at__lt=end).select_related("contact"):
        people[str(interaction.contact_id)] = {
            **registry.ref_of("contact", interaction.contact),
            "via": "interaction", "title": interaction.title}
    for event in events:
        for contact_id in event["contact_ids"]:
            if contact_id not in people:
                contact = registry.resolve(owner, "contact", contact_id,
                                           required=False)
                if contact:
                    people[contact_id] = {
                        **registry.ref_of("contact", contact),
                        "via": "calendar_event", "title": event["title"]}
    journal_notes = [{"id": str(n.id), "title": n.title,
                      "content": n.content}
                     for n in Note.objects.filter(
                         owner=owner, is_deleted=False,
                         template_type="daily",
                         created_at__gte=start, created_at__lt=end)]
    cap = day_capacity(owner, day)
    return {
        **day_dict(day), "is_today": day == timezone.localdate(),
        "free_text": page.free_text if page else "",
        "journal": page.free_text if page else "",
        "journal_note": journal_notes[0] if journal_notes else None,
        "journal_notes": journal_notes,
        "energy": page.energy if page else None,
        "highlights": page.highlights if page else [],
        "blocks": blocks, "events": events, "habits": habits,
        "tasks_due": tasks_due, "tasks_done": tasks_done,
        "expenses": [tx_payload(t) for t in expenses],
        "income": [tx_payload(t) for t in income],
        "people_touched": list(people.values()),
        "capacity": cap,
        "summary": {
            "blocks": len(blocks),
            "planned_minutes": cap["planned_minutes"],
            "capacity_minutes": cap["capacity_minutes"],
            "is_over": cap["is_over"],
            "habits_done": sum(1 for h in habits
                               if h["status"] == "completed"),
            "habits_total": len(habits),
            "tasks_done": len(tasks_done), "tasks_due": len(tasks_due),
            "spent_irr": _money(sum((t.amount for t in expenses
                                     if t.currency_code == "IRR"),
                                    Decimal("0"))),
            "income_irr": _money(sum((t.amount for t in income
                                      if t.currency_code == "IRR"),
                                     Decimal("0"))),
            "people_touched": len(people),
        },
        "timezone": str(tz),
    }


def update_daily_page(owner, day, data):
    DailyPage = _m("core", "DailyPage")
    page, _ = DailyPage.objects.get_or_create(owner=owner, date=day)
    changed = []
    if "free_text" in data or "journal" in data:
        page.free_text = data.get("free_text", data.get("journal")) or ""
        changed.append("free_text")
    if "energy" in data:
        energy = data["energy"]
        if energy is not None and not 1 <= int(energy) <= 5:
            raise ValidationError("energy must be 1..5")
        page.energy = energy
        changed.append("energy")
    if "highlights" in data:
        page.highlights = data["highlights"] or []
        changed.append("highlights")
    page.is_deleted = False
    page.deleted_at = None
    page.save(update_fields=changed + ["is_deleted", "deleted_at",
                                       "updated_at"])
    return daily_page(owner, day)


# --- area balance radar (27) ---------------------------------------------------

def area_balance(owner, jalali_year=None, jalali_month=None):
    """Activity per Area for a Jalali month, radar-normalized (27)."""
    Area = _m("core", "Area")
    Task, Habit, HabitCompletionRecord = (
        _m("planner", "Task"), _m("habits", "Habit"),
        _m("habits", "HabitCompletionRecord"))
    Transaction, Note, Goal, Project = (
        _m("finance", "Transaction"), _m("notes", "Note"),
        _m("goals", "Goal"), _m("projects", "Project"))
    today = timezone.localdate()
    ty, tm, _ = to_jalali(today)
    jy = int(jalali_year or ty)
    jm = int(jalali_month or tm)
    if not 1 <= jm <= 12:
        raise ValidationError("jalali_month must be 1..12")
    month_start = from_jalali(jy, jm, 1)
    month_end = month_start + timedelta(days=jalali_month_length(jy, jm) - 1)
    start_dt, _ = _day_bounds(owner, month_start)
    _, end_dt = _day_bounds(owner, month_end)

    def area_of_task(task):
        if task.project_id and task.project.area_id:
            return str(task.project.area_id)
        if task.goal_id and task.goal.area_id:
            return str(task.goal.area_id)
        return None

    stats = {}
    areas = list(Area.objects.filter(owner=owner, is_deleted=False,
                                     archived=False).order_by("sort_order"))
    for area in areas:
        stats[str(area.id)] = {
            "area_id": str(area.id), "name": area.name,
            "color": area.color, "icon": area.icon,
            "tasks_done": 0, "tasks_open": 0, "block_minutes": 0,
            "habit_completions": 0, "notes_created": 0,
            "spent_irr": Decimal("0"), "income_irr": Decimal("0"),
            "projects": Project.objects.filter(
                owner=owner, area_id=area.id, is_deleted=False).count(),
            "goals": Goal.objects.filter(
                owner=owner, area_id=area.id, is_deleted=False).count(),
            "habits": Habit.objects.filter(
                owner=owner, area_id=area.id, is_deleted=False,
                status="active").count(),
        }
    for task in Task.objects.filter(owner=owner, is_deleted=False) \
            .select_related("project", "goal"):
        area_id = area_of_task(task)
        if area_id not in stats:
            continue
        if task.status == "done" and task.completed_at and \
                start_dt <= task.completed_at < end_dt:
            stats[area_id]["tasks_done"] += 1
        elif task.status in OPEN_TASK:
            stats[area_id]["tasks_open"] += 1
    TimeBlock = _m("planner", "TimeBlock")
    for block in TimeBlock.objects.filter(
            owner=owner, is_deleted=False, is_cancelled=False,
            start__gte=start_dt, start__lt=end_dt) \
            .select_related("task__project", "task__goal"):
        if block.task_id:
            area_id = area_of_task(block.task)
            if area_id in stats:
                stats[area_id]["block_minutes"] += int(
                    (block.end - block.start).total_seconds() // 60)
    for record in HabitCompletionRecord.objects.filter(
            owner=owner, is_deleted=False, status="completed",
            completion_date__gte=month_start,
            completion_date__lte=month_end).select_related("habit"):
        area_id = str(record.habit.area_id) if record.habit.area_id else None
        if area_id in stats:
            stats[area_id]["habit_completions"] += 1
    for note in Note.objects.filter(
            owner=owner, is_deleted=False, created_at__gte=start_dt,
            created_at__lt=end_dt):
        area_id = str(note.area_id) if note.area_id else None
        if area_id in stats:
            stats[area_id]["notes_created"] += 1
    for tx in Transaction.objects.filter(
            owner=owner, is_deleted=False, date__gte=month_start,
            date__lte=month_end, currency_code="IRR") \
            .select_related("project", "goal"):
        area_id = None
        if tx.project_id and tx.project.area_id:
            area_id = str(tx.project.area_id)
        elif tx.goal_id and tx.goal.area_id:
            area_id = str(tx.goal.area_id)
        if area_id in stats:
            key = "spent_irr" if tx.transaction_type == "expense" \
                else "income_irr" if tx.transaction_type == "income" else None
            if key:
                stats[area_id][key] += tx.amount
    rows = []
    for row in stats.values():
        # Weighted activity: focus time dominates, then completions.
        row["activity_score"] = round(
            row["block_minutes"] / 60 + row["tasks_done"] * 2
            + row["habit_completions"] + row["notes_created"], 2)
        rows.append(row)
    max_score = max((r["activity_score"] for r in rows), default=0)
    for row in rows:
        row["value"] = round(100 * row["activity_score"] / max_score, 1) \
            if max_score else 0
        row["radar_value"] = row["value"]
        row["neglected"] = row["value"] < 25
        row["spent_irr"] = _money(row["spent_irr"])
        row["income_irr"] = _money(row["income_irr"])
    rows.sort(key=lambda r: -r["activity_score"])
    return {"jalali_year": jy, "jalali_month": jm,
            "month_name": jalali_dict(month_start)["month_name"],
            "start_date": month_start.isoformat(),
            "end_date": month_end.isoformat(),
            "jalali_start": jalali_dict(month_start),
            "jalali_end": jalali_dict(month_end),
            "areas": rows, "radar": rows, "axes": rows,
            "neglected": [r for r in rows if r["neglected"]]}


# --- weekly cycle rollover (29) ------------------------------------------------

def _rolled_label(task):
    return f"×{task.rollover_count}" if task.rollover_count else ""


def weekly_cycle(owner, anchor=None, *, rollover=False):
    """Jalali weekly cycle: unfinished planned work rolls into the
    new week with a rolled ×N badge; idempotent per week (29)."""
    Task = _m("planner", "Task")
    anchor = anchor or timezone.localdate()
    week_start = week_start_saturday(anchor)
    prev_start = week_start - timedelta(days=7)
    start_dt, _ = _day_bounds(owner, week_start)
    prev_dt, _ = _day_bounds(owner, prev_start)
    candidates = []
    for task in Task.objects.filter(
            owner=owner, is_deleted=False, status__in=OPEN_TASK):
        planned_last_week = task.horizon in ("today", "evening") and (
            (task.start_date and task.start_date < start_dt)
            or (task.due_date and task.due_date < start_dt)
            or task.last_rollover_date is None)
        due_last_week = task.due_date and prev_dt <= task.due_date < start_dt
        if planned_last_week or due_last_week:
            candidates.append(task)
    rolled = []
    for task in candidates:
        already = task.last_rollover_date and \
            task.last_rollover_date >= week_start
        if rollover and not already:
            task.rollover_count = (task.rollover_count or 0) + 1
            task.last_rollover_date = week_start
            task.horizon = "today"
            if task.start_date and task.start_date < start_dt:
                tz = scheduling_tz(owner)
                task.start_date = datetime.combine(
                    week_start, time(9, 0), tzinfo=tz)
            task.save(update_fields=["rollover_count", "last_rollover_date",
                                     "horizon", "start_date", "updated_at"])
        rolled.append({**phase2._task_ref(task),
                       "rollover_count": task.rollover_count,
                       "rolled_label": _rolled_label(task),
                       "rolled_x": task.rollover_count,
                       "already_rolled_this_week": bool(already)})
    done_last_week = Task.objects.filter(
        owner=owner, is_deleted=False, status="done",
        completed_at__gte=prev_dt, completed_at__lt=start_dt).count()
    return {"week_start": week_start.isoformat(),
            "week_end": (week_start + timedelta(days=6)).isoformat(),
            "jalali_week_start": jalali_dict(week_start),
            "jalali_week_end": jalali_dict(week_start + timedelta(days=6)),
            "previous_week_start": prev_start.isoformat(),
            "rollover_applied": rollover,
            "rolled": rolled, "rolled_count": len(rolled),
            "done_previous_week": done_last_week,
            "workload": workload(owner, anchor)}


# --- morning / evening rituals (30) --------------------------------------------

def morning_plan(owner, data):
    """Plan the day: select tasks, estimate, block, capacity-check.

    ``{date, task_ids, estimates:{task_id:minutes},
    blocks:[{task_id,title,start,end,kind}], apply=true,
    strict=false}``. Overcommit is reported, not hidden; with
    ``strict`` it rejects before writing blocks.
    """
    Task, DayPlan = _m("planner", "Task"), _m("planner", "DayPlan")
    day = parse_date(data.get("date"), default=timezone.localdate())
    task_ids = data.get("task_ids") or data.get("selected_task_ids") or []
    estimates = data.get("estimates") or {}
    tasks = []
    for task_id in task_ids:
        task = Task.objects.filter(
            owner=owner, id=task_id, is_deleted=False).first()
        if task is None:
            raise NotFoundError(f"task {task_id} not found")
        tasks.append(task)
    apply = data.get("apply", True)
    selected_minutes = 0
    for task in tasks:
        minutes = estimates.get(str(task.id)) or estimates.get(task.id)
        if minutes is None and task.estimated_duration:
            minutes = int(task.estimated_duration.total_seconds() // 60)
        minutes = int(minutes or 60)
        selected_minutes += minutes
        if apply:
            task.estimated_duration = timedelta(minutes=minutes)
            if task.horizon in ("inbox", "anytime", "upcoming", "someday"):
                task.horizon = "today"
            if task.status == "inbox":
                task.status = "todo"
            task.save(update_fields=["estimated_duration", "horizon",
                                     "status", "updated_at"])
    cap_before = day_capacity(owner, day)
    proposed_blocks = data.get("blocks") or []
    block_minutes = 0
    tz = scheduling_tz(owner)
    for spec in proposed_blocks:
        start = parse_datetime(spec.get("start"), tz)
        end = parse_datetime(spec.get("end"), tz)
        if start and end:
            block_minutes += int((end - start).total_seconds() // 60)
    planned_total = cap_before["planned_minutes"] + (
        block_minutes if apply else block_minutes)
    capacity_check = {
        **cap_before,
        "selected_minutes": selected_minutes,
        "selected_hours": round(selected_minutes / 60, 2),
        "proposed_block_minutes": block_minutes,
        "planned_after_minutes": planned_total,
        "fits_capacity": selected_minutes <= cap_before["capacity_minutes"]
        and planned_total <= cap_before["capacity_minutes"],
        "overcommitted": selected_minutes > cap_before["capacity_minutes"]
        or planned_total > cap_before["capacity_minutes"],
        "excess_minutes": max(
            0, selected_minutes - cap_before["capacity_minutes"],
            planned_total - cap_before["capacity_minutes"]),
    }
    if data.get("strict") and capacity_check["overcommitted"]:
        from shared.domain.exceptions import ConflictError
        raise ConflictError(
            "Morning plan exceeds daily capacity",
            capacity=capacity_check)
    created_blocks = []
    if apply:
        for spec in proposed_blocks:
            created_blocks.append(create_block(
                owner, {**spec, "force": spec.get(
                    "force", data.get("force", True))}))
    plan = None
    if apply:
        plan, _ = DayPlan.objects.update_or_create(
            owner=owner, date=day, kind="morning",
            defaults={"payload": {
                "task_ids": [str(t.id) for t in tasks],
                "estimates": {str(k): v for k, v in estimates.items()},
                "note": data.get("note") or ""},
                "capacity": capacity_check,
                "completed_at": timezone.now(),
                "is_deleted": False, "deleted_at": None})
    cap_after = day_capacity(owner, day)
    return {"date": day.isoformat(), "jalali": jalali_dict(day),
            "kind": "morning", "applied": bool(apply),
            "selected_tasks": [phase2._task_ref(t) for t in tasks],
            "blocks": created_blocks,
            "capacity_check": capacity_check, "capacity": cap_after,
            "overcommitted": capacity_check["overcommitted"],
            "overcommit": overcommit_dialog(owner, [day]),
            "plan_id": str(plan.id) if plan else None}


def evening_shutdown(owner, data):
    """Shutdown review: mark done, roll the rest, summarize (30)."""
    Task, DayPlan = _m("planner", "Task"), _m("planner", "DayPlan")
    day = parse_date(data.get("date"), default=timezone.localdate())
    completed, rolled = [], []
    for task_id in data.get("completed_task_ids") or []:
        task = Task.objects.filter(
            owner=owner, id=task_id, is_deleted=False).first()
        if task is None:
            raise NotFoundError(f"task {task_id} not found")
        if task.status != "done":
            task.status = "done"
            task.completed_at = timezone.now()
            task.horizon = "logbook"
            task.save(update_fields=["status", "completed_at", "horizon",
                                     "updated_at"])
        completed.append(phase2._task_ref(task))
    tomorrow = day + timedelta(days=1)
    for task_id in data.get("rollover_task_ids") or []:
        task = Task.objects.filter(
            owner=owner, id=task_id, is_deleted=False).first()
        if task is None:
            raise NotFoundError(f"task {task_id} not found")
        if task.last_rollover_date != tomorrow:
            task.rollover_count = (task.rollover_count or 0) + 1
            task.last_rollover_date = tomorrow
        task.horizon = "today"
        tz = scheduling_tz(owner)
        task.start_date = datetime.combine(tomorrow, time(9, 0), tzinfo=tz)
        task.save(update_fields=["rollover_count", "last_rollover_date",
                                 "horizon", "start_date", "updated_at"])
        rolled.append({**phase2._task_ref(task),
                       "rollover_count": task.rollover_count,
                       "rolled_label": _rolled_label(task)})
    page = daily_page(owner, day)
    if data.get("note") or data.get("free_text"):
        update_daily_page(owner, day, {
            "free_text": data.get("free_text") or data.get("note"),
            **({"energy": data["energy"]} if "energy" in data else {})})
        page = daily_page(owner, day)
    review = {
        "tasks_done": page["summary"]["tasks_done"],
        "tasks_due": page["summary"]["tasks_due"],
        "planned_minutes": page["summary"]["planned_minutes"],
        "capacity_minutes": page["summary"]["capacity_minutes"],
        "habits_done": page["summary"]["habits_done"],
        "habits_total": page["summary"]["habits_total"],
        "spent_irr": page["summary"]["spent_irr"],
        "people_touched": page["summary"]["people_touched"],
        "energy": data.get("energy", page["energy"]),
    }
    plan, _ = DayPlan.objects.update_or_create(
        owner=owner, date=day, kind="evening",
        defaults={"payload": {"completed_task_ids":
                              [t["id"] for t in completed],
                              "rollover_task_ids": [t["id"] for t in rolled],
                              "note": data.get("note") or "",
                              "review": review},
                  "capacity": page["capacity"],
                  "completed_at": timezone.now(),
                  "is_deleted": False, "deleted_at": None})
    return {"date": day.isoformat(), "jalali": jalali_dict(day),
            "kind": "evening", "review": review,
            "completed_tasks": completed, "rolled_tasks": rolled,
            "tomorrow": {"date": tomorrow.isoformat(),
                         "jalali": jalali_dict(tomorrow),
                         "capacity": day_capacity(owner, tomorrow)},
            "daily_page": page, "plan_id": str(plan.id)}


def ritual_status(owner, day):
    DayPlan = _m("planner", "DayPlan")
    plans = {p.kind: p for p in DayPlan.objects.filter(
        owner=owner, date=day, is_deleted=False)}
    return {"date": day.isoformat(), "jalali": jalali_dict(day),
            "morning": _plan_payload(plans.get("morning")),
            "evening": _plan_payload(plans.get("evening")),
            "capacity": day_capacity(owner, day)}


def _plan_payload(plan):
    if plan is None:
        return None
    return {"id": str(plan.id), "kind": plan.kind,
            "date": plan.date.isoformat(), "payload": plan.payload,
            "capacity": plan.capacity,
            "completed_at": _iso(plan.completed_at)}


# --- auto-scheduling + deadline risk (31) --------------------------------------

def _remaining_estimate_minutes(owner, task):
    if not task.estimated_duration:
        return 60
    estimate = int(task.estimated_duration.total_seconds() // 60)
    TimeBlock = _m("planner", "TimeBlock")
    done_minutes = 0
    for block in TimeBlock.objects.filter(
            owner=owner, task_id=task.id, is_deleted=False,
            is_completed=True):
        done_minutes += int((block.end - block.start).total_seconds() // 60)
    if task.actual_duration:
        done_minutes = max(done_minutes, int(
            task.actual_duration.total_seconds() // 60))
    return max(0, estimate - done_minutes)


def free_capacity_between(owner, start_day, end_day):
    """Sum of daily free capacity (cap- and window-bound)."""
    total, days = 0, []
    day = start_day
    while day <= end_day and len(days) < 366:
        cap = day_capacity(owner, day)
        total += cap["free_capacity_minutes"]
        days.append(cap)
        day += timedelta(days=1)
    return total, days


def deadline_risks(owner, today=None):
    """Deadline-at-risk: remaining estimate > free capacity (31)."""
    Task, Goal, Project = (_m("planner", "Task"), _m("goals", "Goal"),
                           _m("projects", "Project"))
    today = today or timezone.localdate()
    risks = []

    def assess(entity_type, obj, title, deadline, remaining):
        if deadline is None or remaining <= 0:
            return
        free, _ = free_capacity_between(owner, today, deadline) \
            if deadline >= today else (0, [])
        at_risk = remaining > free
        risks.append({
            "entity_type": entity_type, "type": entity_type,
            "id": str(obj.id), "title": title,
            "deadline": deadline.isoformat(),
            "jalali_deadline": jalali_dict(deadline),
            "days_left": (deadline - today).days,
            "remaining_estimate_minutes": remaining,
            "remaining_estimate_hours": round(remaining / 60, 2),
            "free_capacity_minutes": free,
            "free_capacity_hours": round(free / 60, 2),
            "deficit_minutes": max(0, remaining - free),
            "deadline_at_risk": at_risk, "at_risk": at_risk,
            "status": "red" if at_risk else "green"})

    for task in Task.objects.filter(
            owner=owner, is_deleted=False, status__in=OPEN_TASK,
            due_date__isnull=False):
        assess("task", task, task.title, task.due_date.date(),
               _remaining_estimate_minutes(owner, task))
    for goal in Goal.objects.filter(
            owner=owner, is_deleted=False, target_date__isnull=False) \
            .exclude(status__in=("completed", "cancelled")):
        task_ids = set(Task.objects.filter(
            owner=owner, goal_id=goal.id, is_deleted=False,
            status__in=OPEN_TASK).values_list("id", flat=True))
        task_ids |= set(Link.objects.filter(
            owner=owner, is_deleted=False, source_type="task",
            target_type="goal", target_id=goal.id)
            .values_list("source_id", flat=True))
        remaining = sum(_remaining_estimate_minutes(owner, t)
                        for t in Task.objects.filter(
                            owner=owner, id__in=task_ids,
                            status__in=OPEN_TASK, is_deleted=False))
        assess("goal", goal, goal.title, goal.target_date, remaining)
    for project in Project.objects.filter(
            owner=owner, is_deleted=False, target_date__isnull=False) \
            .exclude(status__in=("completed", "cancelled")):
        remaining = sum(_remaining_estimate_minutes(owner, t)
                        for t in Task.objects.filter(
                            owner=owner, project_id=project.id,
                            status__in=OPEN_TASK, is_deleted=False))
        assess("project", project, project.name,
               project.target_date.date(), remaining)
    risks.sort(key=lambda r: (not r["at_risk"], r["deadline"]))
    return {"date": today.isoformat(), "jalali": jalali_dict(today),
            "risks": risks,
            "at_risk": [r for r in risks if r["at_risk"]],
            "at_risk_count": sum(1 for r in risks if r["at_risk"])}


def auto_schedule(owner, data):
    """Deterministic auto-scheduling proposal in allowed windows.

    Greedy earliest-fit; order = due date, priority, created, id.
    Respects work/awake windows, existing blocks/events, daily
    capacity, and task deadlines. Proposal only unless apply=true.
    """
    Task = _m("planner", "Task")
    today = parse_date(data.get("from_date") or data.get("date"),
                       default=timezone.localdate())
    horizon_days = int(data.get("horizon_days") or 14)
    to_day = parse_date(data.get("to_date"),
                        default=today + timedelta(days=horizon_days - 1))
    window_kind = data.get("window") or "personal"
    if window_kind not in ("personal", "work", "awake"):
        raise ValidationError(f"Unknown window: {window_kind}")
    task_windows = data.get("task_windows") or {}
    allow_split = bool(data.get("allow_split"))
    ignore_capacity = bool(data.get("ignore_capacity"))
    task_ids = data.get("task_ids")
    if task_ids:
        tasks = []
        for task_id in task_ids:
            task = Task.objects.filter(
                owner=owner, id=task_id, is_deleted=False).first()
            if task is None:
                raise NotFoundError(f"task {task_id} not found")
            tasks.append(task)
    else:
        tasks = [t for t in Task.objects.filter(
            owner=owner, is_deleted=False, status__in=OPEN_TASK)
            .exclude(horizon__in=("someday", "logbook"))
            if not phase2.blocked_by(owner, t)]
    tasks.sort(key=lambda t: (
        t.due_date or datetime.max.replace(
                tzinfo=dt_timezone.utc),
        PRIORITY_WEIGHT.get(t.priority, 2), t.created_at, str(t.id)))
    tz = scheduling_tz(owner)
    now = timezone.now().astimezone(tz)
    proposed_busy = []
    planned_by_day = {}
    proposals, unscheduled = [], []
    for task in tasks:
        remaining = _remaining_estimate_minutes(owner, task)
        if remaining <= 0:
            continue
        kind = task_windows.get(str(task.id)) or window_kind
        deadline = task.due_date
        placed = []
        day = today
        while remaining > 0 and day <= to_day:
            if deadline and day > deadline.astimezone(tz).date():
                break
            capacity_left = capacity_for_date(owner, day) - (
                planned_by_day.get(day)
                if day in planned_by_day else planned_minutes(owner, day))
            if day not in planned_by_day:
                planned_by_day[day] = planned_minutes(owner, day)
                capacity_left = capacity_for_date(owner, day) \
                    - planned_by_day[day]
            if not ignore_capacity and capacity_left <= 0:
                day += timedelta(days=1)
                continue
            intervals = windows_for_date(owner, day, kind)
            busy = busy_intervals(
                owner, intervals[0][0] if intervals else
                _day_bounds(owner, day)[0],
                intervals[-1][1] if intervals else
                _day_bounds(owner, day)[1]) + proposed_busy
            free = _subtract(intervals, busy)
            for start, end in free:
                if remaining <= 0:
                    break
                slot_start = max(start, now) if day == today else start
                if deadline:
                    end = min(end, deadline)
                available = int((end - slot_start).total_seconds() // 60)
                if available <= 0:
                    continue
                chunk = min(remaining, available)
                if not ignore_capacity:
                    chunk = min(chunk, capacity_left)
                if chunk < remaining and not allow_split:
                    continue
                if chunk < 15 and chunk < remaining:
                    continue
                slot_end = slot_start + timedelta(minutes=chunk)
                placed.append((slot_start, slot_end, chunk, day))
                proposed_busy.append((slot_start, slot_end))
                planned_by_day[day] += chunk
                capacity_left -= chunk
                remaining -= chunk
                if not allow_split:
                    break
            day += timedelta(days=1)
        if remaining > 0:
            # Roll back partial placement for unsplittable tasks.
            if placed and not allow_split:
                for slot_start, slot_end, chunk, pday in placed:
                    proposed_busy.remove((slot_start, slot_end))
                    planned_by_day[pday] -= chunk
                placed = []
            unscheduled.append({
                "task_id": str(task.id), "title": task.title,
                "remaining_minutes": remaining,
                "due_date": _iso(task.due_date),
                "reason": "no allowed window with free capacity "
                          "before the deadline/horizon"})
        for slot_start, slot_end, chunk, pday in placed:
            proposals.append({
                "task_id": str(task.id), "title": task.title,
                "start": slot_start.isoformat(),
                "end": slot_end.isoformat(), "date": pday.isoformat(),
                "jalali": jalali_dict(pday), "minutes": chunk,
                "window": kind})
    created = []
    if data.get("apply"):
        for proposal in proposals:
            created.append(create_block(owner, {
                "task_id": proposal["task_id"],
                "start": proposal["start"], "end": proposal["end"],
                "kind": "work" if proposal["window"] == "work" else "task",
                "force": True}))
    days = [today + timedelta(days=i)
            for i in range((to_day - today).days + 1)]
    risks = deadline_risks(owner, today)
    return {"from_date": today.isoformat(), "to_date": to_day.isoformat(),
            "jalali_from": jalali_dict(today),
            "jalali_to": jalali_dict(to_day),
            "window": window_kind, "applied": bool(data.get("apply")),
            "proposals": proposals, "blocks": created or proposals,
            "unscheduled": unscheduled,
            "overcommit": overcommit_dialog(owner, days),
            "overcommitted_days": [d["date"] for d in
                                   overcommit_dialog(owner, days)],
            "deadline_risks": risks["at_risk"],
            "capacity": [day_capacity(owner, d) for d in days],
            "settings": {**phase2.settings_dict(owner),
                         **capacity_settings(owner)}}


# --- recurring tasks + occurrence status (34) ----------------------------------

def recurring_occurrence_dates(template, from_day, to_day):
    """Occurrence dates of a RecurringTask inside [from, to]."""
    dates = []
    start = max(template.start_date, from_day)
    end = min(template.end_date or to_day, to_day)
    if end < start:
        return dates
    interval = max(1, template.interval or 1)
    if template.frequency == "daily":
        day = template.start_date
        while day <= end:
            if day >= start:
                dates.append(day)
            day += timedelta(days=interval)
    elif template.frequency == "weekly":
        weekdays = template.weekdays or [template.start_date.weekday()]
        week_anchor = week_start_saturday(template.start_date)
        week = week_anchor
        while week <= end:
            weeks_since = (week - week_anchor).days // 7
            if weeks_since % interval == 0:
                for offset in range(7):
                    day = week + timedelta(days=offset)
                    if day.weekday() in weekdays and \
                            template.start_date <= day and start <= day <= end:
                        dates.append(day)
            week += timedelta(days=7)
    elif template.frequency == "monthly":
        year, month = template.start_date.year, template.start_date.month
        while date(year, month, 1) <= end:
            months_since = (year - template.start_date.year) * 12 \
                + month - template.start_date.month
            if months_since % interval == 0:
                month_day = template.month_day or template.start_date.day
                # Clamp to month length (31 -> Feb 28).
                next_month = date(year + (month == 12), month % 12 + 1, 1)
                last_day = (next_month - timedelta(days=1)).day
                day = date(year, month, min(month_day, last_day))
                if template.start_date <= day and start <= day <= end:
                    dates.append(day)
            month += 1
            if month > 12:
                month, year = 1, year + 1
    elif template.frequency == "yearly":
        year = template.start_date.year
        while year <= end.year:
            if (year - template.start_date.year) % interval == 0:
                try:
                    day = date(year, template.start_date.month,
                               template.start_date.day)
                except ValueError:  # Feb 29 -> Feb 28
                    day = date(year, template.start_date.month, 28)
                if start <= day <= end:
                    dates.append(day)
            year += 1
    return sorted(set(dates))


def recurring_task_payload(owner, template):
    today = timezone.localdate()
    upcoming = recurring_occurrence_dates(
        template, today, today + timedelta(days=90))
    return {"id": str(template.id), "title": template.title,
            "description": template.description,
            "frequency": template.frequency, "interval": template.interval,
            "weekdays": template.weekdays, "month_day": template.month_day,
            "start_date": template.start_date.isoformat(),
            "jalali_start": jalali_dict(template.start_date),
            "end_date": _iso(template.end_date),
            "time_of_day": template.time_of_day.strftime("%H:%M")
            if template.time_of_day else None,
            "duration_minutes": template.duration_minutes,
            "priority": template.priority,
            "project_id": str(template.project_id)
            if template.project_id else None,
            "goal_id": str(template.goal_id) if template.goal_id else None,
            "is_active": template.is_active,
            "last_generated_date": _iso(template.last_generated_date),
            "next_occurrence": upcoming[0].isoformat() if upcoming else None,
            "jalali_next_occurrence": jalali_dict(upcoming[0])
            if upcoming else None,
            "created_at": _iso(template.created_at),
            "updated_at": _iso(template.updated_at)}


def generate_recurring_tasks(owner, from_day=None, to_day=None,
                             template=None):
    """Materialize occurrences as tasks; idempotent per date (34)."""
    RecurringTask, OccurrenceStatus, Task = (
        _m("planner", "RecurringTask"), _m("planner", "OccurrenceStatus"),
        _m("planner", "Task"))
    today = timezone.localdate()
    from_day = from_day or today
    to_day = to_day or (today + timedelta(days=30))
    templates = [template] if template else list(RecurringTask.objects.filter(
        owner=owner, is_deleted=False, is_active=True))
    tz = scheduling_tz(owner)
    created, occurrences = [], []
    for tpl in templates:
        for day in recurring_occurrence_dates(tpl, from_day, to_day):
            status_row, was_created = OccurrenceStatus.objects.get_or_create(
                owner=owner, source_type="recurring_task",
                source_id=tpl.id, occurrence_date=day,
                defaults={"status": "pending"})
            if status_row.task_id is None and \
                    status_row.status not in ("skipped", "cancelled"):
                start = datetime.combine(
                    day, tpl.time_of_day or time(9, 0), tzinfo=tz)
                task = Task.objects.create(
                    owner=owner, title=tpl.title,
                    description=tpl.description, status="todo",
                    horizon="today" if day == today else "upcoming",
                    priority=tpl.priority, start_date=start,
                    due_date=start + timedelta(
                        minutes=tpl.duration_minutes),
                    estimated_duration=timedelta(
                        minutes=tpl.duration_minutes),
                    project_id=tpl.project_id, goal_id=tpl.goal_id)
                status_row.task = task
                status_row.save(update_fields=["task", "updated_at"])
                created.append(task)
            occurrences.append(occurrence_payload(owner, status_row, tpl))
        tpl.last_generated_date = to_day
        tpl.save(update_fields=["last_generated_date", "updated_at"])
    return {"from_date": from_day.isoformat(), "to_date": to_day.isoformat(),
            "generated": len(created),
            "tasks": [phase2._task_ref(t) for t in created],
            "occurrences": occurrences}


def occurrence_payload(owner, row, template=None):
    return {"id": str(row.id), "source_type": row.source_type,
            "source_id": str(row.source_id),
            "title": template.title if template else None,
            "occurrence_date": row.occurrence_date.isoformat(),
            "date": row.occurrence_date.isoformat(),
            "jalali": jalali_dict(row.occurrence_date),
            "status": row.status,
            "task_id": str(row.task_id) if row.task_id else None,
            "notes": row.notes}


def set_occurrence_status(owner, data):
    """Set one occurrence's status (recurring task or calendar
    event); done/skipped also updates the materialized task (34)."""
    OccurrenceStatus = _m("planner", "OccurrenceStatus")
    source_type = data.get("source_type") or "recurring_task"
    if source_type not in ("recurring_task", "calendar_event"):
        raise ValidationError(f"Unknown source_type: {source_type}")
    source_id = data.get("source_id") or data.get("id")
    if not source_id:
        raise ValidationError("source_id is required")
    # Validate the source exists and is owned.
    model = _m("planner", "RecurringTask" if source_type == "recurring_task"
               else "CalendarEvent")
    source = model.objects.filter(
        owner=owner, id=source_id, is_deleted=False).first()
    if source is None:
        raise NotFoundError(f"{source_type} not found")
    day = parse_date(data.get("occurrence_date") or data.get("date"))
    if day is None:
        raise ValidationError("occurrence_date is required")
    status_value = data.get("status") or "done"
    if status_value not in ("pending", "done", "skipped", "cancelled"):
        raise ValidationError(f"Unknown occurrence status: {status_value}")
    row, _ = OccurrenceStatus.objects.update_or_create(
        owner=owner, source_type=source_type, source_id=source.id,
        occurrence_date=day,
        defaults={"status": status_value, "notes": data.get("notes") or "",
                  "is_deleted": False, "deleted_at": None})
    if row.task_id:
        task = row.task
        if status_value == "done" and task.status != "done":
            task.status = "done"
            task.completed_at = timezone.now()
            task.horizon = "logbook"
            task.save(update_fields=["status", "completed_at", "horizon",
                                     "updated_at"])
        elif status_value in ("skipped", "cancelled") and \
                task.status not in ("done", "cancelled"):
            task.status = "cancelled"
            task.cancelled_at = timezone.now()
            task.save(update_fields=["status", "cancelled_at", "updated_at"])
    template = source if source_type == "recurring_task" else None
    payload = occurrence_payload(owner, row, template)
    payload["title"] = getattr(source, "title", None)
    return payload


def calendar_occurrences(owner, event, from_day, to_day):
    """Expand a (possibly recurring) calendar event with per-
    occurrence status (34)."""
    OccurrenceStatus = _m("planner", "OccurrenceStatus")
    tz = scheduling_tz(owner)
    duration = event.end - event.start
    starts = []
    if event.recurrence_rule:
        try:
            from dateutil.rrule import rrulestr
            rule = rrulestr(event.recurrence_rule, dtstart=event.start)
            range_start = datetime.combine(from_day, time.min, tzinfo=tz)
            range_end = datetime.combine(
                to_day + timedelta(days=1), time.min, tzinfo=tz)
            starts = list(rule.between(range_start, range_end, inc=True))[:366]
        except Exception:
            starts = []
    if not starts and from_day <= event.start.date() <= to_day:
        starts = [event.start]
    exceptions = set()
    for raw in event.recurrence_exceptions or []:
        parsed = parse_datetime(raw, tz)
        if parsed:
            exceptions.add(parsed.date())
    statuses = {r.occurrence_date: r for r in OccurrenceStatus.objects.filter(
        owner=owner, source_type="calendar_event", source_id=event.id,
        is_deleted=False)}
    out = []
    for start in starts:
        day = start.astimezone(tz).date()
        if day in exceptions:
            continue
        row = statuses.get(day)
        out.append({
            "source_type": "calendar_event", "source_id": str(event.id),
            "title": event.title, "occurrence_date": day.isoformat(),
            "date": day.isoformat(), "jalali": jalali_dict(day),
            "start": _iso(start), "end": _iso(start + duration),
            "status": row.status if row else "pending",
            "occurrence_id": str(row.id) if row else None})
    return {"event_id": str(event.id), "title": event.title,
            "recurrence_rule": event.recurrence_rule,
            "from_date": from_day.isoformat(), "to_date": to_day.isoformat(),
            "occurrences": out, "count": len(out)}


# --- project health (37), standing KPI (41) ------------------------------------

def project_health_payload(row):
    return {"id": str(row.id), "project_id": str(row.project_id),
            "week_start": row.week_start.isoformat(),
            "jalali_week_start": jalali_dict(row.week_start),
            "health": row.health, "score": row.score, "note": row.note,
            "created_at": _iso(row.created_at),
            "updated_at": _iso(row.updated_at)}


def upsert_project_health(owner, project, data):
    ProjectHealthCheckIn = _m("projects", "ProjectHealthCheckIn")
    week_start = week_start_saturday(parse_date(
        data.get("week_start") or data.get("date"),
        default=timezone.localdate()))
    health = data.get("health") or "on_track"
    if health not in ("on_track", "at_risk", "off_track"):
        raise ValidationError(f"Unknown health: {health}")
    score = data.get("score")
    if score is None:
        score = {"on_track": 5, "at_risk": 3, "off_track": 1}[health]
    score = int(score)
    if not 1 <= score <= 5:
        raise ValidationError("score must be 1..5")
    row, _ = ProjectHealthCheckIn.objects.update_or_create(
        owner=owner, project=project, week_start=week_start,
        defaults={"health": health, "score": score,
                  "note": data.get("note") or "",
                  "is_deleted": False, "deleted_at": None})
    return row


def project_health_series(owner, project):
    ProjectHealthCheckIn = _m("projects", "ProjectHealthCheckIn")
    rows = [project_health_payload(r) for r in
            ProjectHealthCheckIn.objects.filter(
                owner=owner, project=project, is_deleted=False)
            .order_by("week_start")]
    return {"project_id": str(project.id), "title": project.name,
            "check_ins": rows, "series": rows,
            "sparkline": [r["score"] for r in rows],
            "latest": rows[-1] if rows else None,
            "current_health": rows[-1]["health"] if rows else None}


def kpi_current_value(owner, kpi):
    """Computed value for auto-source KPIs; latest reading if manual."""
    if kpi.source_type and kpi.source_type != "manual":
        # Reuse the KR auto-source machinery with a shim object.
        class _Shim:
            pass
        shim = _Shim()
        shim.source_type = kpi.source_type
        shim.source_id = kpi.source_id
        shim.current_value = Decimal("0")
        shim.target_value = kpi.target_value or Decimal("100")
        shim.goal_id = None
        try:
            return phase2.kr_computed_current(owner, shim)
        except Exception:
            return None
    reading = kpi.readings.filter(is_deleted=False).order_by("-date").first()
    return reading.value if reading else None


def kpi_payload(owner, kpi, *, with_series=True):
    current = kpi_current_value(owner, kpi)
    target = kpi.target_value
    percent = None
    if current is not None and target:
        percent = round(float(current) / float(target) * 100, 1)
    on_target = None
    if current is not None and target is not None:
        on_target = current >= target if kpi.direction == "higher_better" \
            else current <= target
    payload = {"id": str(kpi.id), "name": kpi.name, "unit": kpi.unit,
               "area_id": str(kpi.area_id) if kpi.area_id else None,
               "target_value": str(target) if target is not None else None,
               "direction": kpi.direction,
               "source_type": kpi.source_type,
               "source_id": str(kpi.source_id) if kpi.source_id else None,
               "is_active": kpi.is_active, "sort_order": kpi.sort_order,
               "current_value": str(current) if current is not None else None,
               "percent_of_target": percent, "on_target": on_target,
               "status": "green" if on_target else (
                   "red" if on_target is False else "unknown"),
               "created_at": _iso(kpi.created_at),
               "updated_at": _iso(kpi.updated_at)}
    if with_series:
        readings = [{"id": str(r.id), "date": r.date.isoformat(),
                     "jalali": jalali_dict(r.date),
                     "value": str(r.value), "note": r.note}
                    for r in kpi.readings.filter(is_deleted=False)
                    .order_by("date")]
        payload["readings"] = readings
        payload["series"] = readings
        payload["sparkline"] = [float(r["value"]) for r in readings]
    return payload


# --- person events (48) + people network (49) ----------------------------------

def _next_annual_gregorian(month, day, today):
    for year in (today.year, today.year + 1):
        try:
            candidate = date(year, month, day)
        except ValueError:  # Feb 29 -> Feb 28
            candidate = date(year, month, 28)
        if candidate >= today:
            return candidate
    return date(today.year + 1, month, min(day, 28))


def _next_annual_jalali(jmonth, jday, today):
    jy, _, _ = to_jalali(today)
    for year in (jy, jy + 1):
        day = min(jday, jalali_month_length(year, jmonth))
        candidate = from_jalali(year, jmonth, day)
        if candidate >= today:
            return candidate
    return from_jalali(jy + 1, jmonth,
                       min(jday, jalali_month_length(jy + 1, jmonth)))


def birthday_info(contact, today=None):
    """Dual-calendar birthday: next occurrence per calendar (48)."""
    today = today or timezone.localdate()
    calendar = getattr(contact, "birthday_calendar", None) or "both"
    jmonth, jday = contact.birthday_jalali_month, contact.birthday_jalali_day
    if (jmonth is None or jday is None) and contact.birthday:
        _, jmonth, jday = to_jalali(contact.birthday)
    out = {"calendar": calendar,
           "birthday": _iso(contact.birthday),
           "jalali_month": jmonth, "jalali_day": jday,
           "jalali_label": f"{jmonth:02d}-{jday:02d}"
           if jmonth and jday else None,
           "next_gregorian": None, "next_jalali": None,
           "next_occurrence": None, "days_until": None}
    candidates = []
    if contact.birthday and calendar in ("gregorian", "both"):
        nxt = _next_annual_gregorian(
            contact.birthday.month, contact.birthday.day, today)
        out["next_gregorian"] = {"date": nxt.isoformat(),
                                 "jalali": jalali_dict(nxt),
                                 "days_until": (nxt - today).days}
        candidates.append(nxt)
    if jmonth and jday and calendar in ("jalali", "both"):
        nxt = _next_annual_jalali(jmonth, jday, today)
        out["next_jalali"] = {"date": nxt.isoformat(),
                              "jalali": jalali_dict(nxt),
                              "days_until": (nxt - today).days}
        candidates.append(nxt)
    if candidates:
        nxt = min(candidates)
        out["next_occurrence"] = nxt.isoformat()
        out["jalali_next_occurrence"] = jalali_dict(nxt)
        out["days_until"] = (nxt - today).days
    return out


PERSON_EVENT_TYPES = ("birthday", "anniversary", "job_change",
                      "city_change", "life_event")


def person_events(owner, days=90, today=None):
    """Upcoming person-event triggers (48): dual birthdays +
    anniversary/job/city-change re-engagement triggers."""
    Contact, ContactEvent = (_m("people", "Contact"),
                            _m("people", "ContactEvent"))
    today = today or timezone.localdate()
    horizon = today + timedelta(days=int(days or 90))
    out = []
    for contact in Contact.objects.filter(
            owner=owner, is_deleted=False, archived_at__isnull=True):
        info = birthday_info(contact, today)
        if info["next_occurrence"] and \
                parse_date(info["next_occurrence"]) <= horizon:
            out.append({
                "kind": "birthday", "event_type": "birthday",
                "contact": registry.ref_of("contact", contact),
                "contact_id": str(contact.id),
                "title": f"تولد {registry.title_of('contact', contact)}",
                "date": info["next_occurrence"],
                "jalali": info["jalali_next_occurrence"],
                "days_until": info["days_until"],
                "trigger": info["days_until"] <= 7,
                "birthday": info})
    for event in ContactEvent.objects.filter(
            owner=owner, is_deleted=False,
            event_type__in=PERSON_EVENT_TYPES).select_related("contact"):
        event_day = event.start.date()
        if event.recurring_annual:
            if event.calendar_system in ("jalali", "both") and \
                    event.jalali_month and event.jalali_day:
                nxt = _next_annual_jalali(
                    event.jalali_month, event.jalali_day, today)
            else:
                nxt = _next_annual_gregorian(
                    event_day.month, event_day.day, today)
            occurrence = nxt
        else:
            occurrence = event_day
        trigger_start = occurrence - timedelta(
            days=event.trigger_days_before or 7)
        # One-off life changes stay as triggers for 30 days after.
        recent_change = event.event_type in ("job_change", "city_change") \
            and today - timedelta(days=30) <= occurrence <= today
        if not (today <= occurrence <= horizon or recent_change):
            continue
        out.append({
            "kind": event.event_type, "event_type": event.event_type,
            "id": str(event.id),
            "contact": registry.ref_of("contact", event.contact),
            "contact_id": str(event.contact_id),
            "title": event.title, "description": event.description,
            "date": occurrence.isoformat(),
            "jalali": jalali_dict(occurrence),
            "days_until": (occurrence - today).days,
            "trigger": trigger_start <= today or recent_change,
            "trigger_date": trigger_start.isoformat(),
            "calendar_system": event.calendar_system,
            "jalali_month": event.jalali_month,
            "jalali_day": event.jalali_day,
            "recurring_annual": event.recurring_annual,
            "old_value": event.old_value, "new_value": event.new_value})
    out.sort(key=lambda e: (e["days_until"] < 0, abs(e["days_until"])))
    return {"date": today.isoformat(), "jalali": jalali_dict(today),
            "days": int(days or 90), "events": out,
            "triggers": [e for e in out if e["trigger"]],
            "count": len(out)}


def create_person_event(owner, contact, data):
    """Create a typed person event; syncs the calendar twin (47/48)."""
    ContactEvent = _m("people", "ContactEvent")
    event_type = data.get("event_type") or data.get("kind") or "life_event"
    if event_type not in PERSON_EVENT_TYPES + (
            "meeting", "appointment", "personal_event", "other"):
        raise ValidationError(f"Unknown person event_type: {event_type}")
    tz = scheduling_tz(owner)
    day = parse_date(data.get("date") or data.get("start"),
                     jalali=bool(data.get("jalali_date")))
    if day is None and data.get("jalali_month") and data.get("jalali_day"):
        day = _next_annual_jalali(int(data["jalali_month"]),
                                  int(data["jalali_day"]),
                                  timezone.localdate())
    if day is None:
        raise ValidationError("date is required")
    start = parse_datetime(data.get("start"), tz) or datetime.combine(
        day, time(9, 0), tzinfo=tz)
    end = parse_datetime(data.get("end"), tz) or start + timedelta(hours=1)
    jy, jm, jd = to_jalali(day)
    event = ContactEvent.objects.create(
        owner=owner, contact=contact,
        title=data.get("title") or {
            "birthday": "تولد", "anniversary": "سالگرد",
            "job_change": "تغییر شغل", "city_change": "تغییر شهر",
        }.get(event_type, "رویداد"),
        description=data.get("description") or "",
        event_type=event_type, start=start, end=end,
        all_day=bool(data.get("all_day", True)),
        calendar_system=data.get("calendar_system") or (
            "both" if event_type in ("birthday", "anniversary")
            else "gregorian"),
        jalali_month=data.get("jalali_month") or jm,
        jalali_day=data.get("jalali_day") or jd,
        recurring_annual=bool(data.get(
            "recurring_annual",
            event_type in ("birthday", "anniversary"))),
        trigger_days_before=int(data.get("trigger_days_before") or 7),
        old_value=data.get("old_value") or "",
        new_value=data.get("new_value") or "")
    phase2.sync_contact_event(owner, event)
    # Job/city change updates the contact's notes context + cadence
    # trigger: stamp last_touch so cadence doesn't hide the trigger.
    return {"id": str(event.id), "event_type": event.event_type,
            "contact_id": str(contact.id), "title": event.title,
            "date": day.isoformat(), "jalali": jalali_dict(day),
            "start": _iso(event.start), "end": _iso(event.end),
            "calendar_system": event.calendar_system,
            "jalali_month": event.jalali_month,
            "jalali_day": event.jalali_day,
            "recurring_annual": event.recurring_annual,
            "trigger_days_before": event.trigger_days_before,
            "old_value": event.old_value, "new_value": event.new_value,
            "calendar_event_id": str(event.calendar_event_id)
            if event.calendar_event_id else None,
            "birthday": birthday_info(contact)
            if event_type == "birthday" else None}


def people_network(owner):
    """People network graph: contacts + groups + shared context (49)."""
    Contact, ContactGroup, ContactGroupMember = (
        _m("people", "Contact"), _m("people", "ContactGroup"),
        _m("people", "ContactGroupMember"))
    nodes, edges = [], []
    contacts = list(Contact.objects.filter(
        owner=owner, is_deleted=False, archived_at__isnull=True))
    for contact in contacts:
        cadence = phase2.contact_cadence(owner, contact)
        nodes.append({**registry.ref_of("contact", contact),
                      "key": f"contact:{contact.id}",
                      "cadence_status": cadence["cadence_status"],
                      "birthday": birthday_info(contact)})
    groups = list(ContactGroup.objects.filter(owner=owner, is_deleted=False))
    for group in groups:
        members = [str(m.contact_id) for m in
                   ContactGroupMember.objects.filter(
                       owner=owner, group=group, is_deleted=False,
                       contact__is_deleted=False)]
        nodes.append({"id": str(group.id), "type": "contact_group",
                      "entity_type": "contact_group", "title": group.name,
                      "subtitle": group.description, "color": group.color,
                      "key": f"contact_group:{group.id}",
                      "member_ids": members, "member_count": len(members)})
        for member_id in members:
            edges.append({"source_type": "contact",
                          "source_id": member_id,
                          "target_type": "contact_group",
                          "target_id": str(group.id),
                          "relation_type": "member_of",
                          "source": f"contact:{member_id}",
                          "target": f"contact_group:{group.id}"})
    # Contact<->contact links + shared project/goal involvement.
    contact_ids = {str(c.id) for c in contacts}
    for link in Link.objects.filter(
            owner=owner, is_deleted=False, source_type="contact",
            target_type="contact"):
        if str(link.source_id) in contact_ids and \
                str(link.target_id) in contact_ids:
            edges.append({"source_type": "contact",
                          "source_id": str(link.source_id),
                          "target_type": "contact",
                          "target_id": str(link.target_id),
                          "relation_type": link.relation_type,
                          "role": link.role,
                          "source": f"contact:{link.source_id}",
                          "target": f"contact:{link.target_id}"})
    involvement = {}
    for link in Link.objects.filter(
            owner=owner, is_deleted=False,
            relation_type__in=("involves", "waiting_on")):
        if link.source_type == "contact":
            involvement.setdefault(
                (link.target_type, str(link.target_id)), set()).add(
                str(link.source_id))
        elif link.target_type == "contact":
            involvement.setdefault(
                (link.source_type, str(link.source_id)), set()).add(
                str(link.target_id))
    shared = set()
    for (etype, eid), members in involvement.items():
        members = sorted(m for m in members if m in contact_ids)
        for i in range(len(members)):
            for j in range(i + 1, len(members)):
                key = (members[i], members[j], etype, eid)
                if key in shared:
                    continue
                shared.add(key)
                edges.append({"source_type": "contact",
                              "source_id": members[i],
                              "target_type": "contact",
                              "target_id": members[j],
                              "relation_type": "shared_context",
                              "via_type": etype, "via_id": eid,
                              "source": f"contact:{members[i]}",
                              "target": f"contact:{members[j]}"})
    degree = {}
    for edge in edges:
        degree[edge["source_id"]] = degree.get(edge["source_id"], 0) + 1
        degree[edge["target_id"]] = degree.get(edge["target_id"], 0) + 1
    for node in nodes:
        node["degree"] = degree.get(node["id"], 0)
    return {"nodes": nodes, "edges": edges,
            "contacts": [n for n in nodes if n["type"] == "contact"],
            "groups": [n for n in nodes if n["type"] == "contact_group"],
            "node_count": len(nodes), "edge_count": len(edges)}
