"""Phase 5 (62): AI agent over the relations graph, local rule-based.

Provider boundary: generation is deterministic and local (no LLM key).
An LLM provider later implements the same three operations --
``generate_day_plan``, ``generate_weekly_review``, ``execute_approval``
-- returning the same shapes; storage/API do not change. The planner
math (awake 08:00-01:00, work Sat-Wed 09:00-18:00 from settings,
deadlines, daily capacity) is reused from the phase-3 scheduler, so
the agent can never propose a block the planner itself would reject.
"""
from __future__ import annotations

from datetime import datetime, time, timedelta

from django.apps import apps
from django.db import transaction
from django.utils import timezone
from rest_framework.exceptions import ValidationError

from modules.ai.infrastructure.models import DayPlanProposal, WeeklyReview


def _m(app, name):
    return apps.get_model(app, name)


def _phase3():
    from modules.relations.application import phase3
    return phase3


def _registry():
    from modules.relations.application import registry
    return registry


def citation(entity_type, obj, *, label=None):
    """A real-entity reference the UI can link to."""
    registry = _registry()
    ref = registry.ref_of(entity_type, obj)
    ref["label"] = label or ref["title"]
    ref["url"] = f"/{entity_type}s/{obj.id}"
    return ref


# --- day plan (62) --------------------------------------------------------

def _constraints(owner, day):
    phase3 = _phase3()
    tz = phase3.scheduling_tz(owner)
    awake = phase3.windows_for_date(owner, day, "awake")
    work = phase3.windows_for_date(owner, day, "work")
    personal = phase3.windows_for_date(owner, day, "personal")
    fmt = lambda iv: [{"start": s.isoformat(), "end": e.isoformat()}
                      for s, e in iv]
    return {
        "date": day.isoformat(),
        "timezone": str(tz),
        "awake_windows": fmt(awake),      # default 08:00-01:00
        "work_windows": fmt(work),        # default Sat-Wed 09:00-18:00
        "personal_windows": fmt(personal),
        "is_work_day": bool(work),
        "capacity_minutes": phase3.capacity_for_date(owner, day),
    }


def generate_day_plan(owner, data=None) -> DayPlanProposal:
    """Propose one day: work block + task blocks + due habits + events.

    Task placement is the phase-3 greedy scheduler restricted to the
    single day (deadline order, capacity, awake-minus-work windows,
    existing blocks/events avoided). Nothing is created until accept.
    """
    data = data or {}
    phase3 = _phase3()
    tz = phase3.scheduling_tz(owner)
    day = phase3.parse_date(data.get("date"), default=None) or \
        timezone.now().astimezone(tz).date()
    constraints = _constraints(owner, day)
    capacity = phase3.day_capacity(owner, day)

    schedule = phase3.auto_schedule(owner, {
        "date": day.isoformat(), "to_date": day.isoformat(),
        "window": data.get("window") or "personal",
        "task_ids": data.get("task_ids"),
        "ignore_capacity": bool(data.get("ignore_capacity")),
    })

    items = []
    for window in constraints["work_windows"]:
        items.append({
            "id": f"work-{window['start']}", "kind": "work",
            "title": "کار", "start": window["start"], "end": window["end"],
            "fixed": True, "entity": None,
        })
    Task = _m("planner", "Task")
    for proposal in schedule["proposals"]:
        task = Task.objects.filter(
            owner=owner, id=proposal["task_id"], is_deleted=False).first()
        items.append({
            "id": f"task-{proposal['task_id']}-{proposal['start']}",
            "kind": "task", "title": proposal["title"],
            "task_id": proposal["task_id"],
            "start": proposal["start"], "end": proposal["end"],
            "minutes": proposal["minutes"],
            "due_date": task.due_date.isoformat()
            if task and task.due_date else None,
            "priority": task.priority if task else None,
            "entity": citation("task", task) if task else None,
        })
    # Fixed calendar events that day (shown, never re-created).
    day_start = datetime.combine(day, time.min, tzinfo=tz)
    CalendarEvent = _m("planner", "CalendarEvent")
    for event in CalendarEvent.objects.filter(
            owner=owner, is_deleted=False, start__lt=day_start + timedelta(days=1),
            end__gt=day_start).exclude(status="cancelled").order_by("start"):
        items.append({
            "id": f"event-{event.id}", "kind": "event", "title": event.title,
            "start": event.start.isoformat(), "end": event.end.isoformat(),
            "fixed": True, "entity": citation("event", event),
        })
    # Habits due that day (checklist items; accept creates no block
    # unless the user tweaks one in with start/end).
    Habit = _m("habits", "Habit")
    habits = [h for h in Habit.objects.for_owner(owner).filter(
        status="active") if h.is_due_today(day)
        and day.weekday() not in (h.rest_weekdays or [])]
    for habit in habits:
        items.append({
            "id": f"habit-{habit.id}", "kind": "habit",
            "title": habit.title, "start": None, "end": None,
            "reminder_time": habit.reminder_time.strftime("%H:%M")
            if habit.reminder_time else None,
            "current_streak": habit.current_streak,
            "entity": citation("habit", habit),
        })
    items.sort(key=lambda i: (i["start"] is None, i["start"] or "",
                              i["kind"], i["title"]))

    task_minutes = sum(i.get("minutes") or 0 for i in items
                       if i["kind"] == "task")
    lines = [
        f"برنامه {day.isoformat()}: "
        f"{'روز کاری (۰۹–۱۸)؛ ' if constraints['is_work_day'] else 'روز غیرکاری؛ '}"
        f"{len([i for i in items if i['kind'] == 'task'])} بلاک کاری "
        f"({task_minutes} دقیقه از ظرفیت "
        f"{constraints['capacity_minutes']} دقیقه)، "
        f"{len(habits)} عادت سررسید.",
    ]
    for item in items:
        if item["start"]:
            lines.append(
                f"- {item['start'][11:16]}–{item['end'][11:16]} "
                f"{item['title']} [{item['kind']}]")
    if schedule["unscheduled"]:
        lines.append(
            f"{len(schedule['unscheduled'])} کار در ظرفیت/پنجره امروز جا نشد.")
    plan = DayPlanProposal.objects.create(
        owner=owner, date=day, items=items,
        unscheduled=schedule["unscheduled"], constraints=constraints,
        capacity=capacity, narrative="\n".join(lines))
    return plan


def day_plan_payload(plan: DayPlanProposal) -> dict:
    timed = [{**item, "citations": [item["entity"]]
              if item.get("entity") else []}
             for item in plan.items if item.get("start")]
    return {
        "id": str(plan.id), "date": plan.date.isoformat(),
        "status": plan.status, "items": plan.items,
        "blocks": timed,
        "mode": "local_rule_based",
        "capacity_minutes": (plan.constraints or {}).get(
            "capacity_minutes"),
        "warnings": [
            f"{u.get('title')}: {u.get('reason')}"
            for u in plan.unscheduled or []],
        "unscheduled": plan.unscheduled, "constraints": plan.constraints,
        "capacity": plan.capacity, "narrative": plan.narrative,
        "provider": plan.provider, "model": plan.model,
        "created_block_ids": plan.created_block_ids,
        "decided_at": plan.decided_at.isoformat() if plan.decided_at else None,
        "created_at": plan.created_at.isoformat(),
    }


@transaction.atomic
def accept_day_plan(owner, plan: DayPlanProposal, data=None) -> dict:
    """Materialize the (optionally tweaked) proposal as TimeBlocks.

    Tweak contract: ``{items: [...]}`` replaces the item list wholesale
    (drop/move/resize/add titled blocks); items without start/end
    (habits) and fixed events are skipped; work/task/titled items with
    start/end become blocks. Conflicts are reported, not fatal --
    the user explicitly accepted this exact list.
    """
    if plan.status != DayPlanProposal.Status.PROPOSED:
        raise ValidationError(
            {"status": [f"Day plan is already {plan.status}."]})
    data = data or {}
    items = data.get("items") or data.get("blocks") or plan.items
    if not isinstance(items, list):
        raise ValidationError({"items": ["items must be a list."]})
    phase3 = _phase3()
    TimeBlock = _m("planner", "TimeBlock")
    created, skipped = [], []
    for item in items:
        if not isinstance(item, dict) or not item.get("start") \
                or not item.get("end") or item.get("kind") == "event":
            skipped.append(item.get("id") if isinstance(item, dict) else None)
            continue
        kind = item.get("kind") if item.get("kind") in (
            "task", "focus", "work", "personal", "habit", "event",
            "buffer") else "task"
        # Idempotent work block: re-accepting another proposal for the
        # same day must not stack duplicate work blocks.
        start = phase3.parse_datetime(item["start"], phase3.scheduling_tz(owner))
        end = phase3.parse_datetime(item["end"], phase3.scheduling_tz(owner))
        existing = TimeBlock.objects.filter(
            owner=owner, is_deleted=False, is_cancelled=False,
            kind=kind, start=start, end=end,
            task_id=item.get("task_id") or None).first()
        if existing is not None:
            created.append(phase3.block_payload(owner, existing))
            continue
        created.append(phase3.create_block(owner, {
            "task_id": item.get("task_id"), "title": item.get("title") or "",
            "kind": kind, "start": item["start"], "end": item["end"],
            "force": True,
        }))
    plan.items = items
    plan.status = DayPlanProposal.Status.ACCEPTED
    plan.decided_at = timezone.now()
    plan.created_block_ids = [b["id"] for b in created]
    plan.save(update_fields=["items", "status", "decided_at",
                             "created_block_ids", "updated_at"])
    from modules.relations.application.services import record_activity
    record_activity(owner, "ai_day_plan_accepted", "day_plan", plan.id,
                    title=f"Day plan {plan.date}",
                    detail=f"{len(created)} blocks created",
                    dedupe_seconds=0)
    return {**day_plan_payload(plan), "created_blocks": created,
            "created_count": len(created),
            "skipped_item_ids": skipped}


def reject_day_plan(owner, plan: DayPlanProposal) -> dict:
    if plan.status != DayPlanProposal.Status.PROPOSED:
        raise ValidationError(
            {"status": [f"Day plan is already {plan.status}."]})
    plan.status = DayPlanProposal.Status.REJECTED
    plan.decided_at = timezone.now()
    plan.save(update_fields=["status", "decided_at", "updated_at"])
    return day_plan_payload(plan)


# --- weekly review (62) ---------------------------------------------------

def _week_bounds(owner, data):
    from shared.utilities.jalali import week_start_saturday
    phase3 = _phase3()
    anchor = phase3.parse_date((data or {}).get("week_start")
                               or (data or {}).get("date"), default=None) \
        or timezone.now().astimezone(phase3.scheduling_tz(owner)).date()
    start = week_start_saturday(anchor)
    return start, start + timedelta(days=6)


def generate_weekly_review(owner, data=None) -> WeeklyReview:
    """Narrative over the Saturday-Friday week, citing real entities."""
    start, end = _week_bounds(owner, data)
    phase3 = _phase3()
    tz = phase3.scheduling_tz(owner)
    start_dt = datetime.combine(start, time.min, tzinfo=tz)
    end_dt = start_dt + timedelta(days=7)
    refs = []

    Task = _m("planner", "Task")
    done = list(Task.objects.for_owner(owner).filter(
        status="done", completed_at__gte=start_dt,
        completed_at__lt=end_dt).order_by("completed_at")[:50])
    overdue = list(Task.objects.for_owner(owner).filter(
        status__in=("inbox", "todo", "in_progress"),
        due_date__lt=timezone.now()).order_by("due_date")[:20])
    due_next = list(Task.objects.for_owner(owner).filter(
        status__in=("inbox", "todo", "in_progress"),
        due_date__gte=end_dt, due_date__lt=end_dt + timedelta(days=7)
    ).order_by("due_date")[:20])
    for task in done + overdue + due_next:
        refs.append(citation("task", task))

    TimeBlock = _m("planner", "TimeBlock")
    blocks = TimeBlock.objects.filter(
        owner=owner, is_deleted=False, is_cancelled=False,
        start__gte=start_dt, start__lt=end_dt)
    block_minutes = sum(int((b.end - b.start).total_seconds() // 60)
                        for b in blocks)
    kept_minutes = sum(int((b.end - b.start).total_seconds() // 60)
                       for b in blocks if b.is_completed)

    Habit = _m("habits", "Habit")
    Record = _m("habits", "HabitCompletionRecord")
    habit_rows = []
    for habit in Habit.objects.for_owner(owner).filter(status="active"):
        records = Record.objects.filter(
            owner=owner, habit=habit, completion_date__gte=start,
            completion_date__lte=end)
        completed = records.filter(status="completed").count()
        habit_rows.append({"habit_id": str(habit.id), "title": habit.title,
                           "completed": completed,
                           "current_streak": habit.current_streak})
        if completed or habit.current_streak:
            refs.append(citation("habit", habit))

    Goal = _m("goals", "Goal")
    goals = list(Goal.objects.for_owner(owner).filter(
        status="in_progress")[:20])
    from modules.relations.application.rollups import goal_rollup
    goal_rows = []
    for goal in goals:
        rollup = goal_rollup(owner, goal)
        goal_rows.append({"goal_id": str(goal.id), "title": goal.title,
                          "rollup": rollup})
        refs.append(citation("goal", goal))

    Project = _m("projects", "Project")
    projects = list(Project.objects.for_owner(owner).exclude(
        status__in=("completed", "archived", "cancelled"))[:20]) \
        if hasattr(Project, "status") else []
    for project in projects:
        refs.append(citation("project", project))

    Transaction = _m("finance", "Transaction")
    txns = Transaction.objects.for_owner(owner).filter(
        date__gte=start, date__lte=end)
    income = sum(t.amount for t in txns
                 if t.transaction_type == "income")
    expenses = sum(t.amount for t in txns
                   if t.transaction_type == "expense")

    lines = [f"بازبینی هفته {start.isoformat()} تا {end.isoformat()}:"]
    lines.append(f"- {len(done)} کار کامل شد"
                 + (": " + "، ".join(t.title for t in done[:8])
                    if done else "."))
    lines.append(f"- {block_minutes} دقیقه بلاک برنامه‌ریزی شد، "
                 f"{kept_minutes} دقیقه انجام‌شده علامت خورد.")
    for row in habit_rows:
        if row["completed"]:
            lines.append(f"- عادت «{row['title']}»: {row['completed']} بار "
                         f"در هفته (streak فعلی {row['current_streak']}).")
    for row in goal_rows:
        pct = (row["rollup"] or {}).get("progress_percent")
        if pct is not None:
            lines.append(f"- هدف «{row['title']}»: پیشرفت {pct}٪.")
    if overdue:
        lines.append(f"- {len(overdue)} کار عقب‌افتاده مانده: "
                     + "، ".join(t.title for t in overdue[:8]) + ".")
    if due_next:
        lines.append("- مهلت‌های هفته بعد: "
                     + "، ".join(t.title for t in due_next[:8]) + ".")
    lines.append(f"- مالی هفته: درآمد {income}، خرج {expenses} "
                 f"(واحد ثبت‌شده تراکنش‌ها).")

    review = WeeklyReview.objects.create(
        owner=owner, week_start=start, week_end=end,
        narrative="\n".join(lines),
        data={
            "tasks_done": [{"id": str(t.id), "title": t.title}
                           for t in done],
            "tasks_done_count": len(done),
            "overdue": [{"id": str(t.id), "title": t.title,
                         "due_date": t.due_date.isoformat()
                         if t.due_date else None} for t in overdue],
            "due_next_week": [{"id": str(t.id), "title": t.title}
                              for t in due_next],
            "block_minutes": block_minutes, "kept_minutes": kept_minutes,
            "habits": habit_rows, "goals": goal_rows,
            "income": str(income), "expenses": str(expenses),
        },
        entity_refs=refs)
    return review


def weekly_review_payload(review: WeeklyReview) -> dict:
    return {
        "id": str(review.id), "week_start": review.week_start.isoformat(),
        "week_end": review.week_end.isoformat(),
        "mode": "local_rule_based",
        "narrative": review.narrative, "data": review.data,
        "sections": [{"title": "بازبینی هفته", "body": review.narrative,
                      "citations": review.entity_refs}],
        "tasks_done": (review.data or {}).get("tasks_done_count"),
        "spent_irr": (review.data or {}).get("expenses"),
        "entity_refs": review.entity_refs, "citations": review.entity_refs,
        "provider": review.provider, "model": review.model,
        "created_at": review.created_at.isoformat(),
    }


# --- approval executor (62) ----------------------------------------------
# Supported action_type -> payload contract. Anything else is rejected
# at approve time with a clear error; the approval stays pending so it
# can still be rejected. Execution is owner-scoped throughout.

def _parse_dt(owner, value, field):
    phase3 = _phase3()
    parsed = phase3.parse_datetime(value, phase3.scheduling_tz(owner))
    if parsed is None:
        raise ValidationError({field: [f"{field} is required (ISO datetime)."]})
    return parsed


def _exec_create_task(owner, payload):
    title = str(payload.get("title") or "").strip()
    if not title:
        raise ValidationError({"payload.title": ["title is required."]})
    Task = _m("planner", "Task")
    task = Task.objects.create(
        owner=owner, title=title[:500],
        description=str(payload.get("description") or ""),
        status=payload.get("status") or "todo",
        priority=payload.get("priority") or "medium",
        due_date=_parse_dt(owner, payload["due_date"], "due_date")
        if payload.get("due_date") else None,
        estimated_duration=timedelta(
            minutes=int(payload["estimated_minutes"]))
        if payload.get("estimated_minutes") else None,
        project_id=payload.get("project_id") or None,
        goal_id=payload.get("goal_id") or None)
    return {"created": [citation("task", task)]}


def _exec_create_block(owner, payload):
    phase3 = _phase3()
    block = phase3.create_block(owner, {
        "task_id": payload.get("task_id"),
        "title": payload.get("title") or "",
        "kind": payload.get("kind") or "task",
        "start": payload.get("start"), "end": payload.get("end"),
        "force": bool(payload.get("force", True)),
    })
    return {"created_block": block}


def _exec_create_note(owner, payload):
    title = str(payload.get("title") or "").strip()
    content = str(payload.get("content") or payload.get("body") or "")
    if not title and not content:
        raise ValidationError(
            {"payload.title": ["title or content is required."]})
    Note = _m("notes", "Note")
    note = Note.objects.create(owner=owner, title=title[:500],
                               content=content)
    return {"created": [citation("note", note)]}


def _exec_create_link(owner, payload):
    from modules.relations.application.services import create_link
    link, _created = create_link(
        owner,
        payload.get("source_type"), payload.get("source_id"),
        payload.get("target_type"), payload.get("target_id"),
        payload.get("relation_type") or "related",
        role=payload.get("role") or "")
    return {"created_link_id": str(link.id),
            "source": {"type": link.source_type,
                       "id": str(link.source_id)},
            "target": {"type": link.target_type,
                       "id": str(link.target_id)},
            "relation_type": link.relation_type}


def _exec_complete_task(owner, payload):
    registry = _registry()
    task = registry.resolve(owner, "task",
                            payload.get("task_id") or payload.get("id"))
    if task.status != "done":
        task.complete()
    return {"completed": [citation("task", task)]}


def _exec_create_event(owner, payload):
    title = str(payload.get("title") or "").strip()
    if not title:
        raise ValidationError({"payload.title": ["title is required."]})
    CalendarEvent = _m("planner", "CalendarEvent")
    event = CalendarEvent.objects.create(
        owner=owner, title=title[:500],
        description=str(payload.get("description") or ""),
        event_type=payload.get("event_type") or "personal",
        start=_parse_dt(owner, payload.get("start"), "start"),
        end=_parse_dt(owner, payload.get("end"), "end"),
        location=str(payload.get("location") or ""),
        task_id=payload.get("task_id") or None,
        source="ai_approval")
    return {"created": [citation("event", event)]}


EXECUTORS = {
    "create_task": _exec_create_task,
    "create_block": _exec_create_block,
    "create_time_block": _exec_create_block,
    "schedule_block": _exec_create_block,
    "create_note": _exec_create_note,
    "create_link": _exec_create_link,
    "link_entities": _exec_create_link,
    "complete_task": _exec_complete_task,
    "create_event": _exec_create_event,
    "create_calendar_event": _exec_create_event,
}


def execute_approval(approval) -> dict:
    """Run an approved action for real; raise ValidationError if it
    cannot run (unknown type / bad payload / foreign entity)."""
    executor = EXECUTORS.get(str(approval.action_type or "").strip())
    if executor is None:
        raise ValidationError({"action_type": [
            f"No executor for action_type {approval.action_type!r}; "
            f"supported: {sorted(EXECUTORS)}."]})
    result = executor(approval.owner, approval.payload or {})
    from modules.relations.application.services import record_activity
    record_activity(approval.owner, "ai_approval_executed", "ai_approval",
                    approval.id, title=approval.title,
                    detail=approval.action_type, dedupe_seconds=0)
    return result
