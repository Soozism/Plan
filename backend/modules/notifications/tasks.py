"""Real Celery tasks (Phase 2, feature 60).

Every generator is idempotent via Notification.dedupe_key and returns a
counts dict, so tasks are safe to re-run and easy to test eagerly.
Notification preference toggles in core.UserSettings gate each kind.
"""
from __future__ import annotations

from datetime import date, timedelta

from celery import shared_task
from django.contrib.auth import get_user_model
from django.utils import timezone

from modules.notifications.application.services import (
    generate_due_task_notifications,
    notify,
)
from modules.notifications.infrastructure.models import Notification


def _settings(owner):
    from modules.relations.application.phase2 import user_settings
    return user_settings(owner)


def _enabled(owner, field):
    settings = _settings(owner)
    return bool(getattr(settings, field, True)) if settings else True


def generate_notifications(owner, *, today=None, now=None) -> dict:
    """All notification kinds for one owner. Returns {kind: created}."""
    from modules.relations.application import phase2
    from shared.utilities.jalali import jalali_dict

    today = today or timezone.localdate()
    now = now or timezone.now()
    counts = {}

    def emit(kind, **kwargs):
        _, created = notify(owner, kind=kind, **kwargs)
        counts[kind] = counts.get(kind, 0) + int(created)

    # Tasks due/overdue (existing generator).
    if _enabled(owner, "task_reminders"):
        counts["task"] = generate_due_task_notifications(owner, now=now)

    # Habits due today, not yet completed/frozen/rest.
    if _enabled(owner, "habit_reminders"):
        from modules.habits.infrastructure.models import (
            Habit, HabitCompletionRecord)
        done_ids = set(HabitCompletionRecord.objects.for_owner(owner).filter(
            completion_date=today).values_list("habit_id", flat=True))
        for habit in Habit.objects.for_owner(owner).filter(
                status="active", waitlisted=False):
            if habit.id in done_ids or not habit.is_due_today(today):
                continue
            if today.weekday() in (habit.rest_weekdays or []):
                continue
            emit("habit", title=f"Habit due: {habit.title}",
                 body=habit.cue or "Due today",
                 entity_type="habit", entity_id=habit.id,
                 url=f"/habits/{habit.id}",
                 data={"date": today.isoformat(),
                       "jalali": jalali_dict(today)["label"],
                       "routine_stack": habit.routine_stack},
                 dedupe_key=f"habit:{habit.id}:{today.isoformat()}")

    # Calendar events starting in the next 24h.
    if _enabled(owner, "calendar_reminders"):
        from modules.planner.infrastructure.models import CalendarEvent
        for event in CalendarEvent.objects.for_owner(owner).filter(
                start__gte=now, start__lte=now + timedelta(hours=24)):
            emit("event", title=f"Event soon: {event.title}",
                 body=event.location or "",
                 entity_type="event", entity_id=event.id,
                 url=f"/planner/calendar/{event.id}",
                 data={"start": event.start.isoformat()},
                 dedupe_key=f"event:{event.id}:{event.start.date().isoformat()}")

    # Budget alerts (near limit / over).
    if _enabled(owner, "budget_alerts"):
        for alert in phase2.budget_alerts(owner, today):
            emit("budget", title=f"Budget {alert['funding_status']}: {alert['name']}",
                 body=f"{alert['percent_used']}% used "
                      f"({alert['spent']}/{alert['amount']} IRR)",
                 entity_type="budget", entity_id=alert["id"],
                 url=f"/finance/budgets/{alert['id']}",
                 data=alert,
                 dedupe_key=f"budget:{alert['id']}:{today.isoformat()}:"
                            f"{alert['funding_status']}")

    # Goals: target within 14 days or health at_risk/off_track.
    if _enabled(owner, "goal_reminders"):
        from modules.goals.infrastructure.models import Goal
        for goal in Goal.objects.for_owner(owner).filter(
                status="in_progress"):
            health = phase2.goal_health(owner, goal)
            near = (goal.target_date
                    and today <= goal.target_date <= today + timedelta(days=14))
            if health not in ("at_risk", "off_track") and not near:
                continue
            emit("goal", title=f"Goal {health}: {goal.title}",
                 body=goal.outcome or "",
                 entity_type="goal", entity_id=goal.id,
                 url=f"/goals/{goal.id}",
                 data={"health": health,
                       "target_date": goal.target_date.isoformat()
                       if goal.target_date else None},
                 dedupe_key=f"goal:{goal.id}:{today.isoformat()}:{health}")
        # Goal + project milestones due within 7 days / overdue.
        from modules.goals.infrastructure.models import (
            Milestone as GoalMilestone)
        for milestone in GoalMilestone.objects.for_owner(owner).exclude(
                status__in=("completed", "cancelled")).filter(
                due_date__isnull=False,
                due_date__lte=today + timedelta(days=7)):
            emit("milestone", title=f"Milestone due: {milestone.title}",
                 entity_type="goal_milestone", entity_id=milestone.id,
                 url=f"/goals/{milestone.goal_id}",
                 data={"due_date": milestone.due_date.isoformat()},
                 dedupe_key=f"goal_milestone:{milestone.id}:"
                            f"{milestone.due_date.isoformat()}")
        from modules.projects.infrastructure.models import (
            Milestone as ProjectMilestone)
        horizon = now + timedelta(days=7)
        for milestone in ProjectMilestone.objects.for_owner(owner).exclude(
                status__in=("completed", "cancelled")).filter(
                due_date__isnull=False, due_date__lte=horizon):
            emit("milestone", title=f"Milestone due: {milestone.title}",
                 entity_type="milestone", entity_id=milestone.id,
                 url=f"/projects/{milestone.project_id}",
                 data={"due_date": milestone.due_date.isoformat()},
                 dedupe_key=f"milestone:{milestone.id}:"
                            f"{milestone.due_date.date().isoformat()}")

    # Birthdays today / within 7 days (Gregorian month/day; Jalali label).
    from modules.people.infrastructure.models import Contact
    for contact in Contact.objects.for_owner(owner).filter(
            birthday__isnull=False, archived_at__isnull=True):
        try:
            occurrence = contact.birthday.replace(year=today.year)
        except ValueError:  # Feb 29
            occurrence = contact.birthday.replace(year=today.year, day=28)
        if occurrence < today:
            try:
                occurrence = occurrence.replace(year=today.year + 1)
            except ValueError:
                occurrence = occurrence.replace(year=today.year + 1, day=28)
        if occurrence <= today + timedelta(days=7):
            emit("birthday",
                 title=f"Birthday: {contact.display_name}",
                 body=f"{occurrence.isoformat()} "
                      f"({jalali_dict(occurrence)['label_fa']})",
                 entity_type="contact", entity_id=contact.id,
                 url=f"/people/{contact.id}",
                 data={"date": occurrence.isoformat(),
                       "jalali": jalali_dict(occurrence)},
                 dedupe_key=f"birthday:{contact.id}:{occurrence.isoformat()}")

    # Follow-ups due/overdue + contact cadence overdue.
    from modules.people.infrastructure.models import Interaction
    for interaction in Interaction.objects.for_owner(owner).filter(
            follow_up_date__isnull=False, follow_up_date__lte=today):
        emit("follow_up",
             title=f"Follow up: {interaction.contact.display_name}",
             body=interaction.follow_up_notes or interaction.title,
             entity_type="interaction", entity_id=interaction.id,
             url=f"/people/{interaction.contact_id}",
             data={"follow_up_date": interaction.follow_up_date.isoformat()},
             dedupe_key=f"follow_up:{interaction.id}:"
                        f"{interaction.follow_up_date.isoformat()}")
    for contact in Contact.objects.for_owner(owner).filter(
            archived_at__isnull=True, cadence_days__isnull=False):
        info = phase2.contact_cadence(owner, contact, today)
        if info["cadence_status"] == "overdue":
            emit("contact_cadence",
                 title=f"Contact overdue: {contact.display_name}",
                 body=f"Last touch {info['last_touch']}, "
                      f"due {info['next_due']}",
                 entity_type="contact", entity_id=contact.id,
                 url=f"/people/{contact.id}", data=info,
                 dedupe_key=f"cadence:{contact.id}:{today.isoformat()}")

    # Recurring transactions due/overdue (notify; generation is separate).
    from modules.finance.infrastructure.models import RecurringTransaction
    for recurring in RecurringTransaction.objects.for_owner(owner).filter(
            status="active", next_date__lte=today):
        emit("recurring", title=f"Recurring due: {recurring.name}",
             body=f"{recurring.amount} {recurring.currency_code} "
                  f"since {recurring.next_date.isoformat()}",
             entity_type="recurring_transaction", entity_id=recurring.id,
             url=f"/finance/recurring-transactions/{recurring.id}",
             data={"next_date": recurring.next_date.isoformat(),
                   "overdue_days": (today - recurring.next_date).days},
             dedupe_key=f"recurring:{recurring.id}:"
                        f"{recurring.next_date.isoformat()}")
    return counts


def _owners():
    return get_user_model().objects.filter(is_active=True)


@shared_task(name="modules.notifications.tasks.generate_notifications")
def generate_notifications_task(today_iso=None):
    today = date.fromisoformat(today_iso) if today_iso else None
    total = {}
    for owner in _owners():
        for kind, count in generate_notifications(owner, today=today).items():
            total[kind] = total.get(kind, 0) + count
    return {"created": total, "total": sum(total.values())}


@shared_task(name="modules.notifications.tasks.daily_summary")
def daily_summary_task(day_iso=None):
    """Nightly DailySummary for yesterday (or given day), all owners."""
    from modules.relations.application.phase2 import compute_daily_summary
    day = (date.fromisoformat(day_iso) if day_iso
           else timezone.localdate() - timedelta(days=1))
    rows = [str(compute_daily_summary(owner, day).id) for owner in _owners()]
    return {"date": day.isoformat(), "summaries": len(rows)}


@shared_task(name="modules.notifications.tasks.auto_archive")
def auto_archive_task():
    """Auto-archive notes of completed projects + old completed tasks
    when the owner enabled auto_archive_completed (56/60)."""
    from modules.planner.infrastructure.models import Task
    from modules.relations.application.phase2 import (
        auto_archive_project_notes)
    notes = tasks = 0
    for owner in _owners():
        notes += auto_archive_project_notes(owner)
        settings = _settings(owner)
        if settings and settings.auto_archive_completed:
            cutoff = timezone.now() - timedelta(
                days=settings.auto_archive_days or 30)
            tasks += Task.objects.for_owner(owner).filter(
                status="done", completed_at__lt=cutoff).exclude(
                horizon="logbook").update(horizon="logbook")
    return {"notes_archived": notes, "tasks_logbooked": tasks}


@shared_task(name="modules.notifications.tasks.rollover_tasks")
def rollover_tasks_task(today_iso=None):
    from modules.relations.application.phase2 import rollover_tasks
    today = date.fromisoformat(today_iso) if today_iso else None
    return {"rolled_over": sum(rollover_tasks(owner, today)
                               for owner in _owners())}


@shared_task(name="modules.notifications.tasks.generate_recurring")
def generate_recurring_task(as_of_iso=None):
    """Catch-up generate due recurring transactions for all owners (55)."""
    from modules.finance.application.commands import (
        GenerateRecurringTransactionsCommand)
    from modules.finance.application.services import (
        RecurringTransactionService)
    as_of = date.fromisoformat(as_of_iso) if as_of_iso else None
    generated = 0
    for owner in _owners():
        generated += len(RecurringTransactionService().generate_due(
            GenerateRecurringTransactionsCommand(
                owner_id=owner.id, as_of=as_of)))
    return {"generated": generated}


@shared_task(name="modules.notifications.tasks.promote_habit_waitlist")
def promote_habit_waitlist_task():
    """Promote waitlisted habits when a cap slot is free (43)."""
    from modules.habits.infrastructure.models import Habit
    from modules.relations.application.phase2 import enforce_habit_cap
    promoted = 0
    for owner in _owners():
        while not enforce_habit_cap(owner):
            nxt = Habit.objects.for_owner(owner).filter(
                waitlisted=True).order_by("created_at").first()
            if not nxt:
                break
            nxt.waitlisted = False
            nxt.status = "active"
            nxt.save(update_fields=["waitlisted", "status", "updated_at"])
            promoted += 1
    return {"promoted": promoted}


@shared_task(name="modules.notifications.tasks.run_rules")
def run_rules_task(today_iso=None):
    """Phase 4 (59): run the 8 default rules for every owner.

    Idempotent via RuleRun.dedupe_key; safe on a frequent beat.
    """
    from modules.relations.application.phase4 import run_rules
    today = date.fromisoformat(today_iso) if today_iso else None
    total = 0
    per_owner = {}
    for owner in _owners():
        result = run_rules(owner, today=today)
        per_owner[str(owner.id)] = result["total_fired"]
        total += result["total_fired"]
    return {"total_fired": total, "owners": per_owner}


@shared_task(name="modules.notifications.tasks.morning_digest")
def morning_digest_task(day_iso=None):
    """Phase 4 (61): bundle unread notifications into the digest."""
    from modules.relations.application.phase4 import generate_digest
    day = date.fromisoformat(day_iso) if day_iso else None
    generated = 0
    for owner in _owners():
        generated += int(bool(generate_digest(owner, day)["generated"]))
    return {"digests_generated": generated}
