"""Phase-2 cross-module logic (features 9-17, 21, 28, 35, 36, 40,
43-47, 55-57, 60 helpers).

One place for computed board/week/orphan/cadence/KR/habit-strength
logic so per-module serializers, the board endpoint, the week board,
dashboard KPIs and Celery tasks all read the same truth. Everything
is computed on read from real rows (no stored counters except the
materialized DailySummary). Money is decimal strings, currency IRR
unless the row says otherwise.
"""
from __future__ import annotations

import json
from datetime import date, datetime, time, timedelta
from decimal import Decimal

from django.apps import apps
from django.db.models import Q, Sum
from django.utils import timezone

from modules.relations.application import registry
from modules.relations.infrastructure.models import Link
from shared.domain.exceptions import NotFoundError, ValidationError
from shared.utilities.jalali import (
    WEEKDAY_NAMES_FA, jalali_dict, week_days, week_start_saturday,
)

OPEN_TASK = ("inbox", "todo", "in_progress")
HORIZONS = ["inbox", "someday", "anytime", "upcoming", "today",
            "evening", "logbook"]


def _m(app, name):
    return apps.get_model(app, name)


def _money(value) -> str:
    return str(Decimal(value or 0).quantize(Decimal("0.01")))


def _iso(value):
    return value.isoformat() if value else None


def _pct(done, total):
    return round(100.0 * done / total, 2) if total else 0.0


# --- settings ---------------------------------------------------------------

def user_settings(owner):
    """UserSettings row (created on demand) + normalized defaults."""
    UserSettings = _m("core", "UserSettings")
    row, _ = UserSettings.objects.get_or_create(owner=owner)
    return row


def settings_dict(owner) -> dict:
    row = user_settings(owner)
    work_days = row.work_days or [5, 6, 0, 1, 2]
    windows = row.scheduling_windows or {
        "work": {"days": work_days, "start": row.work_start.strftime("%H:%M"),
                 "end": row.work_end.strftime("%H:%M")},
        "awake": {"days": [0, 1, 2, 3, 4, 5, 6],
                  "start": row.awake_start.strftime("%H:%M"),
                  "end": row.awake_end.strftime("%H:%M")},
    }
    return {
        "habit_active_cap": row.habit_active_cap or 7,
        "work_days": work_days,
        "work_start": row.work_start.strftime("%H:%M:%S"),
        "work_end": row.work_end.strftime("%H:%M:%S"),
        "awake_start": row.awake_start.strftime("%H:%M:%S"),
        "awake_end": row.awake_end.strftime("%H:%M:%S"),
        "scheduling_windows": windows,
        "default_currency": row.default_currency or "IRR",
    }


# --- dependencies / blocking (9) ---------------------------------------------

def _task_ref(task):
    return {"id": str(task.id), "title": task.title, "status": task.status,
            "horizon": getattr(task, "horizon", "inbox"),
            "due_date": _iso(task.due_date)}


def blocked_by(owner, task) -> list[dict]:
    """Open predecessors: TaskDependency rows + incoming blocks links."""
    Task = _m("planner", "Task")
    TaskDependency = _m("planner", "TaskDependency")
    ids = set(TaskDependency.objects.filter(
        owner=owner, successor_id=task.id,
    ).values_list("predecessor_id", flat=True))
    ids |= set(Link.objects.filter(
        owner=owner, relation_type="blocks", target_type="task",
        target_id=task.id, source_type="task", is_deleted=False,
    ).values_list("source_id", flat=True))
    rows = Task.objects.filter(
        owner=owner, id__in=ids, is_deleted=False,
    ).exclude(status__in=("done", "cancelled"))
    return [_task_ref(t) for t in rows]


def blocking(owner, task) -> list[dict]:
    Task = _m("planner", "Task")
    TaskDependency = _m("planner", "TaskDependency")
    ids = set(TaskDependency.objects.filter(
        owner=owner, predecessor_id=task.id,
    ).values_list("successor_id", flat=True))
    ids |= set(Link.objects.filter(
        owner=owner, relation_type="blocks", source_type="task",
        source_id=task.id, target_type="task", is_deleted=False,
    ).values_list("target_id", flat=True))
    rows = Task.objects.filter(owner=owner, id__in=ids, is_deleted=False)
    return [_task_ref(t) for t in rows]


def dependency_info(owner, task) -> dict:
    blockers = blocked_by(owner, task)
    # Date violation: a blocker due after this task starts/is due.
    violation = False
    anchor = task.start_date or task.due_date
    if anchor:
        for blocker in blockers:
            if blocker["due_date"] and blocker["due_date"] > anchor.isoformat():
                violation = True
    return {
        "is_blocked": bool(blockers),
        "blocked_by": blockers,
        "blocking": blocking(owner, task),
        "dependency_violation": violation,
        "is_next_action": task.status in OPEN_TASK and not blockers,
    }


def next_actions(owner, limit=100):
    Task = _m("planner", "Task")
    tasks = Task.objects.filter(
        owner=owner, is_deleted=False, status__in=OPEN_TASK,
    ).exclude(horizon__in=("someday", "logbook"))[:limit * 2]
    out = []
    for task in tasks:
        if not blocked_by(owner, task):
            out.append(task)
        if len(out) >= limit:
            break
    return out


# --- horizon (28) -------------------------------------------------------------

def derive_horizon(status, start_date, due_date, today=None) -> str:
    today = today or timezone.localdate()
    if status in ("done", "cancelled"):
        return "logbook"
    start = start_date.date() if isinstance(start_date, datetime) else start_date
    due = due_date.date() if isinstance(due_date, datetime) else due_date
    if start and start > today:
        return "upcoming"
    if (start and start == today) or (due and due <= today):
        return "today"
    if start or due:
        return "anytime"
    return "inbox"


def rollover_tasks(owner, today=None) -> int:
    """Today/Evening tasks left from a previous day roll once per day."""
    today = today or timezone.localdate()
    Task = _m("planner", "Task")
    start = timezone.make_aware(datetime.combine(today, time.min))
    stale = Task.objects.filter(
        owner=owner, is_deleted=False, status__in=OPEN_TASK,
        horizon__in=("today", "evening"),
    ).filter(Q(start_date__lt=start) | Q(due_date__lt=start))
    count = 0
    for task in stale:
        if task.last_rollover_date == today:
            continue
        task.rollover_count = (task.rollover_count or 0) + 1
        task.last_rollover_date = today
        task.horizon = "today"
        task.save(update_fields=["rollover_count", "last_rollover_date",
                                 "horizon", "updated_at"])
        count += 1
    return count


# --- money attached (10) -------------------------------------------------------

def attached_money(owner, entity_type, entity) -> dict:
    """Expense/income attached to a project, goal or contact.

    Sources: real FKs on Transaction (phase 2), funds/involves Links
    (phase 1), and reference_type/reference_id (legacy). De-duplicated.
    """
    Transaction = _m("finance", "Transaction")
    ids = set()
    fk = {"project": "project_id", "goal": "goal_id",
          "contact": "contact_id"}.get(entity_type)
    if fk:
        ids |= set(Transaction.objects.filter(
            owner=owner, is_deleted=False, **{fk: entity.id},
        ).values_list("id", flat=True))
    relation = "involves" if entity_type == "contact" else "funds"
    for link in Link.objects.filter(
            owner=owner, is_deleted=False,
            relation_type__in=(relation, "related")).filter(
            Q(source_type="transaction", target_type=entity_type,
              target_id=entity.id)
            | Q(target_type="transaction", source_type=entity_type,
                source_id=entity.id)):
        ids.add(link.source_id if link.source_type == "transaction"
                else link.target_id)
    ids |= set(Transaction.objects.filter(
        owner=owner, is_deleted=False, reference_type=entity_type,
        reference_id=entity.id).values_list("id", flat=True))
    if entity_type == "contact":
        Payee = _m("finance", "Payee")
        payee_ids = Payee.objects.filter(
            owner=owner, contact_id=entity.id, is_deleted=False,
        ).values_list("id", flat=True)
        ids |= set(Transaction.objects.filter(
            owner=owner, is_deleted=False, payee_id__in=list(payee_ids),
        ).values_list("id", flat=True))
    qs = Transaction.objects.filter(owner=owner, id__in=ids, is_deleted=False)
    spent = qs.filter(transaction_type="expense").aggregate(
        t=Sum("amount"))["t"] or Decimal("0")
    income = qs.filter(transaction_type="income").aggregate(
        t=Sum("amount"))["t"] or Decimal("0")
    budget = getattr(entity, "budget", None)
    return {
        "spent": _money(spent), "spent_amount": _money(spent),
        "income": _money(income), "net": _money(income - spent),
        "budget": _money(budget) if budget is not None else None,
        "budget_amount": _money(budget) if budget is not None else None,
        "budget_remaining": (_money(budget - spent)
                             if budget is not None else None),
        "budget_percent_used": (round(float(spent / budget * 100), 2)
                                if budget else None),
        "currency": getattr(entity, "budget_currency", None) or "IRR",
        "currency_code": getattr(entity, "budget_currency", None) or "IRR",
        "transaction_count": qs.count(),
        "transactions": [{
            "id": str(tx.id), "description": tx.description,
            "amount": _money(tx.amount), "currency_code": tx.currency_code,
            "transaction_type": tx.transaction_type,
            "date": _iso(tx.date),
            "project_id": str(tx.project_id) if tx.project_id else None,
            "goal_id": str(tx.goal_id) if tx.goal_id else None,
            "contact_id": str(tx.contact_id) if tx.contact_id else None,
            "payee_id": str(tx.payee_id) if tx.payee_id else None,
        } for tx in qs.order_by("-date", "-created_at")[:50]],
    }


def budget_performance(owner, budget) -> dict:
    Transaction = _m("finance", "Transaction")
    qs = Transaction.objects.filter(
        owner=owner, is_deleted=False, transaction_type="expense",
        date__gte=budget.period_start, date__lte=budget.period_end,
        currency_code=budget.currency_code or "IRR")
    if budget.category_id:
        qs = qs.filter(category_id=budget.category_id)
    if getattr(budget, "project_id", None):
        qs = qs.filter(project_id=budget.project_id)
    if getattr(budget, "goal_id", None):
        qs = qs.filter(goal_id=budget.goal_id)
    spent = qs.aggregate(t=Sum("amount"))["t"] or Decimal("0")
    amount = budget.amount or Decimal("0")
    percent = float(spent / amount * 100) if amount else 0.0
    threshold = float(budget.alert_threshold or Decimal("0.8")) * 100
    if percent >= 100:
        funding = "over"
    elif percent >= threshold:
        funding = "near_limit"
    elif percent > 0:
        funding = "funded"
    else:
        funding = "unfunded"
    return {
        "spent": _money(spent), "remaining": _money(amount - spent),
        "amount": _money(amount), "percent_used": round(percent, 2),
        "funding_status": funding, "is_over_budget": percent >= 100,
        "is_near_limit": percent >= threshold,
        "alert": percent >= threshold,
        "currency_code": budget.currency_code or "IRR",
    }


def budget_alerts(owner, on_date=None) -> list[dict]:
    on_date = on_date or timezone.localdate()
    Budget = _m("finance", "Budget")
    out = []
    for budget in Budget.objects.filter(
            owner=owner, is_deleted=False, is_active=True,
            period_start__lte=on_date, period_end__gte=on_date):
        perf = budget_performance(owner, budget)
        if perf["alert"]:
            out.append({
                "id": str(budget.id), "type": "budget_alert",
                "title": budget.name, "name": budget.name, **perf,
                "period_start": _iso(budget.period_start),
                "period_end": _iso(budget.period_end),
            })
    return out


# --- people involvement (11) + cadence (46) + timeline (47) -------------------

def involvements(owner, entity_type, entity_id) -> list[dict]:
    """People involved in an entity, with role (involves/waiting_on)."""
    out = []
    links = Link.objects.filter(owner=owner, is_deleted=False,
                                relation_type__in=("involves", "waiting_on"))
    for link in links:
        contact_id = None
        direction = None
        if link.source_type == entity_type and str(link.source_id) == str(entity_id) \
                and link.target_type == "contact":
            contact_id, direction = link.target_id, "outgoing"
        elif link.target_type == entity_type and str(link.target_id) == str(entity_id) \
                and link.source_type == "contact":
            contact_id, direction = link.source_id, "incoming"
        if contact_id is None:
            continue
        contact = registry.resolve(owner, "contact", contact_id, required=False)
        if contact is None:
            continue
        out.append({
            "link_id": str(link.id), "contact_id": str(contact.id),
            "contact": registry.ref_of("contact", contact),
            "name": registry.title_of("contact", contact),
            "role": link.role or "", "relation_type": link.relation_type,
            "direction": direction,
        })
    return out


def contact_cadence(owner, contact, today=None) -> dict:
    today = today or timezone.localdate()
    Interaction = _m("people", "Interaction")
    CalendarEvent = _m("planner", "CalendarEvent")
    # Cap at end of `today` so future-dated touches (or a board anchored
    # in the past) do not reset cadence.
    cap = timezone.make_aware(datetime.combine(today + timedelta(days=1),
                                               time.min))
    last = None
    row = Interaction.objects.filter(
        owner=owner, contact_id=contact.id, is_deleted=False,
        occurred_at__lt=cap,
    ).order_by("-occurred_at").first()
    if row:
        last = row.occurred_at
    event = CalendarEvent.objects.filter(
        owner=owner, contacts__id=contact.id, is_deleted=False,
        start__lt=min(timezone.now(), cap),
    ).order_by("-start").first()
    if event and (last is None or event.start > last):
        last = event.start
    if getattr(contact, "last_touch_at", None) and \
            contact.last_touch_at < cap and \
            (last is None or contact.last_touch_at > last):
        last = contact.last_touch_at
    cadence = contact.cadence_days
    if not cadence:
        status = "dormant"
        next_due = None
        overdue_days = 0
    elif last is None:
        status, next_due, overdue_days = "overdue", today, cadence
    else:
        next_due = last.date() + timedelta(days=cadence)
        overdue_days = max(0, (today - next_due).days)
        if today > next_due:
            status = "overdue"
        elif (next_due - today).days <= 7:
            status = "due_this_week"
        else:
            status = "ok"
    # Open promises give the return card its context.
    Task = _m("planner", "Task")
    promise_ids = set()
    for link in Link.objects.filter(
            owner=owner, is_deleted=False, relation_type="waiting_on"):
        if link.target_type == "contact" and link.target_id == contact.id \
                and link.source_type == "task":
            promise_ids.add(link.source_id)
        if link.source_type == "contact" and link.source_id == contact.id \
                and link.target_type == "task":
            promise_ids.add(link.target_id)
    promises = Task.objects.filter(
        owner=owner, id__in=promise_ids, is_deleted=False,
    ).exclude(status__in=("done", "cancelled")).count()
    return {
        "cadence_days": cadence,
        "cadence_tier": getattr(contact, "cadence_tier", "") or "",
        "last_touch": _iso(last), "last_touch_at": _iso(last),
        "next_due": _iso(next_due) if cadence else None,
        "cadence_status": status, "overdue_days": overdue_days,
        "open_promises": promises,
    }


def relationship_timeline(owner, contact, limit=100) -> list[dict]:
    """Unified timeline: interactions + calendar/contact events +
    activity + promises (tasks waiting_on/involving the contact)."""
    Interaction = _m("people", "Interaction")
    ContactEvent = _m("people", "ContactEvent")
    CalendarEvent = _m("planner", "CalendarEvent")
    Task = _m("planner", "Task")
    items = []
    for row in Interaction.objects.filter(
            owner=owner, contact_id=contact.id, is_deleted=False):
        items.append({
            "id": str(row.id), "kind": "interaction",
            "type": row.interaction_type, "title": row.title,
            "description": row.description,
            "occurred_at": _iso(row.occurred_at),
            "follow_up_date": _iso(row.follow_up_date),
        })
    seen_calendar = set()
    for event in CalendarEvent.objects.filter(
            owner=owner, contacts__id=contact.id, is_deleted=False):
        seen_calendar.add(event.id)
        items.append({
            "id": str(event.id), "kind": "calendar_event",
            "type": event.event_type, "title": event.title,
            "description": event.description,
            "occurred_at": _iso(event.start), "start": _iso(event.start),
            "end": _iso(event.end), "location": event.location,
            "source_contact_event_id": (
                str(event.source_contact_event_id)
                if event.source_contact_event_id else None),
        })
    for row in ContactEvent.objects.filter(
            owner=owner, contact_id=contact.id, is_deleted=False):
        if row.calendar_event_id and row.calendar_event_id in seen_calendar:
            continue  # unified twin already shown
        items.append({
            "id": str(row.id), "kind": "contact_event",
            "type": row.event_type, "title": row.title,
            "description": row.description,
            "occurred_at": _iso(row.start), "start": _iso(row.start),
            "end": _iso(row.end), "location": row.location,
            "calendar_event_id": (str(row.calendar_event_id)
                                  if row.calendar_event_id else None),
        })
    promise_ids = set()
    for link in Link.objects.filter(
            owner=owner, is_deleted=False,
            relation_type__in=("waiting_on", "involves")):
        if link.target_type == "contact" and link.target_id == contact.id \
                and link.source_type == "task":
            promise_ids.add(link.source_id)
        if link.source_type == "contact" and link.source_id == contact.id \
                and link.target_type == "task":
            promise_ids.add(link.target_id)
    for task in Task.objects.filter(
            owner=owner, id__in=promise_ids, is_deleted=False):
        items.append({
            "id": str(task.id), "kind": "promise", "type": "task",
            "title": task.title, "status": task.status,
            "occurred_at": _iso(task.due_date or task.created_at),
            "due_date": _iso(task.due_date),
        })
    items.sort(key=lambda i: i["occurred_at"] or "", reverse=True)
    return items[:limit]


def sync_contact_event(owner, contact_event):
    """Create/update the CalendarEvent twin of a ContactEvent (47)."""
    CalendarEvent = _m("planner", "CalendarEvent")
    event = None
    if contact_event.calendar_event_id:
        event = CalendarEvent.objects.filter(
            id=contact_event.calendar_event_id, owner=owner).first()
    if event is None:
        event = CalendarEvent(owner=owner)
    event.title = contact_event.title
    event.description = contact_event.description
    event.event_type = "meeting" if contact_event.event_type == "meeting" \
        else "personal"
    event.start, event.end = contact_event.start, contact_event.end
    event.timezone = contact_event.timezone or "UTC"
    event.all_day = contact_event.all_day
    event.location = contact_event.location
    event.source = "contact_event"
    event.source_contact_event_id = contact_event.id
    event.save()
    event.contacts.set([contact_event.contact_id])
    if contact_event.calendar_event_id != event.id:
        contact_event.calendar_event_id = event.id
        contact_event.save(update_fields=["calendar_event", "updated_at"])
    return event


# --- habits: strength, heatmap, XP (21, 43, 44) -------------------------------

def habit_strength(owner, habit, today=None, window_days=90) -> float:
    """Forgiving weighted adherence 0..1 (Loop-style): recent days
    weigh more, freeze/rest days are excluded, a miss decays the
    score gradually instead of zeroing it."""
    today = today or timezone.localdate()
    records = {r.completion_date: r for r in habit.completion_records.filter(
        is_deleted=False,
        completion_date__gte=today - timedelta(days=window_days - 1),
        completion_date__lte=today)}
    rest = set(habit.rest_weekdays or [])
    weighted_done = weighted_total = 0.0
    for offset in range(window_days):
        day = today - timedelta(days=offset)
        if day < habit.start_date:
            continue
        if habit.end_date and day > habit.end_date:
            continue
        if day.weekday() in rest:
            continue
        record = records.get(day)
        if record and (record.is_freeze or record.is_rest
                       or record.status == "skipped"):
            continue
        if not habit.is_due_today(day) and record is None:
            continue
        weight = 0.97 ** offset
        weighted_total += weight
        if record and record.status == "completed":
            weighted_done += weight
    if not weighted_total:
        return 0.0
    return round(weighted_done / weighted_total, 4)


def habit_xp(owner, habit) -> dict:
    completions = habit.completion_records.filter(
        is_deleted=False, status="completed").count()
    xp = completions * (habit.xp_per_completion or 10)
    goal_id = habit.goal_id
    if not goal_id:
        link = Link.objects.filter(
            owner=owner, is_deleted=False, relation_type__in=("serves", "related"),
        ).filter(Q(source_type="habit", source_id=habit.id, target_type="goal")
                 | Q(target_type="habit", target_id=habit.id,
                     source_type="goal")).first()
        if link:
            goal_id = link.target_id if link.source_type == "habit" \
                else link.source_id
    return {"xp": xp, "xp_per_completion": habit.xp_per_completion or 10,
            "completions": completions,
            "goal_id": str(goal_id) if goal_id else None}


def habit_payload_extra(owner, habit) -> dict:
    strength = habit_strength(owner, habit)
    return {
        "kind": habit.kind, "cue": habit.cue,
        "routine_stack": habit.routine_stack,
        "routine_order": habit.routine_order,
        "waitlisted": habit.waitlisted,
        "rest_weekdays": habit.rest_weekdays or [],
        "strength": strength, "strength_score": strength,
        "strength_percent": round(strength * 100, 2),
        **habit_xp(owner, habit),
    }


def habit_heatmap(owner, habit, jalali_year=None, year=None) -> dict:
    """Jalali-year heatmap cells (Gregorian date + Jalali label)."""
    from shared.utilities.jalali import from_jalali, jalali_month_length, to_jalali
    if jalali_year is None and year is not None:
        # A Gregorian-looking year (>1700) maps to its Jalali year.
        jalali_year = to_jalali(date(int(year), 7, 1))[0] \
            if int(year) > 1700 else int(year)
    if jalali_year is None:
        jalali_year = to_jalali(timezone.localdate())[0]
    jalali_year = int(jalali_year)
    start = from_jalali(jalali_year, 1, 1)
    end = from_jalali(jalali_year, 12, jalali_month_length(jalali_year, 12))
    records = {r.completion_date: r for r in habit.completion_records.filter(
        is_deleted=False, completion_date__gte=start, completion_date__lte=end)}
    rest = set(habit.rest_weekdays or [])
    cells, months = [], []
    day = start
    while day <= end:
        record = records.get(day)
        if record and record.is_freeze:
            status = "freeze"
        elif record and (record.is_rest or day.weekday() in rest):
            status = "rest"
        elif record:
            status = record.status
        elif day.weekday() in rest:
            status = "rest"
        elif day > timezone.localdate():
            status = "future"
        elif habit.is_due_today(day):
            status = "missed"
        else:
            status = "not_scheduled"
        j = jalali_dict(day)
        cells.append({
            "date": day.isoformat(), "jalali": j, "jalali_label": j["label"],
            "status": status,
            "value": 1 if status == "completed" else 0,
            "weekday_index": (day.weekday() - 5) % 7,  # 0=Saturday
        })
        day += timedelta(days=1)
    for month in range(1, 13):
        month_cells = [c for c in cells if c["jalali"]["month"] == month]
        done = sum(c["value"] for c in month_cells)
        scheduled = sum(1 for c in month_cells
                        if c["status"] in ("completed", "missed", "failed"))
        months.append({
            "month": month, "month_name": month_cells[0]["jalali"]["month_name"]
            if month_cells else "", "completed": done,
            "scheduled": scheduled, "percent": _pct(done, scheduled),
            "cells": month_cells,
        })
    return {
        "habit_id": str(habit.id), "title": habit.title,
        "jalali_year": jalali_year, "year_jalali": jalali_year,
        "start_date": start.isoformat(), "end_date": end.isoformat(),
        "strength": habit_strength(owner, habit),
        "cells": cells, "days": cells, "months": months,
        "completed": sum(c["value"] for c in cells),
    }


def enforce_habit_cap(owner, habit=None) -> bool:
    """True if a new/activating habit must waitlist (cap reached)."""
    cap = settings_dict(owner)["habit_active_cap"]
    Habit = _m("habits", "Habit")
    active = Habit.objects.filter(
        owner=owner, is_deleted=False, status="active", waitlisted=False)
    if habit is not None and habit.pk:
        active = active.exclude(pk=habit.pk)
    return active.count() >= cap


# --- KR auto-source + goal strict form (12, 40) --------------------------------

KR_SOURCE_TYPES = ["manual", "habit_adherence", "habit_completions",
                   "budget_balance", "budget_spent", "project_progress",
                   "tasks_done", "note_count", "goal_progress",
                   "account_balance"]


def kr_computed_current(owner, kr):
    """Computed current value for an auto-sourced KR (Decimal)."""
    source = getattr(kr, "source_type", "manual") or "manual"
    if source == "manual":
        return kr.current_value
    source_id = kr.source_id
    try:
        if source in ("habit_adherence", "habit_completions"):
            Habit = _m("habits", "Habit")
            habit = Habit.objects.filter(
                owner=owner, id=source_id, is_deleted=False).first()
            if habit is None:
                return kr.current_value
            if source == "habit_adherence":
                # Percent if the target looks like a percent, else 0..1.
                strength = Decimal(str(habit_strength(owner, habit)))
                return strength * 100 if kr.target_value > 1 else strength
            return Decimal(habit.completion_records.filter(
                is_deleted=False, status="completed").count())
        if source in ("budget_balance", "budget_spent"):
            Budget = _m("finance", "Budget")
            budget = Budget.objects.filter(
                owner=owner, id=source_id, is_deleted=False).first()
            if budget is None:
                return kr.current_value
            perf = budget_performance(owner, budget)
            return Decimal(perf["remaining"] if source == "budget_balance"
                           else perf["spent"])
        if source == "project_progress":
            Project = _m("projects", "Project")
            project = Project.objects.filter(
                owner=owner, id=source_id or getattr(kr.goal, "project_id", None),
                is_deleted=False).first()
            if project is None:
                return kr.current_value
            from modules.relations.application.rollups import project_rollup
            percent = Decimal(str(project_rollup(owner, project)
                                  ["progress_percent"]))
            return percent if kr.target_value > 1 else percent / 100
        if source == "tasks_done":
            Task = _m("planner", "Task")
            qs = Task.objects.filter(owner=owner, is_deleted=False,
                                     status="done")
            if source_id:
                qs = qs.filter(Q(project_id=source_id) | Q(goal_id=source_id))
            else:
                qs = qs.filter(goal_id=kr.goal_id)
            return Decimal(qs.count())
        if source == "note_count":
            Note = _m("notes", "Note")
            qs = Note.objects.filter(owner=owner, is_deleted=False)
            if source_id:
                qs = qs.filter(Q(project_id=source_id) | Q(area_id=source_id))
            return Decimal(qs.count())
        if source == "goal_progress":
            if source_id and str(source_id) == str(kr.goal_id):
                return kr.current_value  # self-reference guard
            Goal = _m("goals", "Goal")
            goal = Goal.objects.filter(
                owner=owner, id=source_id or kr.goal_id,
                is_deleted=False).first()
            if goal is None:
                return kr.current_value
            percent = goal_progress(owner, goal)["percent"]
            return Decimal(str(percent if kr.target_value > 1
                               else percent / 100))
        if source == "account_balance":
            Account = _m("finance", "FinancialAccount")
            account = Account.objects.filter(
                owner=owner, id=source_id, is_deleted=False).first()
            return account.current_balance if account else kr.current_value
    except Exception:
        return kr.current_value
    return kr.current_value


def kr_payload(owner, kr) -> dict:
    computed = kr_computed_current(owner, kr)
    if kr.key_result_type == "boolean":
        fraction = Decimal("1") if computed > 0 else Decimal("0")
    elif kr.target_value == kr.initial_value:
        fraction = Decimal("1") if computed >= kr.target_value else Decimal("0")
    else:
        fraction = (computed - kr.initial_value) / \
            (kr.target_value - kr.initial_value)
        fraction = max(Decimal("0"), min(Decimal("1"), fraction))
    return {
        "id": str(kr.id), "goal_id": str(kr.goal_id), "title": kr.title,
        "description": kr.description, "key_result_type": kr.key_result_type,
        "initial_value": str(kr.initial_value),
        "current_value": str(computed), "computed_current": str(computed),
        "stored_current_value": str(kr.current_value),
        "target_value": str(kr.target_value), "unit": kr.unit,
        "weight": kr.weight, "source_type": kr.source_type or "manual",
        "source_id": str(kr.source_id) if kr.source_id else None,
        "progress": float(fraction), "progress_percent": float(fraction * 100),
        "score": float(fraction),
    }


def goal_progress(owner, goal) -> dict:
    krs = list(goal.key_results.filter(is_deleted=False))
    weighted, total_weight, completed = Decimal("0"), 0, 0
    for kr in krs:
        weight = max(1, kr.weight or 1)
        total_weight += weight
        fraction = Decimal(str(kr_payload(owner, kr)["progress"]))
        weighted += fraction * weight
        completed += int(fraction >= 1)
    score = float(weighted / total_weight) if total_weight else 0.0
    return {"score": round(score, 4), "percent": round(score * 100, 2),
            "completed": completed, "total": len(krs)}


def goal_health(owner, goal, today=None) -> str:
    if goal.status == "completed":
        return "done"
    if getattr(goal, "health", ""):
        return goal.health
    today = today or timezone.localdate()
    progress = goal_progress(owner, goal)["score"]
    if goal.target_date and goal.start_date and goal.target_date > goal.start_date:
        elapsed = (today - goal.start_date).days / \
            (goal.target_date - goal.start_date).days
        elapsed = max(0.0, min(1.0, elapsed))
        if progress + 0.1 >= elapsed:
            return "on_track"
        if progress + 0.3 >= elapsed:
            return "at_risk"
        return "off_track"
    if goal.target_date and goal.target_date < today:
        return "off_track"
    return "on_track" if progress > 0 else "at_risk"


def validate_goal_strict(owner, goal, *, outcome=None, kr_count=None):
    """Feature 40 warnings/errors for the strict goal form.

    Hard errors only when the caller opts into strict mode; the
    payload always carries ``strict`` diagnostics so the frontend
    form can enforce outcome + 2..5 KRs + score 0..1.
    """
    krs = kr_count if kr_count is not None else \
        goal.key_results.filter(is_deleted=False).count()
    outcome_text = outcome if outcome is not None else \
        (getattr(goal, "outcome", "") or "")
    issues = []
    if not outcome_text.strip():
        issues.append("outcome sentence is required")
    if not 2 <= krs <= 5:
        issues.append(f"goal needs 2-5 key results (has {krs})")
    score = getattr(goal, "score", None)
    if score is not None and not (Decimal("0") <= score <= Decimal("1")):
        issues.append("score must be between 0 and 1")
    return {"valid": not issues, "issues": issues, "kr_count": krs,
            "outcome": outcome_text,
            "score": float(score) if score is not None else
            goal_progress(owner, goal)["score"]}


# --- project outcome / milestone grouping (36) ---------------------------------

def milestone_grouping(owner, project) -> list[dict]:
    Task = _m("planner", "Task")
    out = []
    for milestone in project.milestones.filter(is_deleted=False):
        tasks = Task.objects.filter(
            owner=owner, milestone_id=milestone.id, is_deleted=False)
        total, done = tasks.count(), tasks.filter(status="done").count()
        out.append({
            "id": str(milestone.id), "title": milestone.title,
            "status": milestone.status, "due_date": _iso(milestone.due_date),
            "tasks_total": total, "tasks_done": done,
            "progress_percent": _pct(done, total),
            "tasks": [_task_ref(t) for t in tasks],
        })
    ungrouped = Task.objects.filter(
        owner=owner, project_id=project.id, milestone__isnull=True,
        is_deleted=False)
    out.append({
        "id": None, "title": "Ungrouped", "status": "",
        "tasks_total": ungrouped.count(),
        "tasks_done": ungrouped.filter(status="done").count(),
        "progress_percent": _pct(
            ungrouped.filter(status="done").count(), ungrouped.count()),
        "tasks": [_task_ref(t) for t in ungrouped],
    })
    return out


# --- orphans (14) ---------------------------------------------------------------

def orphans(owner, today=None) -> dict:
    today = today or timezone.localdate()
    Project, Goal, Habit, Contact, Task, Note = (
        _m("projects", "Project"), _m("goals", "Goal"), _m("habits", "Habit"),
        _m("people", "Contact"), _m("planner", "Task"), _m("notes", "Note"))
    groups = {}

    def add(key, entity_type, obj, reason):
        ref = registry.ref_of(entity_type, obj)
        ref["reason"] = reason
        groups.setdefault(key, []).append(ref)

    for project in Project.objects.filter(owner=owner, is_deleted=False) \
            .exclude(status__in=("completed", "cancelled")):
        open_tasks = Task.objects.filter(
            owner=owner, project_id=project.id, is_deleted=False,
            status__in=OPEN_TASK)
        if not any(not blocked_by(owner, t) for t in open_tasks):
            add("projects_without_next_action", "project", project,
                "no open unblocked next action")
        if not (project.outcome or "").strip():
            add("projects_without_outcome", "project", project,
                "no outcome sentence")
    for goal in Goal.objects.filter(owner=owner, is_deleted=False) \
            .exclude(status__in=("completed", "cancelled")):
        has_project = bool(goal.project_id) or Link.objects.filter(
            owner=owner, is_deleted=False).filter(
            Q(source_type="goal", source_id=goal.id, target_type="project")
            | Q(target_type="goal", target_id=goal.id,
                source_type="project")).exists()
        has_habit = Habit.objects.filter(
            owner=owner, goal_id=goal.id, is_deleted=False).exists() or \
            Link.objects.filter(owner=owner, is_deleted=False).filter(
                Q(source_type="goal", source_id=goal.id, target_type="habit")
                | Q(target_type="goal", target_id=goal.id,
                    source_type="habit")).exists()
        if not has_project and not has_habit:
            add("goals_without_project_or_habit", "goal", goal,
                "no linked project or habit")
        strict = validate_goal_strict(owner, goal)
        if not strict["valid"]:
            add("goals_failing_strict_form", "goal", goal,
                "; ".join(strict["issues"]))
    for habit in Habit.objects.filter(
            owner=owner, is_deleted=False, status="active"):
        linked = bool(habit.goal_id) or Link.objects.filter(
            owner=owner, is_deleted=False).filter(
            Q(source_type="habit", source_id=habit.id, target_type="goal")
            | Q(target_type="habit", target_id=habit.id,
                source_type="goal")).exists()
        if not linked:
            add("habits_without_goal", "habit", habit, "no linked goal")
    for contact in Contact.objects.filter(
            owner=owner, is_deleted=False, archived_at__isnull=True):
        cadence = contact_cadence(owner, contact, today)
        if cadence["cadence_status"] == "overdue":
            add("contacts_overdue", "contact", contact,
                f"cadence overdue by {cadence['overdue_days']}d")
        elif not cadence["last_touch"]:
            add("contacts_without_recent_touch", "contact", contact,
                "never touched")
    for task in Task.objects.filter(
            owner=owner, is_deleted=False, status__in=OPEN_TASK):
        if not task.project_id and not task.goal_id:
            add("tasks_without_project_or_goal", "task", task,
                "no project or goal")
    for note in Note.objects.filter(owner=owner, is_deleted=False,
                                    archived_at__isnull=True):
        if note.para_bucket in ("inbox", "resource") and not note.project_id \
                and not note.area_id:
            add("notes_unfiled", "note", note, "no project/area (PARA)")
    counts = {key: len(rows) for key, rows in groups.items()}
    return {"groups": groups, "counts": counts,
            "total": sum(counts.values()), "date": today.isoformat(),
            "jalali": jalali_dict(today)}


# --- notes PARA / templates / auto-archive (56, 57) ------------------------------

NOTE_TEMPLATES = {
    "meeting": {"title": "جلسه", "sections": ["حاضران", "تصمیم‌ها", "اقدام‌ها"],
                "content": "## حاضران\n\n## تصمیم‌ها\n\n## اقدام‌ها\n- [ ] "},
    "book": {"title": "کتاب", "sections": ["خلاصه", "نکته‌ها", "نقل‌قول"],
             "content": "## خلاصه\n\n## نکته‌ها\n\n## نقل‌قول\n"},
    "decision": {"title": "تصمیم",
                 "sections": ["زمینه", "گزینه‌ها", "تصمیم", "پیامد"],
                 "content": "## زمینه\n\n## گزینه‌ها\n\n## تصمیم\n\n## پیامد\n"},
    "weekly_review": {"title": "بازبینی هفتگی",
                      "sections": ["بردها", "یتیم‌ها", "هفته بعد"],
                      "content": "## بردها\n\n## یتیم‌ها\n\n## هفته بعد\n"},
    "daily": {"title": "روزانه", "sections": ["امروز", "ژورنال"],
              "content": "## امروز\n\n## ژورنال\n"},
    "blank": {"title": "", "sections": [], "content": ""},
}


def auto_archive_project_notes(owner, project=None) -> int:
    """Archive notes of completed projects (PARA archive bucket)."""
    Note = _m("notes", "Note")
    Project = _m("projects", "Project")
    projects = Project.objects.filter(
        owner=owner, is_deleted=False, status="completed")
    if project is not None:
        projects = projects.filter(id=project.id)
    count = 0
    for proj in projects:
        note_ids = set(Note.objects.filter(
            owner=owner, project_id=proj.id, is_deleted=False,
            archived_at__isnull=True).values_list("id", flat=True))
        for link in Link.objects.filter(owner=owner, is_deleted=False):
            if link.source_type == "note" and link.target_type == "project" \
                    and link.target_id == proj.id:
                note_ids.add(link.source_id)
            if link.target_type == "note" and link.source_type == "project" \
                    and link.source_id == proj.id:
                note_ids.add(link.target_id)
        count += Note.objects.filter(
            id__in=note_ids, archived_at__isnull=True).update(
            archived_at=timezone.now(), para_bucket="archive")
    return count


# --- board + smart filters (15, 16, 35) -----------------------------------------

BOARD_MODULES = {
    "tasks": ("task", "status"), "task": ("task", "status"),
    "projects": ("project", "status"), "project": ("project", "status"),
    "project_nodes": ("project_node", "workflow_stage"),
    "goals": ("goal", "health"), "goal": ("goal", "health"),
    "habits": ("habit", "status"), "habit": ("habit", "status"),
    "people": ("contact", "cadence_status"),
    "contacts": ("contact", "cadence_status"),
    "contact": ("contact", "cadence_status"),
    "budgets": ("budget", "funding_status"), "budget": ("budget", "funding_status"),
    "notes": ("note", "para_bucket"), "note": ("note", "para_bucket"),
}

COLUMN_ORDERS = {
    "status": ["inbox", "todo", "in_progress", "done", "cancelled",
               "idea", "research", "planning", "testing", "completed",
               "on_hold", "active", "paused", "archived", "not_started"],
    "horizon": HORIZONS,
    "priority": ["urgent", "high", "medium", "low"],
    "health": ["on_track", "at_risk", "off_track", "done"],
    "cadence_status": ["overdue", "due_this_week", "ok", "dormant"],
    "funding_status": ["over", "near_limit", "funded", "unfunded"],
    "para_bucket": ["inbox", "project", "area", "resource", "archive"],
    "workflow_stage": ["backlog", "todo", "in_progress", "review", "done"],
    "kind": ["build", "break", "maintain"],
    "routine_stack": ["morning", "work_start", "work_end", "evening", "custom", ""],
}


def card_for(owner, entity_type, obj) -> dict:
    ref = registry.ref_of(entity_type, obj)
    card = {**ref, "module": entity_type}
    if entity_type == "task":
        info = dependency_info(owner, obj)
        card.update({
            "status": obj.status, "horizon": obj.horizon,
            "priority": obj.priority, "start_date": _iso(obj.start_date),
            "due_date": _iso(obj.due_date), "is_overdue": obj.is_overdue,
            "rollover_count": obj.rollover_count,
            "project_id": str(obj.project_id) if obj.project_id else None,
            "goal_id": str(obj.goal_id) if obj.goal_id else None,
            "milestone_id": str(obj.milestone_id) if obj.milestone_id else None,
            "board_order": obj.board_order, **info,
            "people": involvements(owner, "task", obj.id),
        })
    elif entity_type == "project":
        from modules.relations.application.rollups import project_rollup
        rollup = project_rollup(owner, obj)
        card.update({
            "status": obj.status, "priority": obj.priority,
            "outcome": obj.outcome, "target_date": _iso(obj.target_date),
            "progress_percent": rollup["progress_percent"],
            "spent": rollup["spent"], "budget": rollup["budget"],
            "currency_code": rollup["currency_code"],
            "area_id": str(obj.area_id) if obj.area_id else None,
            "people": involvements(owner, "project", obj.id),
            "rollup": rollup,
        })
    elif entity_type == "project_node":
        card.update({"workflow_stage": obj.workflow_stage,
                     "status": obj.workflow_stage,
                     "project_id": str(obj.project_id)})
    elif entity_type == "goal":
        progress = goal_progress(owner, obj)
        card.update({
            "status": obj.status, "health": goal_health(owner, obj),
            "outcome": obj.outcome, "score": progress["score"],
            "progress_percent": progress["percent"],
            "target_date": _iso(obj.target_date),
            "project_id": str(obj.project_id) if obj.project_id else None,
            "area_id": str(obj.area_id) if obj.area_id else None,
            "strict": validate_goal_strict(owner, obj),
            "people": involvements(owner, "goal", obj.id),
            "money": attached_money(owner, "goal", obj),
        })
    elif entity_type == "habit":
        card.update({"status": obj.status, **habit_payload_extra(owner, obj),
                     "area_id": str(obj.area_id) if obj.area_id else None})
    elif entity_type == "contact":
        card.update({**contact_cadence(owner, obj),
                     "status": contact_cadence(owner, obj)["cadence_status"],
                     "relationship_type": obj.relationship_type,
                     "area_id": str(obj.area_id) if obj.area_id else None,
                     "money": attached_money(owner, "contact", obj)})
    elif entity_type == "budget":
        perf = budget_performance(owner, obj)
        card.update({**perf, "status": perf["funding_status"],
                     "period_start": _iso(obj.period_start),
                     "period_end": _iso(obj.period_end),
                     "area_id": str(obj.area_id) if obj.area_id else None,
                     "goal_id": str(obj.goal_id) if obj.goal_id else None,
                     "project_id": str(obj.project_id) if obj.project_id else None})
    elif entity_type == "note":
        card.update({
            "para_bucket": obj.para_bucket, "status": obj.para_bucket,
            "template_type": obj.template_type,
            "project_id": str(obj.project_id) if obj.project_id else None,
            "area_id": str(obj.area_id) if obj.area_id else None,
            "is_pinned": obj.is_pinned, "is_archived": obj.is_archived,
        })
    card["group"] = card.get("status")
    return card


def _match_condition(card, condition) -> bool:
    if not isinstance(condition, dict):
        return True
    field = condition.get("field") or condition.get("key")
    op = condition.get("op") or condition.get("operator") or "eq"
    value = condition.get("value")
    if not field:
        return True
    actual = card.get(field)
    if field in ("search", "q"):
        needle = str(value or "").lower()
        return needle in (card.get("title") or "").lower() or \
            needle in (card.get("subtitle") or "").lower()
    if op in ("eq", "equals", "="):
        return str(actual) == str(value) if actual is not None else value is None
    if op in ("ne", "!="):
        return str(actual) != str(value)
    if op == "in":
        return str(actual) in [str(v) for v in (value or [])]
    if op == "not_in":
        return str(actual) not in [str(v) for v in (value or [])]
    if op == "contains":
        return str(value or "").lower() in str(actual or "").lower()
    if op in ("gt", "gte", "lt", "lte", "before", "after"):
        if actual is None:
            return False
        try:
            left, right = float(actual), float(value)
        except (TypeError, ValueError):
            left, right = str(actual), str(value)
        return {"gt": left > right, "after": left > right,
                "gte": left >= right, "lt": left < right,
                "before": left < right, "lte": left <= right}[op]
    if op == "is_null":
        return (actual is None) == bool(value if value is not None else True)
    if op == "truthy":
        return bool(actual) == bool(value if value is not None else True)
    return True


def matches_filter(card, filter_json) -> bool:
    """Smart-filter grammar (35):
    flat ``{field: value, field__in: [...], overdue: true, search: "x"}``
    or boolean ``{"all": [cond...], "any": [cond...], "not": cond}``
    where cond = ``{"field": ..., "op": eq|ne|in|contains|gt|gte|lt|
    lte|before|after|is_null, "value": ...}``.
    """
    if not filter_json:
        return True
    if isinstance(filter_json, str):
        try:
            filter_json = json.loads(filter_json)
        except ValueError:
            raise ValidationError("filter_json must be a JSON object")
    if not isinstance(filter_json, dict):
        raise ValidationError("filter_json must be a JSON object")
    for key, value in filter_json.items():
        if key == "all":
            if not all(_match_condition(card, c) for c in value or []):
                return False
        elif key == "any":
            if value and not any(_match_condition(card, c) for c in value):
                return False
        elif key == "not":
            if _match_condition(card, value):
                return False
        elif key in ("search", "q"):
            if not _match_condition(card, {"field": "search", "value": value}):
                return False
        elif key == "overdue":
            if bool(card.get("is_overdue")) != bool(value):
                return False
        elif key == "blocked":
            if bool(card.get("is_blocked")) != bool(value):
                return False
        elif key.endswith("__in"):
            if not _match_condition(card, {"field": key[:-4], "op": "in",
                                           "value": value}):
                return False
        elif key.endswith("__gte"):
            if not _match_condition(card, {"field": key[:-5], "op": "gte",
                                           "value": value}):
                return False
        elif key.endswith("__lte"):
            if not _match_condition(card, {"field": key[:-5], "op": "lte",
                                           "value": value}):
                return False
        elif isinstance(value, list):
            if not _match_condition(card, {"field": key, "op": "in",
                                           "value": value}):
                return False
        else:
            if not _match_condition(card, {"field": key, "value": value}):
                return False
    return True


def board(owner, module="tasks", group_by=None, filter_json=None,
          sort=None, layout="board") -> dict:
    module_key = str(module or "tasks").lower()
    if module_key == "all":
        cards = []
        for key in ("tasks", "projects", "goals", "habits", "people",
                    "budgets", "notes"):
            cards.extend(board(owner, key, group_by="status",
                               filter_json=filter_json)["cards"])
        return {"module": "all", "group_by": group_by or "module",
                "layout": layout, "cards": cards,
                "columns": _columns(cards, group_by or "module"),
                "total": len(cards)}
    if module_key not in BOARD_MODULES:
        raise ValidationError(
            f"Unknown board module {module!r}; use one of "
            f"{sorted(set(BOARD_MODULES))} or all")
    entity_type, default_group = BOARD_MODULES[module_key]
    group_by = group_by or default_group
    qs = registry.owned_queryset(owner, entity_type)
    if entity_type == "task":
        qs = qs.order_by("board_order", "due_date", "-created_at")
    cards = [card_for(owner, entity_type, obj) for obj in qs[:500]]
    cards = [c for c in cards if matches_filter(c, filter_json)]
    if sort:
        reverse = str(sort).startswith("-")
        field = str(sort).lstrip("-")
        cards.sort(key=lambda c: (c.get(field) is None, str(c.get(field))),
                   reverse=reverse)
    for card in cards:
        card["group"] = card.get(group_by)
    return {"module": module_key, "entity_type": entity_type,
            "group_by": group_by, "layout": layout, "sort": sort or "",
            "filter_json": filter_json or {}, "cards": cards,
            "columns": _columns(cards, group_by), "total": len(cards)}


def _columns(cards, group_by):
    order = COLUMN_ORDERS.get(group_by, [])
    keys = list(order)
    for card in cards:
        key = card.get(group_by)
        if key not in keys:
            keys.append(key)
    columns = []
    for key in keys:
        rows = [c for c in cards if c.get(group_by) == key]
        if key in order or rows:
            columns.append({"key": key, "label": str(key or ""),
                            "count": len(rows), "cards": rows})
    return columns


# Drag-equivalent move: which (module, group_by) pairs are writable.
MOVABLE = {
    ("task", "status"), ("task", "horizon"), ("task", "priority"),
    ("project", "status"), ("project_node", "workflow_stage"),
    ("goal", "status"), ("goal", "health"), ("habit", "status"),
    ("habit", "routine_stack"), ("note", "para_bucket"),
}


def board_move(owner, module, entity_id, group_by, value, board_order=None):
    module_key = str(module or "").lower()
    if module_key not in BOARD_MODULES:
        raise ValidationError(f"Unknown board module {module!r}")
    entity_type, default_group = BOARD_MODULES[module_key]
    group_by = group_by or default_group
    if (entity_type, group_by) not in MOVABLE:
        raise ValidationError(
            f"{module_key} cannot be moved by {group_by} "
            f"(computed/read-only column)")
    obj = registry.resolve(owner, entity_type, entity_id)
    field = group_by
    valid = COLUMN_ORDERS.get(group_by)
    if entity_type == "project" and group_by == "status":
        valid = ["idea", "research", "planning", "in_progress", "testing",
                 "completed", "on_hold", "cancelled"]
    if entity_type == "goal" and group_by == "status":
        valid = ["not_started", "in_progress", "completed", "on_hold",
                 "cancelled"]
    if entity_type == "habit" and group_by == "status":
        valid = ["active", "paused", "completed", "archived"]
        if value == "active" and enforce_habit_cap(owner, obj):
            obj.waitlisted = True
            obj.save(update_fields=["waitlisted", "updated_at"])
            raise ValidationError(
                "habit active cap reached; habit waitlisted")
    if valid and value not in valid and group_by != "workflow_stage":
        raise ValidationError(f"Invalid {group_by} value {value!r}")
    setattr(obj, field, value)
    update_fields = [field, "updated_at"]
    if entity_type == "task":
        if group_by == "status" and value == "done":
            obj.completed_at = timezone.now()
            obj.horizon = "logbook"
            update_fields += ["completed_at", "horizon"]
        if group_by == "horizon" and value in ("today", "evening") \
                and obj.status == "inbox":
            obj.status = "todo"
            update_fields.append("status")
        if board_order is not None:
            obj.board_order = int(board_order)
            update_fields.append("board_order")
    if entity_type == "note" and group_by == "para_bucket":
        obj.archived_at = timezone.now() if value == "archive" else None
        update_fields.append("archived_at")
    if entity_type == "habit" and group_by == "status" and value == "active":
        obj.waitlisted = False
        update_fields.append("waitlisted")
    if entity_type == "project" and group_by == "status" \
            and value == "completed":
        obj.save(update_fields=update_fields)
        auto_archive_project_notes(owner, obj)
        return card_for(owner, entity_type, obj)
    obj.save(update_fields=update_fields)
    return card_for(owner, entity_type, obj)


# --- week board (17) -------------------------------------------------------------

def week_board(owner, anchor=None) -> dict:
    anchor = anchor or timezone.localdate()
    days = week_days(anchor)
    start, end = days[0], days[-1]
    Task, CalendarEvent, Habit = (_m("planner", "Task"),
                                  _m("planner", "CalendarEvent"),
                                  _m("habits", "Habit"))
    Contact = _m("people", "Contact")
    start_dt = timezone.make_aware(datetime.combine(start, time.min))
    end_dt = timezone.make_aware(datetime.combine(end + timedelta(days=1),
                                                   time.min))
    tasks = list(Task.objects.filter(owner=owner, is_deleted=False).filter(
        Q(start_date__gte=start_dt, start_date__lt=end_dt)
        | Q(due_date__gte=start_dt, due_date__lt=end_dt)
        | Q(horizon__in=("today", "evening"), status__in=OPEN_TASK)))
    events = list(CalendarEvent.objects.filter(
        owner=owner, is_deleted=False, start__lt=end_dt, end__gt=start_dt))
    habits = list(Habit.objects.filter(
        owner=owner, is_deleted=False, status="active", waitlisted=False))
    records = {}
    HabitRecord = _m("habits", "HabitCompletionRecord")
    for record in HabitRecord.objects.filter(
            owner=owner, is_deleted=False, completion_date__gte=start,
            completion_date__lte=end):
        records[(record.habit_id, record.completion_date)] = record
    # Promises: open tasks waiting_on a contact.
    promise_task_ids = {}
    for link in Link.objects.filter(
            owner=owner, is_deleted=False, relation_type="waiting_on",
            source_type="task", target_type="contact"):
        promise_task_ids.setdefault(link.source_id, []).append(link.target_id)
    overdue_contacts = []
    for contact in Contact.objects.filter(
            owner=owner, is_deleted=False, archived_at__isnull=True):
        cadence = contact_cadence(owner, contact, anchor)
        if cadence["cadence_status"] in ("overdue", "due_this_week"):
            overdue_contacts.append({
                "id": str(contact.id), "type": "contact",
                "title": registry.title_of("contact", contact), **cadence})
    alerts = budget_alerts(owner, anchor)
    columns = []
    for index, day in enumerate(days):
        day_tasks = []
        for task in tasks:
            task_day = (task.start_date or task.due_date)
            task_day = task_day.date() if task_day else None
            due_day = task.due_date.date() if task.due_date else None
            in_day = task_day == day or due_day == day or (
                day == anchor and task.horizon in ("today", "evening")
                and task.status in OPEN_TASK)
            if in_day:
                card = card_for(owner, "task", task)
                card["promises"] = [
                    str(cid) for cid in promise_task_ids.get(task.id, [])]
                day_tasks.append(card)
        day_events = [{
            "id": str(e.id), "type": "event", "title": e.title,
            "event_type": e.event_type, "start": _iso(e.start),
            "end": _iso(e.end), "location": e.location,
            "contact_ids": [str(c.id) for c in e.contacts.all()],
        } for e in events if e.start.date() <= day <= e.end.date()]
        day_habits = []
        for habit in habits:
            if habit.is_due_today(day) or (habit.id, day) in records:
                record = records.get((habit.id, day))
                day_habits.append({
                    "id": str(habit.id), "type": "habit",
                    "title": habit.title, "kind": habit.kind,
                    "cue": habit.cue, "routine_stack": habit.routine_stack,
                    "status": record.status if record else "pending",
                    "is_freeze": bool(record and record.is_freeze),
                    "is_rest": bool(record and record.is_rest)
                    or day.weekday() in (habit.rest_weekdays or []),
                    "strength": habit_strength(owner, habit, today=day),
                })
        j = jalali_dict(day)
        columns.append({
            "date": day.isoformat(), "jalali": j, "jalali_label": j["label"],
            "jalali_label_fa": j["label_fa"],
            "weekday": WEEKDAY_NAMES_FA[index], "weekday_index": index,
            "is_today": day == timezone.localdate(),
            "tasks": day_tasks, "habits": day_habits, "events": day_events,
            "promises": [t for t in day_tasks if t.get("promises")],
            "budget_alerts": alerts if index == 0 else [],
            "overdue_contacts": overdue_contacts if index == 0 else [],
            "counts": {"tasks": len(day_tasks), "habits": len(day_habits),
                       "events": len(day_events)},
        })
    return {
        "week_start": start.isoformat(), "week_end": end.isoformat(),
        "anchor_date": anchor.isoformat(),
        "jalali_week_start": jalali_dict(start),
        "jalali_week_end": jalali_dict(end),
        "days": columns, "columns": columns,
        "overdue_contacts": overdue_contacts,
        "budget_alerts": alerts,
        "next_actions": [card_for(owner, "task", t)
                         for t in next_actions(owner, 20)],
        "settings": settings_dict(owner),
    }


# --- DailySummary (60) -----------------------------------------------------------

def compute_daily_summary(owner, day=None):
    day = day or timezone.localdate()
    DailySummary = _m("core", "DailySummary")
    Task, TimeEntry, HabitRecord, Transaction, Interaction = (
        _m("planner", "Task"), _m("planner", "TimeEntry"),
        _m("habits", "HabitCompletionRecord"),
        _m("finance", "Transaction"), _m("people", "Interaction"))
    start_dt = timezone.make_aware(datetime.combine(day, time.min))
    end_dt = start_dt + timedelta(days=1)
    focus = 0
    for entry in TimeEntry.objects.filter(
            owner=owner, is_deleted=False, start_time__gte=start_dt,
            start_time__lt=end_dt):
        if entry.duration:
            focus += int(entry.duration.total_seconds() // 60)
        elif entry.end_time:
            focus += int((entry.end_time - entry.start_time).total_seconds() // 60)
    habit_records = HabitRecord.objects.filter(
        owner=owner, is_deleted=False, completion_date=day)
    completions = habit_records.filter(status="completed").count()
    scheduled = habit_records.exclude(
        status="skipped").filter(is_freeze=False, is_rest=False).count()
    tx = Transaction.objects.filter(
        owner=owner, is_deleted=False, date=day, currency_code="IRR")
    spent = tx.filter(transaction_type="expense").aggregate(
        t=Sum("amount"))["t"] or Decimal("0")
    income = tx.filter(transaction_type="income").aggregate(
        t=Sum("amount"))["t"] or Decimal("0")
    people = Interaction.objects.filter(
        owner=owner, is_deleted=False, occurred_at__gte=start_dt,
        occurred_at__lt=end_dt).values("contact_id").distinct().count()
    j = jalali_dict(day)
    row, _ = DailySummary.objects.update_or_create(
        owner=owner, date=day, defaults={
            "jalali_year": j["year"], "jalali_month": j["month"],
            "jalali_day": j["day"], "jalali_label": j["label"],
            "tasks_completed": Task.objects.filter(
                owner=owner, is_deleted=False, completed_at__gte=start_dt,
                completed_at__lt=end_dt).count(),
            "tasks_created": Task.objects.filter(
                owner=owner, is_deleted=False, created_at__gte=start_dt,
                created_at__lt=end_dt).count(),
            "focus_minutes": focus,
            "habit_completions": completions,
            "habit_scheduled": scheduled,
            "habit_score": Decimal(str(round(
                completions / scheduled, 2))) if scheduled else Decimal("0"),
            "spent_irr": spent, "income_irr": income,
            "people_touched": people,
            "metrics": {"jalali_label_fa": j["label_fa"],
                        "week_start": week_start_saturday(day).isoformat()},
        })
    return row


def daily_summary_payload(row) -> dict:
    return {
        "id": str(row.id), "date": row.date.isoformat(),
        "jalali": {"year": row.jalali_year, "month": row.jalali_month,
                   "day": row.jalali_day, "label": row.jalali_label},
        "jalali_label": row.jalali_label,
        "tasks_completed": row.tasks_completed,
        "tasks_created": row.tasks_created,
        "focus_minutes": row.focus_minutes,
        "habit_completions": row.habit_completions,
        "habit_scheduled": row.habit_scheduled,
        "habit_score": float(row.habit_score),
        "spent_irr": _money(row.spent_irr),
        "income_irr": _money(row.income_irr),
        "people_touched": row.people_touched, "energy": row.energy,
        "metrics": row.metrics or {},
    }
