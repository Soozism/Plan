"""Notification creation service + due-task generator.

Other modules should call :func:`notify` rather than creating rows
directly. :func:`generate_due_task_notifications` is the one real-event
generator wired today: it is invoked lazily when a user lists their
notifications (no scheduler exists yet), and dedupe keys make repeat
invocations no-ops. A future Celery beat job can call the same function.
"""
from __future__ import annotations

from datetime import datetime, time, timedelta
from zoneinfo import ZoneInfo

from django.apps import apps
from django.db import IntegrityError, transaction
from django.utils import timezone

from modules.notifications.infrastructure.models import Notification

OPEN_TASK_STATUSES = ("inbox", "todo", "in_progress")
# Tasks due within this window get a "task_due" notification.
DUE_SOON_WINDOW = timedelta(hours=24)


# Direct-action payload per entity type (61): the client renders one
# button from this without guessing routes. ``endpoint`` is relative to
# /api/v1; ``url`` is the in-app deep link.
_ACTION_TEMPLATES = {
    "task": ("complete_task", "انجام شد", "POST",
             "/planner/tasks/{id}/complete/"),
    "habit": ("complete_habit", "ثبت عادت", "POST",
              "/habits/habits/{id}/complete/"),
    "contact": ("open_contact", "تماس بگیر", "GET", "/people/{id}"),
    "envelope": ("cover_envelope", "پوشش از پاکت دیگر", "POST",
                 "/finance/envelopes/{id}/cover/"),
    "budget": ("open_budget", "مشاهده بودجه", "GET",
               "/finance/budgets/{id}"),
    "goal": ("open_goal", "مشاهده هدف", "GET", "/goals/{id}"),
    "project": ("open_project", "مشاهده پروژه", "GET", "/projects/{id}"),
    "board": ("open_board", "باز کردن بوم", "GET",
              "/relations/canvas/boards/{id}/"),
    "event": ("open_event", "مشاهده رویداد", "GET",
              "/planner/calendar/{id}"),
    "note": ("open_note", "مشاهده یادداشت", "GET", "/notes/{id}"),
}


def derive_action(entity_type="", entity_id=None, url=""):
    """Context + direct-action payload for a notification (61)."""
    template = _ACTION_TEMPLATES.get(entity_type or "")
    if template and entity_id:
        kind, label, method, endpoint = template
        return {"type": kind, "label": label, "method": method,
                "endpoint": endpoint.format(id=entity_id),
                "url": url or endpoint.format(id=entity_id),
                "entity_type": entity_type,
                "entity_id": str(entity_id)}
    if url:
        return {"type": "open", "label": "مشاهده", "method": "GET",
                "endpoint": url, "url": url,
                "entity_type": entity_type or "",
                "entity_id": str(entity_id) if entity_id else None}
    return {}


def _owner_settings(owner):
    UserSettings = apps.get_model("core", "UserSettings")
    row, _ = UserSettings.objects.get_or_create(owner=owner)
    return row


def _settings_tz(settings_row):
    name = (getattr(settings_row, "timezone", "") or "").strip()
    if not name or name.upper() == "UTC":
        name = "Asia/Tehran"
    try:
        return ZoneInfo(name)
    except Exception:
        return ZoneInfo("Asia/Tehran")


def quiet_window(owner, *, now=None):
    """(in_quiet, deliver_after, settings) for the owner's quiet window.

    The window is local wall-clock and may wrap midnight
    (23:00-08:00). ``deliver_after`` is the next quiet-end instant.
    """
    row = _owner_settings(owner)
    if not getattr(row, "quiet_hours_enabled", True):
        return False, None, row
    tz = _settings_tz(row)
    now = now or timezone.now()
    local = now.astimezone(tz)
    start = row.quiet_start or time(23, 0)
    end = row.quiet_end or time(8, 0)
    if start == end:
        return False, None, row
    current = local.time()
    if start < end:
        in_quiet = start <= current < end
        end_day = local.date()
    else:  # wraps midnight
        in_quiet = current >= start or current < end
        end_day = local.date() + timedelta(days=1) \
            if current >= start else local.date()
    if not in_quiet:
        return False, None, row
    deliver = datetime.combine(end_day, end, tzinfo=tz)
    return True, deliver, row


def notify(owner, *, kind="info", title, body="", entity_type="",
           entity_id=None, url="", data=None, dedupe_key="",
           priority="normal", context=None, action=None, now=None,
           respect_quiet=True):
    """Create a notification, or return the existing one for dedupe_key.

    Phase 4 (61): derives context + direct action when not supplied and
    defers non-high-priority notifications created inside the quiet
    window to the window end (bundled into the morning digest when
    enabled). Deferred rows still exist and list normally; clients use
    ``deliver_after``/``is_deferred`` to hold the interruption.
    """
    if dedupe_key:
        existing = Notification.objects.filter(
            owner=owner, dedupe_key=dedupe_key
        ).first()
        if existing is not None:
            return existing, False
    data = dict(data or {})
    if priority not in ("low", "normal", "high"):
        priority = "normal"
    action = action or data.pop("action", None) or derive_action(
        entity_type, entity_id, url)
    context = context or data.pop("context", None) or {
        "entity_type": entity_type or "",
        "entity_id": str(entity_id) if entity_id else None,
        "url": url or "",
        "kind": kind,
        **{k: data[k] for k in ("date", "jalali", "due_date",
                                "cadence_status", "funding_status",
                                "health", "rule_key", "board_id")
           if k in data},
    }
    deliver_after = None
    bundled = False
    if respect_quiet and priority != "high":
        in_quiet, deliver, row = quiet_window(owner, now=now)
        if in_quiet:
            deliver_after = deliver
            bundled = bool(getattr(row, "morning_digest_enabled", True))
    try:
        with transaction.atomic():
            notification = Notification.objects.create(
                owner=owner,
                kind=kind,
                title=title,
                body=body,
                entity_type=entity_type,
                entity_id=entity_id,
                url=url,
                data=data,
                dedupe_key=dedupe_key,
                priority=priority,
                deliver_after=deliver_after,
                bundled=bundled,
                context=context,
                action=action,
            )
    except IntegrityError:
        # Lost a race against the unique dedupe constraint.
        return (
            Notification.objects.get(owner=owner, dedupe_key=dedupe_key),
            False,
        )
    return notification, True


def generate_due_task_notifications(owner, *, now=None) -> int:
    """Create task_due / task_overdue notifications for open tasks.

    Returns how many were newly created. Idempotent per task per day
    (overdue) / per due-date (due soon) via dedupe keys.
    """
    from modules.planner.infrastructure.models import Task

    now = now or timezone.now()
    created = 0
    tasks = (
        Task.objects.for_owner(owner)
        .filter(
            status__in=OPEN_TASK_STATUSES,
            due_date__isnull=False,
            due_date__lte=now + DUE_SOON_WINDOW,
        )
        .order_by("due_date")[:200]
    )
    for task in tasks:
        if task.due_date < now:
            kind = Notification.Kind.TASK_OVERDUE
            title = f"Task overdue: {task.title}"
            dedupe_key = f"task_overdue:{task.id}:{now.date().isoformat()}"
        else:
            kind = Notification.Kind.TASK_DUE
            title = f"Task due soon: {task.title}"
            dedupe_key = (
                f"task_due:{task.id}:{task.due_date.date().isoformat()}"
            )
        _, was_created = notify(
            owner,
            kind=kind,
            title=title,
            body=f"Due {task.due_date.isoformat()}",
            entity_type="task",
            entity_id=task.id,
            url=f"/planner/tasks/{task.id}",
            data={"due_date": task.due_date.isoformat(),
                  "priority": task.priority},
            dedupe_key=dedupe_key,
        )
        created += int(was_created)
    return created
