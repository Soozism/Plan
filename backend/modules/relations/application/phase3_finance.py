"""Phase-3 finance: zero-based Rial, envelope goals, sinking funds,
overspend cover (features 50-53).

Defaults (stated in README): money is IRR decimal strings;
unassigned (ready-to-assign) = IRR account balances minus envelope
balances; envelope balance = sum of signed ledger entries; monthly
share spreads the remaining target over the remaining Jalali months
(including the current one), refill envelopes top up to target;
creating an envelope auto-creates this Jalali month's funding task
in the planner (idempotent per month).
"""
from __future__ import annotations

import math
from datetime import date, timedelta
from decimal import Decimal

from django.apps import apps
from django.db.models import Sum
from django.utils import timezone

from modules.relations.application import registry
from modules.relations.application.phase3 import (
    _iso, _money, parse_date)
from shared.domain.exceptions import NotFoundError, ValidationError
from shared.utilities.jalali import from_jalali, jalali_dict, to_jalali


def _m(app, name):
    return apps.get_model(app, name)


def envelope_balance(owner, envelope):
    EnvelopeEntry = _m("finance", "EnvelopeEntry")
    total = EnvelopeEntry.objects.filter(
        owner=owner, envelope=envelope, is_deleted=False).aggregate(
        total=Sum("amount"))["total"]
    return Decimal(total or 0)


def _jalali_months_remaining(save_by, today):
    """Whole Jalali months from today's month through save-by month."""
    if save_by is None:
        return 1
    ty, tm, _ = to_jalali(today)
    sy, sm, _ = to_jalali(save_by)
    months = (sy - ty) * 12 + (sm - tm) + 1
    return max(1, months)


def monthly_share(owner, envelope, today=None, balance=None):
    """Auto monthly funding share (51/52)."""
    today = today or timezone.localdate()
    if envelope.monthly_share_override is not None:
        return Decimal(envelope.monthly_share_override)
    balance = envelope_balance(owner, envelope) if balance is None \
        else balance
    target = Decimal(envelope.target_amount or 0)
    if envelope.kind == "refill":
        refill = Decimal(envelope.refill_amount or target)
        return max(Decimal("0"), refill - balance) \
            if balance < refill else Decimal("0")
    remaining = target - balance
    if remaining <= 0:
        return Decimal("0")
    months = _jalali_months_remaining(envelope.save_by_date, today)
    # Round up to whole Rial so the target is met on time.
    return Decimal(math.ceil(remaining / months))


def envelope_payload(owner, envelope, today=None):
    today = today or timezone.localdate()
    balance = envelope_balance(owner, envelope)
    target = Decimal(envelope.target_amount or 0)
    share = monthly_share(owner, envelope, today, balance)
    months_left = _jalali_months_remaining(envelope.save_by_date, today) \
        if envelope.kind != "refill" else 1
    percent = round(float(balance) / float(target) * 100, 1) if target else 0
    if balance < 0:
        status = "overspent"
    elif target and balance >= target:
        status = "funded"
    elif balance > 0:
        status = "funding"
    else:
        status = "unfunded"
    return {
        "id": str(envelope.id), "type": "envelope",
        "name": envelope.name, "kind": envelope.kind,
        "target_amount": _money(target),
        "balance": _money(balance), "current_amount": _money(balance),
        "remaining": _money(max(Decimal("0"), target - balance)),
        "overspent_amount": _money(max(Decimal("0"), -balance)),
        "percent_funded": percent, "funding_status": status,
        "status": status, "is_overspent": balance < 0,
        "currency_code": envelope.currency_code,
        "refill_amount": _money(envelope.refill_amount)
        if envelope.refill_amount is not None else None,
        "save_by_date": _iso(envelope.save_by_date),
        "jalali_save_by": jalali_dict(envelope.save_by_date)
        if envelope.save_by_date else None,
        "monthly_share": _money(share),
        "monthly_share_override": _money(envelope.monthly_share_override)
        if envelope.monthly_share_override is not None else None,
        "months_remaining": months_left,
        "area": str(envelope.area_id) if envelope.area_id else None,
        "area_id": str(envelope.area_id) if envelope.area_id else None,
        "area_name": envelope.area.name if envelope.area_id else None,
        "area_color": envelope.area.color if envelope.area_id else None,
        "goal_id": str(envelope.goal_id) if envelope.goal_id else None,
        "key_result_id": str(envelope.key_result_id)
        if envelope.key_result_id else None,
        "category_id": str(envelope.category_id)
        if envelope.category_id else None,
        "is_active": envelope.is_active,
        "sort_order": envelope.sort_order,
        "last_funding_task_month": envelope.last_funding_task_month,
        "created_at": _iso(envelope.created_at),
        "updated_at": _iso(envelope.updated_at),
    }


def zero_based(owner, today=None):
    """Zero-based summary: unassigned Rial + envelopes (50)."""
    FinancialAccount, Envelope, Transaction = (
        _m("finance", "FinancialAccount"), _m("finance", "Envelope"),
        _m("finance", "Transaction"))
    today = today or timezone.localdate()
    accounts = FinancialAccount.objects.filter(
        owner=owner, is_deleted=False, is_active=True,
        currency_code="IRR")
    account_total = sum((a.current_balance for a in accounts), Decimal("0"))
    envelopes = [envelope_payload(owner, e, today) for e in
                 Envelope.objects.filter(
                     owner=owner, is_deleted=False, is_active=True)]
    assigned = sum((Decimal(e["balance"]) for e in envelopes), Decimal("0"))
    unassigned = account_total - assigned
    jy, jm, _ = to_jalali(today)
    month_start = from_jalali(jy, jm, 1)
    income_month = Transaction.objects.filter(
        owner=owner, is_deleted=False, transaction_type="income",
        currency_code="IRR", date__gte=month_start,
        date__lte=today).aggregate(total=Sum("amount"))["total"] or 0
    return {
        "currency_code": "IRR", "date": today.isoformat(),
        "jalali": jalali_dict(today),
        "account_total_irr": _money(account_total),
        "assigned_irr": _money(assigned),
        "unassigned_irr": _money(unassigned),
        "ready_to_assign_irr": _money(unassigned),
        "unassigned": _money(unassigned),
        "is_zero_based": unassigned == 0,
        "needs_allocation": unassigned > 0,
        "over_assigned": unassigned < 0,
        "income_this_jalali_month_irr": _money(income_month),
        "monthly_share_total_irr": _money(sum(
            (Decimal(e["monthly_share"]) for e in envelopes), Decimal("0"))),
        "envelopes": envelopes,
        "overspent_envelopes": [e for e in envelopes if e["is_overspent"]],
        "accounts": [{"id": str(a.id), "name": a.name,
                      "balance": _money(a.current_balance),
                      "currency_code": a.currency_code} for a in accounts],
    }


def _resolve_envelope(owner, envelope_id):
    Envelope = _m("finance", "Envelope")
    envelope = Envelope.objects.filter(
        owner=owner, id=envelope_id, is_deleted=False).first()
    if envelope is None:
        raise NotFoundError("envelope not found")
    return envelope


def _entry(owner, envelope, amount, kind, day, note="", transaction=None):
    EnvelopeEntry = _m("finance", "EnvelopeEntry")
    return EnvelopeEntry.objects.create(
        owner=owner, envelope=envelope, amount=amount, kind=kind,
        date=day, note=note, transaction=transaction)


def allocate(owner, data):
    """Allocation flow on income (50): assign unassigned Rial to
    envelopes; total may not exceed ready-to-assign (unless force)."""
    today = parse_date(data.get("date"), default=timezone.localdate())
    allocations = data.get("allocations") or []
    if not allocations and data.get("envelope_id"):
        allocations = [{"envelope_id": data["envelope_id"],
                        "amount": data.get("amount")}]
    if not allocations:
        raise ValidationError("allocations is required")
    transaction = None
    if data.get("transaction_id"):
        Transaction = _m("finance", "Transaction")
        transaction = Transaction.objects.filter(
            owner=owner, id=data["transaction_id"], is_deleted=False).first()
        if transaction is None:
            raise NotFoundError("transaction not found")
    parsed = []
    total = Decimal("0")
    for item in allocations:
        envelope = _resolve_envelope(owner, item.get("envelope_id"))
        amount = Decimal(str(item.get("amount") or 0))
        if amount <= 0:
            raise ValidationError("allocation amount must be positive")
        parsed.append((envelope, amount))
        total += amount
    before = zero_based(owner, today)
    unassigned = Decimal(before["unassigned_irr"])
    if total > unassigned and not data.get("force"):
        raise ValidationError(
            f"Allocating {total} exceeds unassigned {unassigned} IRR")
    entries = []
    for envelope, amount in parsed:
        entry = _entry(owner, envelope, amount, "allocation", today,
                       note=data.get("note") or "تخصیص درآمد",
                       transaction=transaction)
        entries.append({"id": str(entry.id),
                        "envelope_id": str(envelope.id),
                        "amount": _money(amount), "kind": "allocation",
                        "date": today.isoformat()})
    after = zero_based(owner, today)
    return {"allocated_irr": _money(total), "entries": entries,
            "transaction_id": str(transaction.id) if transaction else None,
            "unassigned_before_irr": before["unassigned_irr"],
            "unassigned_after_irr": after["unassigned_irr"],
            "zero_based": after}


def envelope_spend(owner, envelope, data):
    """Record spending from an envelope (may overspend -> cover)."""
    today = parse_date(data.get("date"), default=timezone.localdate())
    amount = Decimal(str(data.get("amount") or 0))
    if amount <= 0:
        raise ValidationError("amount must be positive")
    transaction = None
    if data.get("transaction_id"):
        Transaction = _m("finance", "Transaction")
        transaction = Transaction.objects.filter(
            owner=owner, id=data["transaction_id"], is_deleted=False).first()
        if transaction is None:
            raise NotFoundError("transaction not found")
    entry = _entry(owner, envelope, -amount, "spend", today,
                   note=data.get("note") or "", transaction=transaction)
    payload = envelope_payload(owner, envelope, today)
    return {"entry_id": str(entry.id), "envelope": payload,
            "is_overspent": payload["is_overspent"],
            "overspent_amount": payload["overspent_amount"],
            "zero_based": zero_based(owner, today)}


def envelope_cover(owner, envelope, data):
    """Cover overspend from another envelope, tradeoff shown (53)."""
    today = parse_date(data.get("date"), default=timezone.localdate())
    source = _resolve_envelope(
        owner, data.get("from_envelope_id") or data.get("source_id"))
    if source.id == envelope.id:
        raise ValidationError("Cannot cover from the same envelope")
    balance = envelope_balance(owner, envelope)
    amount = data.get("amount")
    amount = Decimal(str(amount)) if amount is not None else \
        max(Decimal("0"), -balance)
    if amount <= 0:
        raise ValidationError(
            "amount must be positive (envelope is not overspent)")
    source_balance = envelope_balance(owner, source)
    if amount > source_balance and not data.get("force"):
        raise ValidationError(
            f"Source envelope balance {source_balance} < cover {amount}")
    source_share_before = monthly_share(owner, source, today, source_balance)
    _entry(owner, source, -amount, "cover_out", today,
           note=f"پوشش کسری {envelope.name}")
    _entry(owner, envelope, amount, "cover_in", today,
           note=f"پوشش از {source.name}")
    source_after = envelope_payload(owner, source, today)
    target_after = envelope_payload(owner, envelope, today)
    delay_months = 0
    if Decimal(source_after["monthly_share"]) > 0:
        delay_months = math.ceil(
            float(amount) / float(source_after["monthly_share"]))
    return {
        "covered_irr": _money(amount),
        "envelope": target_after, "from_envelope": source_after,
        "tradeoff": {
            "source_name": source.name,
            "source_balance_before": _money(source_balance),
            "source_balance_after": source_after["balance"],
            "source_monthly_share_before": _money(source_share_before),
            "source_monthly_share_after": source_after["monthly_share"],
            "source_percent_funded_after":
                source_after["percent_funded"],
            "estimated_delay_months": delay_months,
            "message": f"{_money(amount)} IRR moved from {source.name} "
                       f"to {envelope.name}; no shame, just a tradeoff."},
        "zero_based": zero_based(owner, today)}


def funding_task(owner, envelope, today=None, *, force=False):
    """Monthly funding task in the planner (51), idempotent per
    Jalali month. Returns (task|None, created)."""
    Task = _m("planner", "Task")
    today = today or timezone.localdate()
    jy, jm, _ = to_jalali(today)
    month_key = f"{jy:04d}-{jm:02d}"
    share = monthly_share(owner, envelope, today)
    if share <= 0:
        return None, False
    if envelope.last_funding_task_month == month_key and not force:
        existing = Task.objects.filter(
            owner=owner, is_deleted=False,
            title__contains=envelope.name,
            description__contains=month_key).first()
        return existing, False
    from modules.relations.application.phase3 import scheduling_tz
    tz = scheduling_tz(owner)
    month_end = from_jalali(jy, jm, 1) + timedelta(days=27)
    # Due by Jalali month end (approx via next month start - 1).
    next_month = from_jalali(jy + (jm == 12), jm % 12 + 1, 1)
    due_day = next_month - timedelta(days=1)
    from datetime import datetime, time
    task = Task.objects.create(
        owner=owner,
        title=f"تأمین پاکت {envelope.name}: {_money(share)} ریال",
        description=f"سهم ماهانه پاکت {envelope.name} برای {month_key} "
                    f"({jalali_dict(today)['month_name']} {jy})",
        status="todo", horizon="anytime", priority="medium",
        due_date=datetime.combine(due_day, time(18, 0), tzinfo=tz),
        estimated_duration=timedelta(minutes=15),
        goal_id=envelope.goal_id)
    envelope.last_funding_task_month = month_key
    envelope.save(update_fields=["last_funding_task_month", "updated_at"])
    # Link task -> envelope (funds) + KR link stays on the envelope.
    from modules.relations.application import services
    try:
        services.create_link(owner, "task", task.id, "envelope",
                             envelope.id, "funds")
    except Exception:
        pass
    return task, True


def create_envelope(owner, data):
    Envelope = _m("finance", "Envelope")
    kind = data.get("kind") or "save_by"
    if kind not in ("refill", "save_by", "sinking", "debt_payoff"):
        raise ValidationError(f"Unknown envelope kind: {kind}")
    if not (data.get("name") or "").strip():
        raise ValidationError("name is required")
    save_by = parse_date(data.get("save_by_date") or data.get("save_by"),
                         jalali=bool(data.get("jalali_save_by")))
    if kind in ("save_by", "sinking", "debt_payoff") and save_by is None \
            and data.get("jalali_year") and data.get("jalali_month"):
        save_by = from_jalali(int(data["jalali_year"]),
                              int(data["jalali_month"]), 1)
    goal = kr = area = category = None
    if data.get("goal_id"):
        goal = registry.resolve(owner, "goal", data["goal_id"])
    if data.get("key_result_id"):
        kr = registry.resolve(owner, "key_result", data["key_result_id"])
        goal = goal or kr.goal
    if data.get("area_id") or data.get("area"):
        area = registry.resolve(owner, "area",
                                data.get("area_id") or data.get("area"))
    if data.get("category_id"):
        category = registry.resolve(owner, "finance_category",
                                    data["category_id"])
    envelope = Envelope.objects.create(
        owner=owner, name=data["name"].strip(), kind=kind,
        target_amount=Decimal(str(data.get("target_amount") or 0)),
        currency_code=(data.get("currency_code") or "IRR").upper(),
        refill_amount=Decimal(str(data["refill_amount"]))
        if data.get("refill_amount") is not None else None,
        save_by_date=save_by,
        monthly_share_override=Decimal(str(data["monthly_share"]))
        if data.get("monthly_share") is not None else None,
        area=area, goal=goal, key_result=kr, category=category,
        sort_order=int(data.get("sort_order") or 0))
    initial = Decimal(str(data.get("initial_amount") or 0))
    if initial:
        _entry(owner, envelope, initial, "allocation",
               timezone.localdate(), note="موجودی اولیه")
    task, created = (None, False)
    if data.get("create_funding_task", True):
        task, created = funding_task(owner, envelope)
    payload = envelope_payload(owner, envelope)
    payload["funding_task"] = {
        "id": str(task.id), "title": task.title,
        "due_date": _iso(task.due_date), "created": created} if task else None
    return envelope, payload
