"""Computed cross-module rollups (feature 8) + project aggregate (38).

Decision (documented for the frontend): rollups are computed in the ORM
on read, never stored counters. They are exposed both embedded as a
``rollup`` object in project/goal/habit/contact payloads and via
dedicated endpoints (area rollup, project overview). Money is returned
as decimal strings; percents are 0-100 numbers.
"""
from __future__ import annotations

from datetime import date, timedelta
from decimal import Decimal

from django.apps import apps
from django.db.models import Count as models_count, Max, Min, Sum

from modules.relations.application import registry
from modules.relations.infrastructure.models import Link


def _model(app, name):
    return apps.get_model(app, name)


def _pct(done, total):
    return round(100.0 * done / total, 2) if total else 0.0


def _money(value) -> str:
    return str(Decimal(value or 0).quantize(Decimal("0.01")))


def _linked_ids(owner, entity_type, entity_id, relation_types=None,
                target_types=None, direction="both"):
    """Ids of entities linked to the given one (either direction)."""
    qs = Link.objects.filter(owner=owner, is_deleted=False)
    if relation_types:
        qs = qs.filter(relation_type__in=relation_types)
    found = []  # (type, id)
    if direction in ("both", "outgoing"):
        for link in qs.filter(source_type=entity_type, source_id=entity_id):
            if not target_types or link.target_type in target_types:
                found.append((link.target_type, link.target_id))
    if direction in ("both", "incoming"):
        for link in qs.filter(target_type=entity_type, target_id=entity_id):
            if not target_types or link.source_type in target_types:
                found.append((link.source_type, link.source_id))
    # de-dupe, keep order
    seen, out = set(), []
    for item in found:
        if item not in seen:
            seen.add(item)
            out.append(item)
    return out


def project_money(owner, project):
    """Spent = expense transactions linked via funds (either direction)
    or via transaction.reference to the project."""
    Transaction = _model("finance", "Transaction")
    txn_ids = [i for t, i in _linked_ids(
        owner, "project", project.id, relation_types=["funds", "related"],
        target_types=["transaction"])]
    qs = Transaction.objects.filter(owner=owner, is_deleted=False).filter(
        id__in=txn_ids
    ) | Transaction.objects.filter(
        owner=owner, is_deleted=False, project_id=project.id,
    ) | Transaction.objects.filter(
        owner=owner, is_deleted=False,
        reference_type__in=["project", "projects.Project"],
        reference_id=project.id,
    )
    expenses = qs.filter(transaction_type="expense")
    spent = expenses.aggregate(total=Sum("amount"))["total"] or Decimal("0")
    income = qs.filter(transaction_type="income").aggregate(
        total=Sum("amount"))["total"] or Decimal("0")
    return spent, income, list(qs.order_by("-date", "-created_at"))


def project_rollup(owner, project) -> dict:
    Task = _model("planner", "Task")
    TimeEntry = _model("planner", "TimeEntry")
    tasks = Task.objects.filter(owner=owner, project_id=project.id, is_deleted=False)
    # Tasks linked belongs_to/related/serves also count.
    linked_task_ids = [i for t, i in _linked_ids(
        owner, "project", project.id, target_types=["task"])]
    if linked_task_ids:
        tasks = (tasks | Task.objects.filter(
            owner=owner, id__in=linked_task_ids, is_deleted=False)).distinct()
    tasks_total = tasks.count()
    tasks_done = tasks.filter(status="done").count()
    tasks_in_progress = tasks.filter(status="in_progress").count()
    nodes = project.nodes.filter(is_deleted=False)
    nodes_total = nodes.count()
    nodes_done = nodes.filter(workflow_stage__in=["done", "completed"]).count()
    milestones = project.milestones.filter(is_deleted=False)
    milestones_total = milestones.count()
    milestones_done = milestones.filter(status="completed").count()
    combined_total = tasks_total + nodes_total + milestones_total
    combined_done = tasks_done + nodes_done + milestones_done
    duration = TimeEntry.objects.filter(
        owner=owner, task__in=tasks, is_deleted=False
    ).aggregate(total=Sum("duration"))["total"] or timedelta(0)
    spent, income, _ = project_money(owner, project)
    next_task_due = tasks.exclude(status__in=["done", "cancelled"]).filter(
        due_date__isnull=False).aggregate(v=Min("due_date"))["v"]
    next_milestone_due = milestones.exclude(
        status__in=["completed", "cancelled"]).filter(
        due_date__isnull=False).aggregate(v=Min("due_date"))["v"]
    candidates = [d for d in (next_task_due, next_milestone_due,
                              project.target_date) if d]
    next_deadline = min(candidates) if candidates else None
    return {
        "progress_percent": _pct(combined_done, combined_total),
        "task_percent": _pct(tasks_done, tasks_total),
        "node_percent": _pct(nodes_done, nodes_total),
        "milestone_percent": _pct(milestones_done, milestones_total),
        "tasks_total": tasks_total,
        "tasks_done": tasks_done,
        "tasks_in_progress": tasks_in_progress,
        "nodes_total": nodes_total,
        "nodes_done": nodes_done,
        "milestones_total": milestones_total,
        "milestones_done": milestones_done,
        "hours_logged": round(duration.total_seconds() / 3600, 2),
        "time_minutes": int(duration.total_seconds() // 60),
        "spent": _money(spent),
        "spent_amount": _money(spent),
        "income": _money(income),
        "budget": _money(project.budget) if project.budget is not None else None,
        "budget_amount": _money(project.budget) if project.budget is not None else None,
        "currency": project.budget_currency or "IRR",
        "currency_code": project.budget_currency or "IRR",
        "next_deadline": next_deadline.isoformat() if next_deadline else None,
        "linked_count": len(_linked_ids(owner, "project", project.id)),
        "outcome": getattr(project, "outcome", "") or "",
    }


def goal_rollup(owner, goal) -> dict:
    """Weighted KR progress with partial credit (weight was unused)."""
    krs = list(goal.key_results.filter(is_deleted=False))
    weighted = Decimal("0")
    total_weight = 0
    completed = 0
    from modules.relations.application.phase2 import kr_computed_current
    for kr in krs:
        weight = max(1, kr.weight or 1)
        total_weight += weight
        current = kr_computed_current(owner, kr)
        if kr.key_result_type == "boolean":
            fraction = Decimal("1") if current > 0 else Decimal("0")
        elif kr.target_value == kr.initial_value:
            fraction = Decimal("1") if current >= kr.target_value else Decimal("0")
        else:
            fraction = (current - kr.initial_value) / (
                kr.target_value - kr.initial_value)
            fraction = max(Decimal("0"), min(Decimal("1"), fraction))
        weighted += fraction * weight
        if fraction >= 1:
            completed += 1
    percent = float(weighted / total_weight * 100) if total_weight else 0.0
    Task = _model("planner", "Task")
    tasks = Task.objects.filter(owner=owner, goal_id=goal.id, is_deleted=False)
    linked_habits = [i for t, i in _linked_ids(
        owner, "goal", goal.id, target_types=["habit"])]
    adherence = None
    if linked_habits:
        Habit = _model("habits", "Habit")
        values = [habit_rollup(owner, h)["habit_adherence_percent"]
                  for h in Habit.objects.filter(
                      owner=owner, id__in=linked_habits, is_deleted=False)]
        adherence = round(sum(values) / len(values), 2) if values else None
    return {
        "progress_percent": round(percent, 2),
        "kr_percent": round(percent, 2),
        "key_results_total": len(krs),
        "key_results_completed": completed,
        "tasks_total": tasks.count(),
        "tasks_done": tasks.filter(status="done").count(),
        "habit_adherence_percent": adherence,
        "next_deadline": goal.target_date.isoformat() if goal.target_date else None,
        "linked_count": len(_linked_ids(owner, "goal", goal.id)),
        "score": round(percent / 100, 4),
        "outcome": getattr(goal, "outcome", "") or "",
    }


def habit_rollup(owner, habit, days: int = 30) -> dict:
    """Adherence = completed / scheduled records in the last ``days``."""
    since = date.today() - timedelta(days=days - 1)
    records = habit.completion_records.filter(
        is_deleted=False, completion_date__gte=since)
    scheduled = records.exclude(status="skipped").count()
    completed = records.filter(status="completed").count()
    if scheduled == 0:
        # Fall back to denormalized counters when no records exist yet.
        scheduled = habit.total_scheduled or 0
        completed = habit.total_completions or 0
    from modules.relations.application.phase2 import habit_strength, habit_xp
    strength = habit_strength(owner, habit)
    return {
        "strength": strength, "strength_score": strength,
        **habit_xp(owner, habit),
        "habit_adherence_percent": _pct(completed, scheduled),
        "adherence_percent": _pct(completed, scheduled),
        "completions_30d": completed,
        "scheduled_30d": scheduled,
        "current_streak": habit.current_streak,
        "longest_streak": habit.longest_streak,
        "linked_count": len(_linked_ids(owner, "habit", habit.id)),
    }


def contact_rollup(owner, contact) -> dict:
    Interaction = _model("people", "Interaction")
    Task = _model("planner", "Task")
    last = Interaction.objects.filter(
        owner=owner, contact=contact, is_deleted=False
    ).aggregate(v=Max("occurred_at"))["v"]
    # Open promises: open tasks waiting_on this contact (either direction).
    promise_task_ids = [i for t, i in _linked_ids(
        owner, "contact", contact.id, relation_types=["waiting_on"],
        target_types=["task"])]
    open_promises = Task.objects.filter(
        owner=owner, id__in=promise_task_ids, is_deleted=False
    ).exclude(status__in=["done", "cancelled"]).count()
    involved_task_ids = [i for t, i in _linked_ids(
        owner, "contact", contact.id, relation_types=["involves", "related"],
        target_types=["task"])]
    from modules.relations.application.phase2 import contact_cadence
    cadence = contact_cadence(owner, contact)
    return {
        **cadence,
        "last_contact_at": last.isoformat() if last else None,
        "last_interaction_at": last.isoformat() if last else None,
        "open_promises": open_promises,
        "tasks_total": len(set(promise_task_ids + involved_task_ids)),
        "linked_count": len(_linked_ids(owner, "contact", contact.id)),
    }


def rollup_for(owner, entity_type, obj) -> dict:
    entity_type = registry.normalize_type(entity_type)
    if entity_type == "project":
        return project_rollup(owner, obj)
    if entity_type == "goal":
        return goal_rollup(owner, obj)
    if entity_type == "habit":
        return habit_rollup(owner, obj)
    if entity_type == "contact":
        return contact_rollup(owner, obj)
    return {"linked_count": len(_linked_ids(owner, entity_type, obj.id))}


def area_entities(owner, area) -> dict:
    """Grouped entity refs belonging to an area."""
    grouped = {}
    for entity_type, (app, model_name, *_rest) in registry.ENTITY_TYPES.items():
        model = _model(app, model_name)
        if not any(f.name == "area" for f in model._meta.fields):
            continue
        rows = model.objects.filter(owner=owner, area=area, is_deleted=False)
        grouped[entity_type] = [registry.ref_of(entity_type, obj) for obj in rows]
    return grouped


def area_rollup(owner, area) -> dict:
    grouped = area_entities(owner, area)
    counts = {t: len(rows) for t, rows in grouped.items()}
    Task = _model("planner", "Task")
    Project = _model("projects", "Project")
    Goal = _model("goals", "Goal")
    project_ids = list(Project.objects.filter(
        owner=owner, area=area, is_deleted=False).values_list("id", flat=True))
    goal_ids = list(Goal.objects.filter(
        owner=owner, area=area, is_deleted=False).values_list("id", flat=True))
    tasks = Task.objects.filter(owner=owner, is_deleted=False).filter(
        project_id__in=project_ids) | Task.objects.filter(
        owner=owner, is_deleted=False, goal_id__in=goal_ids) | \
        Task.objects.filter(owner=owner, is_deleted=False, area=area)
    tasks = tasks.distinct()
    spent = Decimal("0")
    for project in Project.objects.filter(id__in=project_ids):
        spent += project_money(owner, project)[0]
    next_deadline = tasks.exclude(status__in=["done", "cancelled"]).filter(
        due_date__isnull=False).aggregate(v=Min("due_date"))["v"]
    return {
        "area": {"id": str(area.id), "name": area.name, "color": area.color,
                 "icon": area.icon, "sort_order": area.sort_order,
                 "archived": area.archived,
                 "description": area.description,
                 "created_at": (area.created_at.isoformat()
                                if area.created_at else None)},
        "counts": counts,
        "entities": grouped,
        "rollup": {
            "tasks_total": tasks.count(),
            "tasks_done": tasks.filter(status="done").count(),
            "tasks_in_progress": tasks.filter(status="in_progress").count(),
            "progress_percent": _pct(
                tasks.filter(status="done").count(), tasks.count()),
            "spent": _money(spent),
            "spent_amount": _money(spent),
            "currency": "IRR",
            "currency_code": "IRR",
            "next_deadline": next_deadline.isoformat() if next_deadline else None,
        },
    }


def tag_entities(owner, tag) -> dict:
    grouped = {}
    for entity_type, (app, model_name, *_rest) in registry.ENTITY_TYPES.items():
        model = _model(app, model_name)
        tag_field = next(
            (f for f in model._meta.many_to_many
             if f.name == "tags" and f.related_model._meta.label == "core.Tag"),
            None,
        )
        if tag_field is None:
            continue
        rows = model.objects.filter(owner=owner, tags=tag, is_deleted=False)
        grouped[entity_type] = [registry.ref_of(entity_type, obj) for obj in rows]
    return grouped


def category_entities(owner, category) -> dict:
    grouped = {}
    for entity_type, (app, model_name, *_rest) in registry.ENTITY_TYPES.items():
        model = _model(app, model_name)
        field = next(
            (f for f in model._meta.fields
             if f.name == "category" and f.is_relation
             and f.related_model._meta.label == "core.Category"),
            None,
        )
        if field is None:
            continue
        rows = model.objects.filter(owner=owner, category=category,
                                    is_deleted=False)
        grouped[entity_type] = [registry.ref_of(entity_type, obj) for obj in rows]
    return grouped


def _overview_item(entity_type, obj, **extra):
    item = registry.ref_of(entity_type, obj)
    item.update(extra)
    return item


def project_overview(owner, project) -> dict:
    """Feature 38: the full project page aggregate."""
    Task = _model("planner", "Task")
    Goal = _model("goals", "Goal")
    Note = _model("notes", "Note")
    Contact = _model("people", "Contact")
    Attachment = _model("attachments", "Attachment")

    task_ids = set(Task.objects.filter(
        owner=owner, project_id=project.id, is_deleted=False
    ).values_list("id", flat=True))
    task_ids |= {i for t, i in _linked_ids(owner, "project", project.id,
                                           target_types=["task"])}
    tasks = Task.objects.filter(owner=owner, id__in=task_ids, is_deleted=False)

    goal_ids = set(Goal.objects.filter(
        owner=owner, project_id=project.id, is_deleted=False
    ).values_list("id", flat=True))
    goal_ids |= {i for t, i in _linked_ids(owner, "project", project.id,
                                           target_types=["goal"])}
    # Goals of the project's tasks count too (multi-hop).
    goal_ids |= set(tasks.exclude(goal_id__isnull=True).values_list(
        "goal_id", flat=True))
    goals = Goal.objects.filter(owner=owner, id__in=goal_ids, is_deleted=False)

    contact_ids = {i for t, i in _linked_ids(owner, "project", project.id,
                                             target_types=["contact"])}
    for task in tasks:
        contact_ids |= {i for t, i in _linked_ids(
            owner, "task", task.id, target_types=["contact"])}
    # Calendar-event contacts of project tasks are people too; keep simple.
    contacts = Contact.objects.filter(owner=owner, id__in=contact_ids,
                                      is_deleted=False)

    note_ids = {i for t, i in _linked_ids(owner, "project", project.id,
                                          target_types=["note"])}
    note_ids |= set(Note.objects.filter(
        owner=owner, project_id=project.id, is_deleted=False
    ).values_list("id", flat=True))
    for task in tasks:
        note_ids |= {i for t, i in _linked_ids(
            owner, "task", task.id, target_types=["note"])}
    notes = Note.objects.filter(owner=owner, id__in=note_ids, is_deleted=False)

    spent, income, transactions = project_money(owner, project)
    attachments = Attachment.objects.filter(
        owner=owner, entity_type="project", entity_id=project.id,
        is_deleted=False)
    rollup = project_rollup(owner, project)
    return {
        "project": registry.ref_of("project", project),
        "tasks": [_overview_item(
            "task", t, status=t.status,
            due_date=t.due_date.isoformat() if t.due_date else None)
            for t in tasks],
        "goals": [_overview_item("goal", g, status=g.status) for g in goals],
        "people": [_overview_item("contact", c) for c in contacts],
        "contacts": [_overview_item("contact", c) for c in contacts],
        "notes": [_overview_item("note", n) for n in notes],
        "money": {
            "spent": _money(spent), "spent_amount": _money(spent),
            "income": _money(income),
            "budget": _money(project.budget) if project.budget is not None else None,
            "budget_amount": _money(project.budget) if project.budget is not None else None,
            "currency": project.budget_currency or "IRR",
            "currency_code": project.budget_currency or "IRR",
            "transactions": [_overview_item(
                "transaction", tx, amount=_money(tx.amount),
                currency_code=tx.currency_code, status=tx.transaction_type,
                date=tx.date.isoformat() if tx.date else None)
                for tx in transactions],
        },
        "attachments": [{
            "id": str(a.id), "name": a.filename, "filename": a.filename,
            "url": f"/api/v1/attachments/{a.id}/download/",
            "file": f"/api/v1/attachments/{a.id}/download/",
            "download_url": f"/api/v1/attachments/{a.id}/download/",
            "size": a.size, "size_bytes": a.size,
            "mime_type": a.content_type, "content_type": a.content_type,
            "checksum": a.checksum_sha256,
            "checksum_sha256": a.checksum_sha256,
            "description": a.description,
            "entity_type": a.entity_type,
            "entity_id": str(a.entity_id) if a.entity_id else None,
            "created_at": a.created_at.isoformat() if a.created_at else None,
        } for a in attachments],
        "rollup": rollup,
    }


# --- Area detail + Project hub aggregates ----------------------------------
# Plural keys the frontend uses for area-detail sections.
_AREA_SECTIONS = [
    ("projects", "project"), ("goals", "goal"), ("tasks", "task"),
    ("events", "event"), ("habits", "habit"), ("notes", "note"),
    ("contacts", "contact"), ("accounts", "account"),
    ("transactions", "transaction"), ("budgets", "budget"),
    ("envelopes", "envelope"), ("finance_categories", "finance_category"),
    ("boards", "board"),
]


def _recent_refs(owner, area, entity_type, limit=10):
    model = _model(*registry.ENTITY_TYPES[entity_type][:2])
    if not any(f.name == "area" for f in model._meta.fields):
        return 0, []
    qs = model.objects.filter(owner=owner, area=area, is_deleted=False)
    count = qs.count()
    rows = list(qs.order_by("-created_at")[:limit])
    items = []
    for obj in rows:
        item = registry.ref_of(entity_type, obj)
        for field in ("status", "priority", "horizon", "event_type",
                      "transaction_type", "kind", "period", "currency_code"):
            value = getattr(obj, field, None)
            if value not in (None, ""):
                item[field] = str(getattr(value, "value", value))
        for field in ("amount", "target_amount", "current_balance"):
            value = getattr(obj, field, None)
            if value is not None:
                item[field] = _money(value)
        for field in ("start", "end", "due_date", "date", "period_start",
                      "period_end", "created_at", "updated_at"):
            value = getattr(obj, field, None)
            if value is not None and hasattr(value, "isoformat"):
                item[field] = value.isoformat()
        items.append(item)
    return count, items


def area_finance(owner, area) -> dict:
    """Rial finance totals for an area.

    A transaction belongs to the area when its own ``area`` is the area,
    or (legacy rows without a direct area) its project/goal is in the
    area. Only IRR rows feed the totals; other currencies are counted
    separately so Rial figures are never silently mixed.
    """
    from django.db.models import Q
    Transaction = _model("finance", "Transaction")
    Budget = _model("finance", "Budget")
    Envelope = _model("finance", "Envelope")
    EnvelopeEntry = _model("finance", "EnvelopeEntry")
    txns = Transaction.objects.filter(owner=owner, is_deleted=False).filter(
        Q(area=area) | Q(project__area=area) | Q(goal__area=area)
    ).distinct()
    irr = txns.filter(currency_code="IRR")
    income = irr.filter(transaction_type="income").aggregate(
        total=Sum("amount"))["total"] or Decimal("0")
    expense = irr.filter(transaction_type="expense").aggregate(
        total=Sum("amount"))["total"] or Decimal("0")
    budgets = Budget.objects.filter(
        owner=owner, area=area, is_deleted=False, is_active=True)
    budget_total = budgets.filter(currency_code="IRR").aggregate(
        total=Sum("amount"))["total"] or Decimal("0")
    envelopes = Envelope.objects.filter(
        owner=owner, area=area, is_deleted=False, is_active=True)
    envelope_target = envelopes.filter(currency_code="IRR").aggregate(
        total=Sum("target_amount"))["total"] or Decimal("0")
    envelope_balance = EnvelopeEntry.objects.filter(
        owner=owner, envelope__in=envelopes.filter(currency_code="IRR"),
        is_deleted=False).aggregate(total=Sum("amount"))["total"] \
        or Decimal("0")
    return {
        "currency": "IRR", "currency_code": "IRR",
        "income": _money(income), "expense": _money(expense),
        "expenses": _money(expense), "net": _money(income - expense),
        "transactions_count": txns.count(),
        "non_irr_transactions_count": txns.exclude(
            currency_code="IRR").count(),
        "budgets_count": budgets.count(),
        "budget_total": _money(budget_total),
        "envelopes_count": envelopes.count(),
        "envelope_target_total": _money(envelope_target),
        "envelope_balance_total": _money(envelope_balance),
        "recent_transactions": [
            _overview_item(
                "transaction", tx, amount=_money(tx.amount),
                currency_code=tx.currency_code, status=tx.transaction_type,
                transaction_type=tx.transaction_type,
                date=tx.date.isoformat() if tx.date else None,
                project_id=str(tx.project_id) if tx.project_id else None)
            for tx in txns.order_by("-date", "-created_at")[:10]
        ],
    }


def area_detail(owner, area) -> dict:
    """Area detail page: counts + recent items per type + finance.

    Superset of ``area_rollup`` (kept for backward compatibility):
    ``counts`` uses plural section keys, ``recent`` maps each section
    to up to 10 newest refs, ``finance`` carries Rial totals.
    """
    base = area_rollup(owner, area)
    counts, recent = {}, {}
    for section, entity_type in _AREA_SECTIONS:
        count, items = _recent_refs(owner, area, entity_type)
        counts[section] = count
        recent[section] = items
    finance = area_finance(owner, area)
    # Tasks in the area via project/goal (no direct area) still matter
    # for the header progress; base rollup already computes those.
    return {
        **base,
        # Both spellings: singular (legacy rollup) + plural sections.
        "counts": {**base["counts"], **counts},
        "counts_by_type": base["counts"],
        "recent": recent,
        "finance": finance,
        "dashboard": area_dashboard(owner, area),
        "rollup": {
            **base["rollup"],
            "income": finance["income"],
            "expense": finance["expense"],
            "net": finance["net"],
            "budget_total": finance["budget_total"],
            "envelope_balance_total": finance["envelope_balance_total"],
        },
    }


def project_hub(owner, project) -> dict:
    """Project hub page aggregate (superset of project_overview).

    Adds: budget vs actual (income/expense/net + remaining/utilisation),
    task counts by status, milestone list + counts, and explicit
    ``counts`` for linked goals/people/notes/attachments/transactions.
    Money is decimal strings; currency is the project's budget currency
    (IRR unless set otherwise) and only same-currency transactions feed
    the totals.
    """
    overview = project_overview(owner, project)
    Task = _model("planner", "Task")
    task_ids = [t["id"] for t in overview["tasks"]]
    tasks = Task.objects.filter(owner=owner, id__in=task_ids,
                                is_deleted=False)
    by_status = {}
    for row in tasks.values("status").annotate(n=models_count("id")):
        by_status[row["status"]] = row["n"]
    for status_name in ("inbox", "todo", "in_progress", "done", "cancelled"):
        by_status.setdefault(status_name, 0)

    spent, income, transactions = project_money(owner, project)
    currency = project.budget_currency or "IRR"
    same = [tx for tx in transactions if tx.currency_code == currency]
    spent_same = sum((tx.amount for tx in same
                      if tx.transaction_type == "expense"), Decimal("0"))
    income_same = sum((tx.amount for tx in same
                       if tx.transaction_type == "income"), Decimal("0"))
    budget = project.budget
    milestones = list(project.milestones.filter(
        is_deleted=False).order_by("due_date", "created_at"))
    milestone_items = [{
        "id": str(m.id), "title": m.title, "status": m.status,
        "due_date": m.due_date.isoformat() if m.due_date else None,
        "completed_at": (m.completed_at.isoformat()
                         if m.completed_at else None),
        "is_overdue": bool(m.is_overdue),
    } for m in milestones]
    money = {
        **overview["money"],
        "budget": _money(budget) if budget is not None else None,
        "budget_amount": _money(budget) if budget is not None else None,
        "income": _money(income_same),
        "expense": _money(spent_same),
        "expenses": _money(spent_same),
        "spent": _money(spent_same),
        "spent_amount": _money(spent_same),
        "net": _money(income_same - spent_same),
        "remaining": (_money(budget - spent_same)
                      if budget is not None else None),
        "budget_remaining": (_money(budget - spent_same)
                             if budget is not None else None),
        "budget_utilization_percent": (
            round(float(spent_same / budget * 100), 2)
            if budget else None),
        "currency": currency, "currency_code": currency,
        "transactions_count": len(transactions),
        "non_budget_currency_transactions_count":
            len(transactions) - len(same),
    }
    counts = {
        "tasks": len(overview["tasks"]),
        "tasks_by_status": by_status,
        "goals": len(overview["goals"]),
        "people": len(overview["people"]),
        "contacts": len(overview["contacts"]),
        "notes": len(overview["notes"]),
        "attachments": len(overview["attachments"]),
        "transactions": len(transactions),
        "milestones": len(milestone_items),
        "milestones_done": sum(
            1 for m in milestone_items if m["status"] == "completed"),
    }
    return {
        **overview,
        "project": {
            **overview["project"],
            "name": project.name, "status": project.status,
            "priority": project.priority,
            "area_id": str(project.area_id) if project.area_id else None,
            "area_name": project.area.name if project.area_id else None,
            "area_color": project.area.color if project.area_id else None,
            "budget": money["budget"], "currency_code": currency,
            "start_date": (project.start_date.isoformat()
                           if project.start_date else None),
            "target_date": (project.target_date.isoformat()
                            if project.target_date else None),
        },
        "money": money,
        "finance": money,
        "tasks_by_status": by_status,
        "milestones": milestone_items,
        "counts": counts,
    }

# --- Area room dashboard ----------------------------------------------------
# Rich aggregate for the Area detail page: pulse score with explained
# components, attention list, KPIs, chart series (12 Saturday weeks,
# 6 Jalali months) and enriched section rows. Computed on read from
# real rows only; nothing is seeded or stored.

def _aware(dt):
    from django.utils import timezone as dj_tz
    if dt is None:
        return None
    return dt if dj_tz.is_aware(dt) else dj_tz.make_aware(dt)


def area_dashboard(owner, area) -> dict:
    from django.db.models import Q
    from django.utils import timezone as dj_tz
    from shared.utilities.jalali import (
        from_jalali, jalali_month_length, to_jalali, week_start_saturday,
    )

    now = dj_tz.now()
    today = dj_tz.localdate()
    Project = _model("projects", "Project")
    Goal = _model("goals", "Goal")
    KeyResult = _model("goals", "KeyResult")
    Task = _model("planner", "Task")
    CalendarEvent = _model("planner", "CalendarEvent")
    Habit = _model("habits", "Habit")
    HabitRecord = _model("habits", "HabitCompletionRecord")
    Note = _model("notes", "Note")
    Contact = _model("people", "Contact")
    Transaction = _model("finance", "Transaction")
    Budget = _model("finance", "Budget")
    Envelope = _model("finance", "Envelope")
    EnvelopeEntry = _model("finance", "EnvelopeEntry")
    ActivityEvent = _model("relations", "ActivityEvent")

    projects = list(Project.objects.filter(
        owner=owner, area=area, is_deleted=False).order_by("-updated_at"))
    goals = list(Goal.objects.filter(
        owner=owner, area=area, is_deleted=False).order_by("-updated_at"))
    project_ids = [p.id for p in projects]
    goal_ids = [g.id for g in goals]
    tasks_qs = Task.objects.filter(owner=owner, is_deleted=False).filter(
        Q(area=area) | Q(project_id__in=project_ids)
        | Q(goal_id__in=goal_ids)).distinct()
    tasks = list(tasks_qs)
    open_tasks = [t for t in tasks if t.status not in ("done", "cancelled")]
    overdue = [t for t in open_tasks
               if t.due_date and _aware(t.due_date) < now]
    due_today = [t for t in open_tasks if t.due_date
                 and dj_tz.localtime(_aware(t.due_date)).date() == today]
    due_week = [t for t in open_tasks if t.due_date
                and now <= _aware(t.due_date) <= now + timedelta(days=7)]
    done_tasks = [t for t in tasks if t.status == "done"]

    # --- projects enriched + stalled detection
    project_rows, stalled = [], []
    active_projects = 0
    for p in projects:
        roll = project_rollup(owner, p)
        is_active = p.status not in ("completed", "cancelled", "archived")
        if is_active:
            active_projects += 1
        last_touch = max(
            [p.updated_at] + [t.updated_at for t in tasks
                              if t.project_id == p.id])
        idle_days = (now - _aware(last_touch)).days
        is_stalled = bool(is_active and idle_days >= 14
                          and roll["progress_percent"] < 100)
        if is_stalled:
            stalled.append((p, idle_days))
        project_rows.append({
            "id": str(p.id), "type": "project", "title": p.name,
            "status": p.status, "priority": p.priority,
            "progress_percent": roll["progress_percent"],
            "tasks_total": roll["tasks_total"],
            "tasks_done": roll["tasks_done"],
            "spent": roll["spent"], "budget": roll["budget"],
            "currency_code": roll["currency_code"],
            "next_deadline": roll["next_deadline"],
            "target_date": (p.target_date.isoformat()
                            if p.target_date else None),
            "idle_days": idle_days, "stalled": is_stalled,
            "health": ("stalled" if is_stalled else
                       "done" if not is_active else
                       "at_risk" if roll["next_deadline"] and
                       roll["next_deadline"] < now.isoformat() else
                       "on_track"),
        })

    # --- goals / KR
    goal_rows, kr_total, kr_done, kr_stale = [], 0, 0, []
    goal_percents = []
    for g in goals:
        roll = goal_rollup(owner, g)
        goal_percents.append(roll["progress_percent"])
        kr_total += roll["key_results_total"]
        kr_done += roll["key_results_completed"]
        goal_rows.append({
            "id": str(g.id), "type": "goal", "title": g.title,
            "status": g.status, "health": g.health or None,
            "progress_percent": roll["progress_percent"],
            "kr_total": roll["key_results_total"],
            "kr_done": roll["key_results_completed"],
            "target_date": (g.target_date.isoformat()
                            if getattr(g, "target_date", None) else None),
            "parent_goal_id": (str(g.parent_goal_id)
                               if getattr(g, "parent_goal_id", None)
                               else None),
        })
    if goal_ids:
        for kr in KeyResult.objects.filter(
                owner=owner, goal_id__in=goal_ids, is_deleted=False):
            if (now - _aware(kr.updated_at)).days >= 14:
                kr_stale.append(kr)
    goals_progress = (round(sum(goal_percents) / len(goal_percents), 1)
                      if goal_percents else None)

    # --- habits
    habits = list(Habit.objects.filter(
        owner=owner, area=area, is_deleted=False).order_by("-updated_at"))
    habit_rows, adherence_values = [], []
    today_done_ids = set(HabitRecord.objects.filter(
        owner=owner, habit__in=habits, is_deleted=False,
        completion_date=today, status="completed",
    ).values_list("habit_id", flat=True)) if habits else set()
    for h in habits:
        roll = habit_rollup(owner, h)
        adherence_values.append(roll["habit_adherence_percent"])
        habit_rows.append({
            "id": str(h.id), "type": "habit", "title": h.title,
            "status": h.status,
            "adherence_percent": roll["habit_adherence_percent"],
            "current_streak": h.current_streak,
            "longest_streak": h.longest_streak,
            "done_today": h.id in today_done_ids,
            "last_completed": (h.last_completed.isoformat()
                               if h.last_completed else None),
        })
    habit_adherence = (round(sum(adherence_values) / len(adherence_values), 1)
                       if adherence_values else None)
    # 12-week habit heatmap (84 days, Saturday-first columns)
    heat_start = week_start_saturday(today) - timedelta(weeks=11)
    heat_counts = {}
    if habits:
        for row in HabitRecord.objects.filter(
                owner=owner, habit__in=habits, is_deleted=False,
                status="completed",
                completion_date__gte=heat_start,
                completion_date__lte=today,
        ).values("completion_date").annotate(n=models_count("id")):
            heat_counts[row["completion_date"]] = row["n"]
    habit_heatmap = [
        {"date": (heat_start + timedelta(days=i)).isoformat(),
         "count": heat_counts.get(heat_start + timedelta(days=i), 0)}
        for i in range(84)
    ]

    # --- finance (IRR only in totals; Jalali month + 6-month series)
    txns = Transaction.objects.filter(owner=owner, is_deleted=False).filter(
        Q(area=area) | Q(project__area=area) | Q(goal__area=area)).distinct()
    irr = txns.filter(currency_code="IRR")
    jy, jm, _ = to_jalali(today)
    month_start = from_jalali(jy, jm, 1)
    month_end = from_jalali(jy, jm, jalali_month_length(jy, jm))
    month_qs = irr.filter(date__gte=month_start, date__lte=month_end)
    month_income = month_qs.filter(transaction_type="income").aggregate(
        total=Sum("amount"))["total"] or Decimal("0")
    month_expense = month_qs.filter(transaction_type="expense").aggregate(
        total=Sum("amount"))["total"] or Decimal("0")
    finance_series = []
    y, m = jy, jm
    months = []
    for _ in range(6):
        months.append((y, m))
        m -= 1
        if m == 0:
            y, m = y - 1, 12
    for (yy, mm) in reversed(months):
        s = from_jalali(yy, mm, 1)
        e = from_jalali(yy, mm, jalali_month_length(yy, mm))
        q = irr.filter(date__gte=s, date__lte=e)
        inc = q.filter(transaction_type="income").aggregate(
            total=Sum("amount"))["total"] or Decimal("0")
        exp = q.filter(transaction_type="expense").aggregate(
            total=Sum("amount"))["total"] or Decimal("0")
        finance_series.append({
            "jalali_year": yy, "jalali_month": mm,
            "start": s.isoformat(), "income": _money(inc),
            "expense": _money(exp), "net": _money(inc - exp),
        })
    budgets = list(Budget.objects.filter(
        owner=owner, area=area, is_deleted=False, is_active=True))
    budget_total = sum((b.amount for b in budgets
                        if b.currency_code == "IRR"), Decimal("0"))
    budget_pressure = (round(float(month_expense / budget_total * 100), 1)
                       if budget_total else None)
    envelopes = list(Envelope.objects.filter(
        owner=owner, area=area, is_deleted=False, is_active=True))
    envelope_rows = []
    for env in envelopes:
        bal = EnvelopeEntry.objects.filter(
            owner=owner, envelope=env, is_deleted=False,
        ).aggregate(total=Sum("amount"))["total"] or Decimal("0")
        envelope_rows.append({
            "id": str(env.id), "type": "envelope", "title": env.name,
            "balance": _money(bal), "target": _money(env.target_amount),
            "currency_code": env.currency_code,
            "progress_percent": _pct(float(bal), float(env.target_amount))
            if env.target_amount else None,
            "save_by_date": (env.save_by_date.isoformat()
                             if env.save_by_date else None),
        })

    # --- people / notes / events
    contacts = list(Contact.objects.filter(
        owner=owner, area=area, is_deleted=False).order_by("-updated_at"))
    people_rows, stale_contacts = [], []
    for c in contacts:
        roll = contact_rollup(owner, c)
        last = roll.get("last_contact_at")
        days = None
        if last:
            from datetime import datetime as _dt
            days = (now - _aware(_dt.fromisoformat(last))).days
        is_stale = days is None or days >= 30
        if is_stale:
            stale_contacts.append((c, days))
        people_rows.append({
            "id": str(c.id), "type": "contact",
            "title": c.display_name or f"{c.first_name} {c.last_name}".strip(),
            "relationship_type": c.relationship_type,
            "last_contact_at": last, "days_since_contact": days,
            "open_promises": roll.get("open_promises", 0),
            "stale": is_stale,
        })
    notes_count = Note.objects.filter(
        owner=owner, area=area, is_deleted=False).count()
    upcoming_events = list(CalendarEvent.objects.filter(
        owner=owner, area=area, is_deleted=False,
        start__gte=now, start__lte=now + timedelta(days=14),
    ).order_by("start")[:10])
    event_rows = [{
        "id": str(e.id), "type": "event", "title": e.title,
        "start": e.start.isoformat(), "end": e.end.isoformat(),
        "all_day": e.all_day, "location": e.location,
        "event_type": e.event_type,
    } for e in upcoming_events]

    # --- activity + task completion, 12 Saturday weeks
    entity_ids = ([area.id] + project_ids + goal_ids
                  + [t.id for t in tasks] + [h.id for h in habits]
                  + [c.id for c in contacts])
    week0 = week_start_saturday(today) - timedelta(weeks=11)
    activity_by_week = [0] * 12
    timeline = []
    events_qs = ActivityEvent.objects.filter(
        owner=owner, is_deleted=False, entity_id__in=entity_ids)
    for ev in events_qs.filter(
            created_at__gte=_aware(
                dj_tz.datetime.combine(week0, dj_tz.datetime.min.time()))):
        d = dj_tz.localtime(_aware(ev.created_at)).date()
        idx = (week_start_saturday(d) - week0).days // 7
        if 0 <= idx < 12:
            activity_by_week[idx] += 1
    for ev in events_qs.order_by("-created_at")[:15]:
        timeline.append({
            "id": str(ev.id), "verb": ev.verb,
            "entity_type": ev.entity_type, "entity_id": str(ev.entity_id),
            "title": ev.entity_title, "detail": ev.detail,
            "created_at": ev.created_at.isoformat(),
        })
    completion_by_week = [0] * 12
    for t in done_tasks:
        if not t.completed_at:
            continue
        d = dj_tz.localtime(_aware(t.completed_at)).date()
        idx = (week_start_saturday(d) - week0).days // 7
        if 0 <= idx < 12:
            completion_by_week[idx] += 1
    weekly_series = [{
        "week_start": (week0 + timedelta(weeks=i)).isoformat(),
        "activity": activity_by_week[i],
        "tasks_completed": completion_by_week[i],
    } for i in range(12)]

    # --- attention + next action
    attention = []
    for t in sorted(overdue, key=lambda x: x.due_date)[:5]:
        attention.append({
            "kind": "overdue_task", "severity": "high",
            "entity_type": "task", "entity_id": str(t.id),
            "title": t.title, "date": t.due_date.isoformat(),
            "value": (now - _aware(t.due_date)).days,
        })
    for t in sorted(due_week, key=lambda x: x.due_date)[:5]:
        attention.append({
            "kind": "deadline_soon", "severity": "medium",
            "entity_type": "task", "entity_id": str(t.id),
            "title": t.title, "date": t.due_date.isoformat(),
            "value": (_aware(t.due_date) - now).days,
        })
    for p, idle in stalled[:3]:
        attention.append({
            "kind": "stalled_project", "severity": "medium",
            "entity_type": "project", "entity_id": str(p.id),
            "title": p.name, "date": None, "value": idle,
        })
    if budget_pressure is not None and budget_pressure >= 80:
        attention.append({
            "kind": "budget_pressure",
            "severity": "high" if budget_pressure >= 100 else "medium",
            "entity_type": "area", "entity_id": str(area.id),
            "title": area.name, "date": None, "value": budget_pressure,
        })
    for c, days in stale_contacts[:3]:
        attention.append({
            "kind": "stale_contact", "severity": "low",
            "entity_type": "contact", "entity_id": str(c.id),
            "title": c.display_name or f"{c.first_name} {c.last_name}".strip(),
            "date": None, "value": days,
        })
    for kr in kr_stale[:3]:
        attention.append({
            "kind": "kr_checkin", "severity": "low",
            "entity_type": "goal", "entity_id": str(kr.goal_id),
            "title": kr.title, "date": None,
            "value": (now - _aware(kr.updated_at)).days,
        })
    sev_rank = {"high": 0, "medium": 1, "low": 2}
    attention.sort(key=lambda a: sev_rank[a["severity"]])
    next_action = attention[0] if attention else (
        {"kind": "task_due_today", "severity": "medium",
         "entity_type": "task", "entity_id": str(due_today[0].id),
         "title": due_today[0].title,
         "date": due_today[0].due_date.isoformat(), "value": 0}
        if due_today else None)

    # --- pulse score (explained components, codes localized in UI)
    components = []
    def component(code, score, detail_value):
        components.append({"code": code, "score": round(score, 1),
                           "value": detail_value})
        return score
    parts = []
    if open_tasks or done_tasks:
        ratio = len(overdue) / max(1, len(open_tasks))
        parts.append(component("tasks", max(0.0, 100 - ratio * 160),
                               len(overdue)))
    if projects:
        parts.append(component(
            "projects",
            max(0.0, 100 - len(stalled) / max(1, active_projects) * 120)
            if active_projects else 100.0, len(stalled)))
    if goals_progress is not None:
        parts.append(component("goals", goals_progress, goals_progress))
    if habit_adherence is not None:
        parts.append(component("habits", habit_adherence, habit_adherence))
    if budget_pressure is not None:
        parts.append(component(
            "budget", max(0.0, 100 - max(0.0, budget_pressure - 60) * 1.6),
            budget_pressure))
    pulse = round(sum(parts) / len(parts)) if parts else None
    pulse_label = (None if pulse is None else
                   "thriving" if pulse >= 80 else
                   "steady" if pulse >= 60 else
                   "strained" if pulse >= 40 else "critical")

    # --- share of life: this area's entities vs all owner entities
    grouped = area_entities(owner, area)
    area_total = sum(len(v) for v in grouped.values())
    owner_total = 0
    for entity_type, (app, model_name, *_r) in registry.ENTITY_TYPES.items():
        model = _model(app, model_name)
        if any(f.name == "area" for f in model._meta.fields):
            owner_total += model.objects.filter(
                owner=owner, is_deleted=False).count()
    share_percent = (_pct(area_total, owner_total)
                     if owner_total else None)

    return {
        "pulse": {"score": pulse, "label": pulse_label,
                  "components": components},
        "share_percent": share_percent,
        "entity_total": area_total,
        "next_action": next_action,
        "attention": attention[:12],
        "kpis": {
            "active_projects": active_projects,
            "projects_total": len(projects),
            "open_tasks": len(open_tasks),
            "overdue_tasks": len(overdue),
            "due_today_tasks": len(due_today),
            "done_tasks": len(done_tasks),
            "goals_total": len(goals),
            "goals_progress_percent": goals_progress,
            "kr_total": kr_total, "kr_done": kr_done,
            "habits_total": len(habits),
            "habits_done_today": len(today_done_ids),
            "habit_adherence_percent": habit_adherence,
            "best_streak": max([h.current_streak for h in habits],
                               default=0),
            "people_total": len(contacts),
            "stale_people": len(stale_contacts),
            "notes_total": notes_count,
            "upcoming_events": len(event_rows),
            "jalali_year": jy, "jalali_month": jm,
            "month_income": _money(month_income),
            "month_expense": _money(month_expense),
            "month_net": _money(month_income - month_expense),
            "budget_total": _money(budget_total),
            "budget_pressure_percent": budget_pressure,
            "currency_code": "IRR",
        },
        "charts": {
            "weekly": weekly_series,
            "finance_months": finance_series,
            "habit_heatmap": habit_heatmap,
            "distribution": {t: len(v) for t, v in grouped.items() if v},
        },
        "sections": {
            "projects": project_rows,
            "goals": goal_rows,
            "habits": habit_rows,
            "people": people_rows,
            "events": event_rows,
            "envelopes": envelope_rows,
            "tasks_open": [{
                "id": str(t.id), "type": "task", "title": t.title,
                "status": t.status, "priority": t.priority,
                "due_date": (t.due_date.isoformat()
                             if t.due_date else None),
                "overdue": t in overdue,
                "project_id": (str(t.project_id)
                               if t.project_id else None),
            } for t in sorted(
                open_tasks,
                key=lambda x: (x.due_date is None, x.due_date))[:15]],
        },
        "timeline": timeline,
    }
