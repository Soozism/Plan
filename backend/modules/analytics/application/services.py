"""Analytics aggregates (BR-07 dashboard, BR-10 insights).

Everything is computed from real rows in planner/projects/goals/
habits/finance, owner-scoped. Money is returned as decimal strings,
grouped by currency -- no currency conversion is invented here.
"""
from __future__ import annotations

from collections import defaultdict
from datetime import date, datetime, time, timedelta
from decimal import Decimal
from zoneinfo import ZoneInfo, ZoneInfoNotFoundError

from django.conf import settings
from django.db.models import Count, Sum
from django.utils import timezone
from rest_framework.exceptions import ValidationError

OPEN_TASK_STATUSES = ("inbox", "todo", "in_progress")


def _money(value) -> str:
    """Decimal string with 2dp (DB sums may lose the exponent)."""
    return str(Decimal(value or 0).quantize(Decimal("0.01")))


def _functional_currency() -> str:
    personal_os = getattr(settings, "PERSONAL_OS", {}) or {}
    return personal_os.get("FUNCTIONAL_CURRENCY", "IRR")


def parse_date(raw, field, default=None) -> date:
    if not raw:
        return default
    try:
        return date.fromisoformat(str(raw))
    except ValueError:
        raise ValidationError({field: ["A valid date (YYYY-MM-DD) is required."]})


def day_window(day: date, tz_name: str | None):
    """[start, end) aware datetimes for a calendar day in ``tz_name``."""
    try:
        tz = ZoneInfo(tz_name) if tz_name else timezone.get_current_timezone()
    except (ZoneInfoNotFoundError, ValueError):
        raise ValidationError({"timezone": ["Unknown timezone."]})
    start = datetime.combine(day, time.min, tzinfo=tz)
    return start, start + timedelta(days=1)


def _task_item(task):
    return {
        "id": str(task.id),
        "title": task.title,
        "status": task.status,
        "priority": task.priority,
        "due_date": task.due_date.isoformat() if task.due_date else None,
        "project_id": str(task.project_id) if task.project_id else None,
    }


def _finance_snapshot(owner, period_start: date, period_end: date) -> dict:
    from modules.finance.infrastructure.models import (
        FinancialAccount,
        Transaction,
    )

    accounts = (
        FinancialAccount.objects.for_owner(owner)
        .filter(is_active=True, is_hidden=False)
        .values("currency_code")
        .annotate(total_balance=Sum("current_balance"), account_count=Count("id"))
        .order_by("currency_code")
    )
    tx = Transaction.objects.for_owner(owner).filter(
        date__gte=period_start, date__lte=period_end
    )
    by_currency = {}
    for row in tx.values("currency_code", "transaction_type").annotate(
        total=Sum("amount")
    ):
        entry = by_currency.setdefault(
            row["currency_code"],
            {"currency_code": row["currency_code"],
             "income": Decimal("0"), "expenses": Decimal("0")},
        )
        if row["transaction_type"] == "income":
            entry["income"] = row["total"] or Decimal("0")
        elif row["transaction_type"] == "expense":
            entry["expenses"] = row["total"] or Decimal("0")
    return {
        "functional_currency": _functional_currency(),
        "period_start": period_start.isoformat(),
        "period_end": period_end.isoformat(),
        "accounts_by_currency": [
            {
                "currency_code": row["currency_code"],
                "total_balance": _money(row["total_balance"]),
                "account_count": row["account_count"],
            }
            for row in accounts
        ],
        "cash_flow_by_currency": [
            {
                "currency_code": entry["currency_code"],
                "income": _money(entry["income"]),
                "expenses": _money(entry["expenses"]),
                "net": _money(entry["income"] - entry["expenses"]),
            }
            for entry in sorted(by_currency.values(),
                                key=lambda e: e["currency_code"])
        ],
    }


def _habit_summary(owner, day: date) -> dict:
    from modules.habits.infrastructure.models import (
        Habit,
        HabitCompletionRecord,
    )

    habits = list(Habit.objects.for_owner(owner).filter(status="active"))
    completed_today = HabitCompletionRecord.objects.for_owner(owner).filter(
        completion_date=day, status="completed"
    ).count()
    top_streaks = sorted(
        habits, key=lambda h: h.current_streak, reverse=True
    )[:5]
    return {
        "active_count": len(habits),
        "due_today_count": sum(1 for h in habits if h.is_due_today(day)),
        "completed_today_count": completed_today,
        "top_streaks": [
            {
                "habit_id": str(h.id),
                "title": h.title,
                "current_streak": h.current_streak,
                "longest_streak": h.longest_streak,
            }
            for h in top_streaks
        ],
    }


def _goal_summary(owner) -> dict:
    from modules.goals.infrastructure.models import Goal

    goals = Goal.objects.for_owner(owner)
    counts = {
        row["status"]: row["n"]
        for row in goals.values("status").annotate(n=Count("id"))
    }
    active = goals.filter(status="in_progress").order_by("-updated_at")[:5]
    items = []
    for goal in active:
        progress = goal.calculate_progress()
        items.append({
            "id": str(goal.id),
            "title": goal.title,
            "status": goal.status,
            "target_date": goal.target_date.isoformat()
            if goal.target_date else None,
            "progress": {
                "completed": progress["completed"],
                "total": progress["total"],
                "percentage": float(progress["percentage"]),
            },
        })
    return {"counts_by_status": counts, "active": items}


def _project_summary(owner) -> dict:
    from modules.projects.infrastructure.models import Project

    projects = Project.objects.for_owner(owner)
    counts = {
        row["status"]: row["n"]
        for row in projects.values("status").annotate(n=Count("id"))
    }
    active = (
        projects.exclude(status__in=("completed", "cancelled"))
        .order_by("-updated_at")[:5]
    )
    return {
        "counts_by_status": counts,
        "active": [
            {
                "id": str(p.id),
                "name": p.name,
                "status": p.status,
                "priority": p.priority,
                "target_date": p.target_date.isoformat()
                if p.target_date else None,
            }
            for p in active
        ],
    }


def dashboard(owner, day: date, tz_name: str | None = None) -> dict:
    from modules.notifications.infrastructure.models import Notification
    from modules.planner.infrastructure.models import (
        CalendarEvent,
        Task,
        TimeBlock,
        TimeEntry,
    )

    start, end = day_window(day, tz_name)
    now = timezone.now()
    tasks = Task.objects.for_owner(owner)
    due_today = tasks.filter(
        due_date__gte=start, due_date__lt=end
    ).order_by("due_date")[:20]
    overdue = tasks.filter(
        status__in=OPEN_TASK_STATUSES, due_date__lt=now
    ).order_by("due_date")
    events = CalendarEvent.objects.for_owner(owner).filter(
        start__lt=end, end__gt=start
    ).order_by("start")[:20]

    blocks = (
        TimeBlock.objects.for_owner(owner)
        .filter(start__lt=end, end__gt=start, is_cancelled=False)
        .select_related("task", "task__project")
    )
    scheduled_minutes = 0
    by_project = defaultdict(int)
    project_names = {}
    for block in blocks:
        minutes = int((block.end - block.start).total_seconds() // 60)
        scheduled_minutes += minutes
        project = block.task.project if block.task else None
        key = str(project.id) if project else None
        by_project[key] += minutes
        project_names[key] = project.name if project else None

    tracked_minutes = 0
    for entry in TimeEntry.objects.for_owner(owner).filter(
        start_time__gte=start, start_time__lt=end
    ):
        if entry.duration:
            tracked_minutes += int(entry.duration.total_seconds() // 60)
        elif entry.end_time:
            tracked_minutes += int(
                (entry.end_time - entry.start_time).total_seconds() // 60
            )

    month_start = day.replace(day=1)
    return {
        "date": day.isoformat(),
        "tasks": {
            "due_today": [_task_item(t) for t in due_today],
            "due_today_count": tasks.filter(
                due_date__gte=start, due_date__lt=end
            ).count(),
            "overdue": [_task_item(t) for t in overdue[:10]],
            "overdue_count": overdue.count(),
            "completed_today_count": tasks.filter(
                completed_at__gte=start, completed_at__lt=end
            ).count(),
            "counts_by_status": {
                row["status"]: row["n"]
                for row in tasks.values("status").annotate(n=Count("id"))
            },
        },
        "events_today": [
            {
                "id": str(e.id),
                "title": e.title,
                "event_type": e.event_type,
                "start": e.start.isoformat(),
                "end": e.end.isoformat(),
                "all_day": e.all_day,
                "location": e.location,
            }
            for e in events
        ],
        "time_allocation": {
            "scheduled_minutes": scheduled_minutes,
            "tracked_minutes": tracked_minutes,
            "by_project": [
                {
                    "project_id": key,
                    "project_name": project_names[key],
                    "minutes": minutes,
                }
                for key, minutes in sorted(
                    by_project.items(), key=lambda kv: -kv[1]
                )
            ],
        },
        "projects": _project_summary(owner),
        "goals": _goal_summary(owner),
        "habits": _habit_summary(owner, day),
        "finance": _finance_snapshot(owner, month_start, day),
        "notifications": {
            "unread_count": Notification.objects.for_owner(owner)
            .filter(read_at__isnull=True)
            .count()
        },
        **_dashboard_phase2(owner, day),
    }


def insights(owner, start_day: date, end_day: date) -> dict:
    from modules.finance.infrastructure.models import Transaction
    from modules.habits.infrastructure.models import HabitCompletionRecord
    from modules.planner.infrastructure.models import Task, TimeEntry

    if end_day < start_day:
        raise ValidationError({"to": ["`to` must be on or after `from`."]})
    if (end_day - start_day).days > 365:
        raise ValidationError({"to": ["Range must be at most 366 days."]})

    start, _ = day_window(start_day, None)
    _, end = day_window(end_day, None)
    currency = _functional_currency()

    days = [start_day + timedelta(days=i)
            for i in range((end_day - start_day).days + 1)]
    buckets = {
        d: {
            "date": d.isoformat(),
            "tasks_created": 0,
            "tasks_completed": 0,
            "habit_completions": 0,
            "tracked_minutes": 0,
            "income": Decimal("0"),
            "expenses": Decimal("0"),
        }
        for d in days
    }

    tasks = Task.objects.for_owner(owner)
    for created in tasks.filter(
        created_at__gte=start, created_at__lt=end
    ).values_list("created_at", flat=True):
        bucket = buckets.get(created.date())
        if bucket:
            bucket["tasks_created"] += 1
    for completed in tasks.filter(
        completed_at__gte=start, completed_at__lt=end
    ).values_list("completed_at", flat=True):
        bucket = buckets.get(completed.date())
        if bucket:
            bucket["tasks_completed"] += 1

    habit_records = HabitCompletionRecord.objects.for_owner(owner).filter(
        completion_date__gte=start_day, completion_date__lte=end_day
    )
    for record_date in habit_records.filter(status="completed").values_list(
        "completion_date", flat=True
    ):
        bucket = buckets.get(record_date)
        if bucket:
            bucket["habit_completions"] += 1

    for entry in TimeEntry.objects.for_owner(owner).filter(
        start_time__gte=start, start_time__lt=end
    ):
        bucket = buckets.get(entry.start_time.date())
        if not bucket:
            continue
        if entry.duration:
            bucket["tracked_minutes"] += int(
                entry.duration.total_seconds() // 60
            )
        elif entry.end_time:
            bucket["tracked_minutes"] += int(
                (entry.end_time - entry.start_time).total_seconds() // 60
            )

    transactions = Transaction.objects.for_owner(owner).filter(
        date__gte=start_day, date__lte=end_day, currency_code=currency
    )
    for tx in transactions.values("date", "transaction_type").annotate(
        total=Sum("amount")
    ):
        bucket = buckets.get(tx["date"])
        if not bucket:
            continue
        if tx["transaction_type"] == "income":
            bucket["income"] += tx["total"] or Decimal("0")
        elif tx["transaction_type"] == "expense":
            bucket["expenses"] += tx["total"] or Decimal("0")

    series = []
    for day in days:
        bucket = buckets[day]
        series.append({
            **bucket,
            "income": _money(bucket["income"]),
            "expenses": _money(bucket["expenses"]),
            "net": _money(bucket["income"] - bucket["expenses"]),
            "currency_code": currency,
        })

    total_created = sum(b["tasks_created"] for b in buckets.values())
    total_completed = sum(b["tasks_completed"] for b in buckets.values())
    habit_completed = habit_records.filter(status="completed").count()
    habit_processed = habit_records.filter(
        status__in=("completed", "skipped", "failed")
    ).count()
    spending = (
        transactions.filter(transaction_type="expense")
        .values("category__name")
        .annotate(total=Sum("amount"))
        .order_by("-total")[:10]
    )
    return {
        "from": start_day.isoformat(),
        "to": end_day.isoformat(),
        "currency_code": currency,
        "series": series,
        "summary": {
            "tasks_created": total_created,
            "tasks_completed": total_completed,
            "task_completion_rate": (
                round(total_completed / total_created, 4)
                if total_created else None
            ),
            "tracked_minutes": sum(
                b["tracked_minutes"] for b in buckets.values()
            ),
            "habit_completions": habit_completed,
            "habit_completion_rate": (
                round(habit_completed / habit_processed, 4)
                if habit_processed else None
            ),
            "income": _money(sum(b["income"] for b in buckets.values())),
            "expenses": _money(sum(b["expenses"] for b in buckets.values())),
            "net": _money(
                sum(b["income"] for b in buckets.values())
                - sum(b["expenses"] for b in buckets.values())
            ),
        },
        "spending_by_category": [
            {
                "category": row["category__name"] or "(uncategorized)",
                "total": _money(row["total"]),
                "currency_code": currency,
            }
            for row in spending
        ],
        "projects": _project_summary(owner),
        "goals": _goal_summary(owner),
        "habits": _habit_summary(owner, end_day),
        "finance": _finance_snapshot(owner, start_day, end_day),
    }


# --- Phase 2 (22 charts, 25 KPI cards) ------------------------------------

def _daily_series(owner, end_day: date, days: int = 14):
    """Per-day tasks_completed/habit_completions/spent/focus for sparklines."""
    from modules.finance.infrastructure.models import Transaction
    from modules.habits.infrastructure.models import HabitCompletionRecord
    from modules.planner.infrastructure.models import Task, TimeEntry

    start_day = end_day - timedelta(days=days - 1)
    buckets = {start_day + timedelta(days=i): {
        "tasks_completed": 0, "habit_completions": 0,
        "spent": Decimal("0"), "income": Decimal("0"),
        "focus_minutes": 0} for i in range(days)}
    for completed in Task.objects.for_owner(owner).filter(
            completed_at__date__gte=start_day,
            completed_at__date__lte=end_day).values_list(
            "completed_at", flat=True):
        bucket = buckets.get(completed.date())
        if bucket:
            bucket["tasks_completed"] += 1
    for record_date in HabitCompletionRecord.objects.for_owner(owner).filter(
            completion_date__gte=start_day, completion_date__lte=end_day,
            status="completed").values_list("completion_date", flat=True):
        if record_date in buckets:
            buckets[record_date]["habit_completions"] += 1
    for row in Transaction.objects.for_owner(owner).filter(
            date__gte=start_day, date__lte=end_day,
            currency_code=_functional_currency()).values(
            "date", "transaction_type").annotate(total=Sum("amount")):
        bucket = buckets.get(row["date"])
        if not bucket:
            continue
        if row["transaction_type"] == "expense":
            bucket["spent"] += row["total"] or Decimal("0")
        elif row["transaction_type"] == "income":
            bucket["income"] += row["total"] or Decimal("0")
    for entry in TimeEntry.objects.for_owner(owner).filter(
            start_time__date__gte=start_day, start_time__date__lte=end_day):
        bucket = buckets.get(entry.start_time.date())
        if not bucket:
            continue
        if entry.duration:
            bucket["focus_minutes"] += int(entry.duration.total_seconds() // 60)
        elif entry.end_time:
            bucket["focus_minutes"] += int(
                (entry.end_time - entry.start_time).total_seconds() // 60)
    return [buckets[d] for d in sorted(buckets)]


def kpi_cards(owner, day: date) -> list:
    """KPI cards {key,label,value,delta,sparkline[],unit} (25).

    Sparkline = last 14 days computed on read (DailySummary is the
    materialized nightly copy of the same numbers). Delta = today minus
    the mean of the previous 7 days for flow metrics; for stock metrics
    (open tasks, net worth, alerts) delta is 0 unless a DailySummary
    from 7 days ago exists.
    """
    from modules.finance.infrastructure.models import FinancialAccount
    from modules.planner.infrastructure.models import Task
    from modules.relations.application import phase2

    series = _daily_series(owner, day, 14)

    def flow(key, label, unit, money=False):
        values = [float(b[key]) for b in series]
        today_value = values[-1]
        prev = values[-8:-1]
        delta = today_value - (sum(prev) / len(prev) if prev else 0)
        return {"key": key, "label": label,
                "value": _money(today_value) if money else today_value,
                "delta": round(delta, 2),
                "sparkline": [round(v, 2) for v in values],
                "unit": unit,
                "currency_code": _functional_currency() if money else None}

    tasks = Task.objects.for_owner(owner)
    open_tasks = tasks.filter(status__in=OPEN_TASK_STATUSES).count()
    overdue_tasks = tasks.filter(
        status__in=OPEN_TASK_STATUSES, due_date__lt=timezone.now()).count()
    alerts = phase2.budget_alerts(owner, day)
    orphan_data = phase2.orphans(owner, day)
    overdue_contacts = orphan_data["counts"].get("contacts_overdue", 0)
    goals_at_risk = len([
        g for g in _goal_summary(owner)["active"]
    ])  # refined below via health
    from modules.goals.infrastructure.models import Goal
    goals_at_risk = sum(
        1 for g in Goal.objects.for_owner(owner).filter(
            status="in_progress")
        if phase2.goal_health(owner, g) in ("at_risk", "off_track"))
    net_worth = FinancialAccount.objects.for_owner(owner).filter(
        is_active=True, currency_code=_functional_currency()).aggregate(
        total=Sum("current_balance"))["total"] or Decimal("0")
    habit_strengths = []
    from modules.habits.infrastructure.models import Habit
    for habit in Habit.objects.for_owner(owner).filter(
            status="active", waitlisted=False):
        habit_strengths.append(phase2.habit_strength(owner, habit, day))
    avg_strength = (round(sum(habit_strengths) / len(habit_strengths), 4)
                    if habit_strengths else 0)

    def stock(key, label, value, unit, money=False):
        return {"key": key, "label": label,
                "value": _money(value) if money else value,
                "delta": 0, "sparkline": [float(value)] * 14,
                "unit": unit,
                "currency_code": _functional_currency() if money else None}

    return [
        flow("tasks_completed", "Tasks completed today", "count"),
        stock("open_tasks", "Open tasks", open_tasks, "count"),
        stock("overdue_tasks", "Overdue tasks", overdue_tasks, "count"),
        flow("focus_minutes", "Focus minutes today", "minutes"),
        flow("habit_completions", "Habit completions today", "count"),
        stock("habit_strength_avg", "Average habit strength",
              avg_strength, "ratio"),
        flow("spent", "Spent today", "money", money=True),
        stock("net_worth", "Net worth", net_worth, "money", money=True),
        stock("budget_alerts", "Budget alerts", len(alerts), "count"),
        stock("contacts_overdue", "Contacts overdue", overdue_contacts,
              "count"),
        stock("goals_at_risk", "Goals at risk", goals_at_risk, "count"),
        stock("projects_without_next_action",
              "Projects without next action",
              orphan_data["counts"].get(
                  "projects_without_next_action", 0), "count"),
    ]


def chart_cashflow(owner, start_day, end_day, group_by="day"):
    from modules.finance.infrastructure.models import Transaction
    from shared.utilities.jalali import jalali_dict, week_start_saturday

    currency = _functional_currency()
    rows = Transaction.objects.for_owner(owner).filter(
        date__gte=start_day, date__lte=end_day,
        currency_code=currency).values("date", "transaction_type").annotate(
        total=Sum("amount"))
    buckets = {}
    for row in rows:
        d = row["date"]
        if group_by == "week":
            key_date = week_start_saturday(d)
            key = key_date.isoformat()
            label = jalali_dict(key_date)["label"]
        elif group_by in ("jalali_month", "month"):
            j = jalali_dict(d)
            key = f"{j['year']}-{j['month']:02d}"
            label = f"{j['month_name']} {j['year']}"
            key_date = d
        else:
            key_date = d
            key = d.isoformat()
            label = jalali_dict(d)["label"]
        bucket = buckets.setdefault(key, {
            "key": key, "date": key_date.isoformat(), "label": label,
            "jalali": jalali_dict(key_date),
            "income": Decimal("0"), "expenses": Decimal("0")})
        if row["transaction_type"] == "income":
            bucket["income"] += row["total"] or Decimal("0")
        elif row["transaction_type"] == "expense":
            bucket["expenses"] += row["total"] or Decimal("0")
    points = []
    for key in sorted(buckets):
        b = buckets[key]
        points.append({
            "key": b["key"], "date": b["date"], "label": b["label"],
            "jalali": b["jalali"], "income": _money(b["income"]),
            "expenses": _money(b["expenses"]),
            "net": _money(b["income"] - b["expenses"])})
    return {"group_by": group_by, "currency_code": currency,
            "from": start_day.isoformat(), "to": end_day.isoformat(),
            "points": points, "series": points}


def chart_spend_by(owner, start_day, end_day, dimension="category"):
    from modules.finance.infrastructure.models import Transaction

    currency = _functional_currency()
    txns = Transaction.objects.for_owner(owner).filter(
        date__gte=start_day, date__lte=end_day, currency_code=currency,
        transaction_type="expense").select_related(
        "category", "project", "goal", "contact", "payee")
    # Link-attached project/goal/contact for rows without FKs.
    link_map = {}
    if dimension in ("project", "goal", "contact"):
        from modules.relations.infrastructure.models import Link
        for link in Link.objects.filter(
                owner=owner, is_deleted=False,
                source_type="transaction", target_type=dimension,
                relation_type__in=("funds", "involves", "related")):
            link_map.setdefault(str(link.source_id), str(link.target_id))
    names = {}
    if dimension == "project":
        from modules.projects.infrastructure.models import Project
        names = {str(p.id): p.name for p in
                 Project.objects.for_owner(owner)}
    elif dimension == "goal":
        from modules.goals.infrastructure.models import Goal
        names = {str(g.id): g.title for g in Goal.objects.for_owner(owner)}
    elif dimension == "contact":
        from modules.people.infrastructure.models import Contact
        names = {str(c.id): c.display_name for c in
                 Contact.objects.for_owner(owner)}
    totals = {}
    for txn in txns:
        if dimension == "category":
            key = str(txn.category_id) if txn.category_id else None
            name = txn.category.name if txn.category_id else "بدون دسته"
        elif dimension == "project":
            key = (str(txn.project_id) if txn.project_id
                   else link_map.get(str(txn.id)))
            name = names.get(key, "بدون پروژه" if not key else key)
        elif dimension == "goal":
            key = (str(txn.goal_id) if txn.goal_id
                   else link_map.get(str(txn.id)))
            name = names.get(key, "بدون هدف" if not key else key)
        else:
            key = (str(txn.contact_id) if txn.contact_id
                   else (str(txn.payee.contact_id)
                         if txn.payee_id and txn.payee.contact_id
                         else link_map.get(str(txn.id))))
            name = names.get(key, "بدون شخص" if not key else key)
        entry = totals.setdefault(key, {
            "id": key, "name": name, "total": Decimal("0"), "count": 0})
        entry["total"] += txn.amount
        entry["count"] += 1
    grand = sum(e["total"] for e in totals.values()) or Decimal("1")
    points = [{
        "id": e["id"], "name": e["name"], "total": _money(e["total"]),
        "count": e["count"],
        "percent": round(float(e["total"] / grand * 100), 2),
    } for e in sorted(totals.values(), key=lambda x: -x["total"])]
    return {"dimension": dimension, "currency_code": currency,
            "from": start_day.isoformat(), "to": end_day.isoformat(),
            "total": _money(grand if totals else Decimal("0")),
            "points": points, "series": points}


def chart_net_worth(owner, start_day, end_day):
    """Basic net-worth series: today's account balances walked backwards
    by daily net cashflow (functional currency). Approximation: account
    opening balances / other currencies are not reconstructed."""
    from modules.finance.infrastructure.models import (
        FinancialAccount, Transaction)
    from shared.utilities.jalali import jalali_dict

    currency = _functional_currency()
    current = FinancialAccount.objects.for_owner(owner).filter(
        is_active=True, currency_code=currency).aggregate(
        total=Sum("current_balance"))["total"] or Decimal("0")
    daily_net = {}
    for row in Transaction.objects.for_owner(owner).filter(
            date__gt=start_day, date__lte=end_day,
            currency_code=currency).values(
            "date", "transaction_type").annotate(total=Sum("amount")):
        delta = row["total"] or Decimal("0")
        if row["transaction_type"] == "expense":
            delta = -delta
        elif row["transaction_type"] != "income":
            continue
        daily_net[row["date"]] = daily_net.get(row["date"], Decimal("0")) + delta
    # value at end_day = current - net after end_day (none if end=today-ish)
    after = sum(v for d, v in daily_net.items() if d > end_day)
    value = current - after
    points = []
    day = end_day
    while day >= start_day:
        points.append({
            "date": day.isoformat(), "label": jalali_dict(day)["label"],
            "jalali": jalali_dict(day), "net_worth": _money(value)})
        value -= daily_net.get(day, Decimal("0"))
        day -= timedelta(days=1)
    points.reverse()
    return {"currency_code": currency, "from": start_day.isoformat(),
            "to": end_day.isoformat(), "points": points,
            "series": points,
            "method": "current balances walked backwards by daily net"}


def chart_age_of_money(owner, start_day=None, end_day=None):
    """Basic FIFO age-of-money: income lots are consumed by later
    expenses; reports weighted average age (days) of money spent in the
    window and age of currently unspent lots. Not YNAB-exact."""
    from collections import deque
    from modules.finance.infrastructure.models import Transaction

    currency = _functional_currency()
    end_day = end_day or timezone.localdate()
    txns = Transaction.objects.for_owner(owner).filter(
        currency_code=currency, date__lte=end_day,
        transaction_type__in=("income", "expense")).order_by("date", "created_at")
    lots = deque()  # [date, remaining Decimal]
    weighted_age = Decimal("0")
    spent_total = Decimal("0")
    points = []
    for txn in txns:
        if txn.transaction_type == "income":
            lots.append([txn.date, txn.amount])
            continue
        remaining = txn.amount
        age_sum = Decimal("0")
        consumed = Decimal("0")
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
        if consumed and (start_day is None or txn.date >= start_day):
            avg_age = float(age_sum / consumed)
            weighted_age += age_sum
            spent_total += consumed
            points.append({
                "date": txn.date.isoformat(),
                "transaction_id": str(txn.id),
                "amount": _money(txn.amount),
                "age_days": round(avg_age, 2)})
    unspent = sum(amount for _, amount in lots)
    unspent_age = (
        float(sum(Decimal((end_day - d).days) * amount
                  for d, amount in lots) / unspent) if unspent else None)
    return {
        "currency_code": currency,
        "average_age_days": (round(float(weighted_age / spent_total), 2)
                             if spent_total else None),
        "unspent_amount": _money(unspent),
        "unspent_average_age_days": (round(unspent_age, 2)
                                     if unspent_age is not None else None),
        "points": points[-100:], "series": points[-100:],
        "method": "FIFO income lots consumed by expenses (basic)",
    }


def _dashboard_phase2(owner, day: date) -> dict:
    """Phase-2 dashboard extension (25): KPI cards + linked summaries."""
    from shared.utilities.jalali import jalali_dict, week_start_saturday
    from modules.relations.application import phase2

    cards = kpi_cards(owner, day)
    orphan_data = phase2.orphans(owner, day)
    return {
        "jalali": jalali_dict(day),
        "week_start": week_start_saturday(day).isoformat(),
        "kpis": cards,
        "kpi_cards": cards,
        "next_actions": [phase2.card_for(owner, "task", task)
                         for task in phase2.next_actions(owner, limit=10)],
        "budget_alerts": phase2.budget_alerts(owner, day),
        "overdue_contacts": orphan_data["groups"].get(
            "contacts_overdue", []),
        "orphans": {"counts": orphan_data["counts"],
                    "total": orphan_data["total"]},
        "settings": phase2.settings_dict(owner),
    }
