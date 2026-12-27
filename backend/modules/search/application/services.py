"""Global search (BR-04): grouped, owner-scoped, across modules.

Result item shape: {id, type, title, subtitle, url, updated_at}.
``url`` is the frontend route for the entity. Matching is icontains on
the obvious text fields per type (no FTS index yet).
"""
from __future__ import annotations

from django.db.models import Q

ALL_TYPES = (
    "task", "project", "contact", "note", "goal", "habit",
    # Phase 2 (65): finance / event / attachment / interaction + more.
    "transaction", "event", "attachment", "interaction",
    "budget", "payee", "account", "journal_entry",
    "recurring_transaction", "reconciliation", "contact_event",
    "project_node", "milestone", "key_result", "area",
)
TYPE_ALIASES = {
    "finance": "transaction", "transactions": "transaction",
    "events": "event", "calendar_event": "event",
    "attachments": "attachment", "interactions": "interaction",
    "budgets": "budget", "payees": "payee", "accounts": "account",
    "journal": "journal_entry", "recurring": "recurring_transaction",
}


def _item(entity_type, obj, title, subtitle, url):
    return {
        "id": str(obj.id),
        "type": entity_type,
        "entity_type": entity_type,
        "title": title or "",
        "subtitle": subtitle or "",
        "url": url,
        "updated_at": obj.updated_at.isoformat() if obj.updated_at else None,
    }


def _tasks(owner, q):
    from modules.planner.infrastructure.models import Task

    qs = Task.objects.for_owner(owner).filter(
        Q(title__icontains=q) | Q(description__icontains=q)
    ).order_by("-updated_at")
    return qs, lambda t: _item(
        "task", t, t.title,
        f"{t.status} · {t.priority}" + (
            f" · due {t.due_date.date().isoformat()}" if t.due_date else ""
        ),
        f"/planner/tasks/{t.id}",
    )


def _projects(owner, q):
    from modules.projects.infrastructure.models import Project

    qs = Project.objects.for_owner(owner).filter(
        Q(name__icontains=q) | Q(description__icontains=q)
    ).order_by("-updated_at")
    return qs, lambda p: _item(
        "project", p, p.name, p.status, f"/projects/{p.id}"
    )


def _contacts(owner, q):
    from modules.people.infrastructure.models import Contact

    qs = Contact.objects.for_owner(owner).filter(
        Q(first_name__icontains=q) | Q(last_name__icontains=q)
        | Q(display_name__icontains=q) | Q(email__icontains=q)
        | Q(phone__icontains=q) | Q(description__icontains=q)
    ).order_by("-updated_at")
    return qs, lambda c: _item(
        "contact", c, str(c), c.email or c.phone, f"/people/{c.id}"
    )


def _notes(owner, q):
    from modules.notes.infrastructure.models import Note

    qs = Note.objects.for_owner(owner).filter(
        Q(title__icontains=q) | Q(content__icontains=q)
    ).order_by("-updated_at")
    return qs, lambda n: _item(
        "note", n, n.title or "(untitled)",
        (n.content or "")[:120], f"/notes/{n.id}",
    )


def _goals(owner, q):
    from modules.goals.infrastructure.models import Goal

    qs = Goal.objects.for_owner(owner).filter(
        Q(title__icontains=q) | Q(description__icontains=q)
    ).order_by("-updated_at")
    return qs, lambda g: _item("goal", g, g.title, g.status, f"/goals/{g.id}")


def _habits(owner, q):
    from modules.habits.infrastructure.models import Habit

    qs = Habit.objects.for_owner(owner).filter(
        Q(title__icontains=q) | Q(description__icontains=q)
    ).order_by("-updated_at")
    return qs, lambda h: _item(
        "habit", h, h.title, h.status, f"/habits/{h.id}"
    )



def _areas(owner, q):
    from modules.core.infrastructure.models import Area
    qs = Area.objects.for_owner(owner).filter(
        Q(name__icontains=q) | Q(description__icontains=q)
    ).order_by("-updated_at")
    return qs, lambda a: _item(
        "area", a, a.name,
        "archived" if a.archived else "area", f"/areas/{a.id}")


def _transactions(owner, q):
    from modules.finance.infrastructure.models import Transaction
    qs = Transaction.objects.for_owner(owner).filter(
        Q(description__icontains=q) | Q(notes__icontains=q)
        | Q(payee__name__icontains=q) | Q(category__name__icontains=q)
        | Q(project__name__icontains=q) | Q(goal__title__icontains=q)
        | Q(contact__display_name__icontains=q)
        | Q(reference_type__icontains=q)
    ).select_related("payee", "category", "project").distinct(
    ).order_by("-updated_at")
    return qs, lambda x: _item(
        "transaction", x,
        x.description or (x.payee.name if x.payee_id else "Transaction"),
        f"{x.transaction_type} {x.amount} {x.currency_code} · {x.date}",
        f"/finance/transactions/{x.id}")


def _events(owner, q):
    from modules.planner.infrastructure.models import CalendarEvent
    qs = CalendarEvent.objects.for_owner(owner).filter(
        Q(title__icontains=q) | Q(description__icontains=q)
        | Q(location__icontains=q)
        | Q(contacts__display_name__icontains=q)
    ).distinct().order_by("-updated_at")
    return qs, lambda e: _item(
        "event", e, e.title,
        f"{e.event_type} · {e.start.isoformat()}" + (
            f" · {e.location}" if e.location else ""),
        f"/planner/calendar/{e.id}")


def _attachments(owner, q):
    from modules.attachments.infrastructure.models import Attachment
    qs = Attachment.objects.for_owner(owner).filter(
        Q(filename__icontains=q) | Q(description__icontains=q)
        | Q(content_type__icontains=q) | Q(entity_type__icontains=q)
    ).order_by("-updated_at")
    return qs, lambda a: _item(
        "attachment", a, a.filename,
        f"{a.content_type} · {a.entity_type or 'unattached'}",
        f"/attachments/{a.id}")


def _interactions(owner, q):
    from modules.people.infrastructure.models import Interaction
    qs = Interaction.objects.for_owner(owner).filter(
        Q(title__icontains=q) | Q(description__icontains=q)
        | Q(contact__display_name__icontains=q)
        | Q(follow_up_notes__icontains=q)
    ).select_related("contact").distinct().order_by("-updated_at")
    return qs, lambda i: _item(
        "interaction", i, i.title,
        f"{i.interaction_type} · {i.contact.display_name}",
        f"/people/{i.contact_id}")


def _budgets(owner, q):
    from modules.finance.infrastructure.models import Budget
    qs = Budget.objects.for_owner(owner).filter(
        Q(name__icontains=q) | Q(description__icontains=q)
        | Q(category__name__icontains=q) | Q(project__name__icontains=q)
        | Q(goal__title__icontains=q)
    ).distinct().order_by("-updated_at")
    return qs, lambda b: _item(
        "budget", b, b.name,
        f"{b.amount} {b.currency_code} · {b.period}",
        f"/finance/budgets/{b.id}")


def _payees(owner, q):
    from modules.finance.infrastructure.models import Payee
    qs = Payee.objects.for_owner(owner).filter(
        Q(name__icontains=q) | Q(email__icontains=q)
        | Q(phone__icontains=q) | Q(notes__icontains=q)
        | Q(contact__display_name__icontains=q)
    ).distinct().order_by("-updated_at")
    return qs, lambda x: _item(
        "payee", x, x.name, x.email or x.phone,
        f"/finance/payees/{x.id}")


def _accounts(owner, q):
    from modules.finance.infrastructure.models import FinancialAccount
    qs = FinancialAccount.objects.for_owner(owner).filter(
        Q(name__icontains=q) | Q(description__icontains=q)
    ).order_by("-updated_at")
    return qs, lambda a: _item(
        "account", a, a.name,
        f"{a.current_balance} {a.currency_code}",
        f"/finance/accounts/{a.id}")


def _journal_entries(owner, q):
    from modules.finance.infrastructure.models import JournalEntry
    qs = JournalEntry.objects.for_owner(owner).filter(
        Q(description__icontains=q) | Q(entry_number__icontains=q)
        | Q(reference_type__icontains=q)
    ).order_by("-updated_at")
    return qs, lambda e: _item(
        "journal_entry", e, e.description or e.entry_number,
        f"{e.status} · {e.date}", f"/finance/journal-entries/{e.id}")


def _recurring(owner, q):
    from modules.finance.infrastructure.models import RecurringTransaction
    qs = RecurringTransaction.objects.for_owner(owner).filter(
        Q(name__icontains=q) | Q(description__icontains=q)
        | Q(payee__name__icontains=q) | Q(project__name__icontains=q)
    ).distinct().order_by("-updated_at")
    return qs, lambda r: _item(
        "recurring_transaction", r, r.name,
        f"{r.amount} {r.currency_code} · next {r.next_date}",
        f"/finance/recurring-transactions/{r.id}")


def _reconciliations(owner, q):
    from modules.finance.infrastructure.models import Reconciliation
    qs = Reconciliation.objects.for_owner(owner).filter(
        Q(notes__icontains=q) | Q(account__name__icontains=q)
        | Q(status__icontains=q)
    ).distinct().order_by("-updated_at")
    return qs, lambda r: _item(
        "reconciliation", r, f"Reconciliation {r.statement_date}",
        f"{r.status} · {r.account.name}",
        f"/finance/reconciliations/{r.id}")


def _contact_events(owner, q):
    from modules.people.infrastructure.models import ContactEvent
    qs = ContactEvent.objects.for_owner(owner).filter(
        Q(title__icontains=q) | Q(description__icontains=q)
        | Q(location__icontains=q)
        | Q(contact__display_name__icontains=q)
    ).distinct().order_by("-updated_at")
    return qs, lambda e: _item(
        "contact_event", e, e.title,
        f"{e.event_type} · {e.contact.display_name}",
        f"/people/{e.contact_id}")


def _project_nodes(owner, q):
    from modules.projects.infrastructure.models import ProjectNode
    qs = ProjectNode.objects.for_owner(owner).filter(
        Q(name__icontains=q) | Q(description__icontains=q)
    ).order_by("-updated_at")
    return qs, lambda n: _item(
        "project_node", n, n.name, getattr(n, "workflow_stage", ""),
        f"/projects/{n.project_id}")


def _milestones(owner, q):
    from modules.projects.infrastructure.models import Milestone
    qs = Milestone.objects.for_owner(owner).filter(
        Q(title__icontains=q) | Q(description__icontains=q)
    ).order_by("-updated_at")
    return qs, lambda m: _item(
        "milestone", m, m.title, m.status, f"/projects/{m.project_id}")


def _key_results(owner, q):
    from modules.goals.infrastructure.models import KeyResult
    qs = KeyResult.objects.for_owner(owner).filter(
        Q(title__icontains=q) | Q(description__icontains=q)
    ).order_by("-updated_at")
    return qs, lambda k: _item(
        "key_result", k, k.title,
        f"{k.current_value}/{k.target_value} {k.unit}",
        f"/goals/{k.goal_id}")

_SEARCHERS = {
    "task": _tasks,
    "project": _projects,
    "contact": _contacts,
    "note": _notes,
    "goal": _goals,
    "habit": _habits,
    "transaction": _transactions,
    "event": _events,
    "attachment": _attachments,
    "interaction": _interactions,
    "budget": _budgets,
    "payee": _payees,
    "account": _accounts,
    "journal_entry": _journal_entries,
    "recurring_transaction": _recurring,
    "reconciliation": _reconciliations,
    "contact_event": _contact_events,
    "project_node": _project_nodes,
    "milestone": _milestones,
    "key_result": _key_results,
    "area": _areas,
}



def _score(item, query):
    q = query.lower()
    title = (item.get("title") or "").lower()
    subtitle = (item.get("subtitle") or "").lower()
    if title == q:
        score = 100
    elif title.startswith(q):
        score = 80
    elif q in title:
        score = 60
    elif q in subtitle:
        score = 30
    else:
        score = 10
    return score


def search(owner, query: str, types=None, *, page=1, page_size=20) -> dict:
    """Grouped results (back-compat) + flat ranked ``results`` (65).

    Rank: exact title 100 > title prefix 80 > title contains 60 >
    subtitle contains 30 > other field 10; ties by updated_at desc.
    ``page``/``page_size`` slice each group and the ranked list.
    """
    query = (query or "").strip()
    normalized = [TYPE_ALIASES.get(t, t) for t in (types or ALL_TYPES)]
    selected = [t for t in normalized if t in _SEARCHERS]
    groups = []
    ranked = []
    grand_total = 0
    offset = (page - 1) * page_size
    for entity_type in selected:
        if not query:
            groups.append({"type": entity_type, "total": 0, "items": []})
            continue
        qs, render = _SEARCHERS[entity_type](owner, query)
        total = qs.count()
        # Rank within a bounded candidate window per type.
        candidates = [render(obj) for obj in qs[:max(page_size * 5, 50)]]
        for item in candidates:
            item["score"] = _score(item, query)
        candidates.sort(
            key=lambda i: (i["score"], i["updated_at"] or ""),
            reverse=True)
        ranked.extend(candidates)
        groups.append({
            "type": entity_type, "total": total,
            "items": candidates[offset:offset + page_size]})
        grand_total += total
    ranked.sort(key=lambda i: (i["score"], i["updated_at"] or ""),
                reverse=True)
    results = ranked[offset:offset + page_size]
    for index, item in enumerate(results):
        item["rank"] = offset + index + 1
    return {"query": query, "total": grand_total, "groups": groups,
            "results": results, "types": selected}
