"""Phase-3 capture + conversion (features 58, 63).

Deterministic rules only (no AI dependency): mentions ``[[...]]``,
Jalali/Gregorian dates (Persian digits ok), Rial/Toman amounts
(هزار/میلیون/میلیارد multipliers), and keyword classification.
"""
from __future__ import annotations

import re
from datetime import datetime, time, timedelta
from decimal import Decimal

from django.apps import apps
from django.utils import timezone

from modules.relations.application import registry, services
from modules.relations.application.phase3 import (
    FA_DIGITS, _iso, _money, parse_date, scheduling_tz)
from shared.domain.exceptions import NotFoundError, ValidationError
from shared.utilities.jalali import jalali_dict

CLASSIFICATION_RULES = [
    {"kind": "expense", "rule": "amount + خرج/خرید/پرداخت/هزینه or "
     "amount with تومان/ریال and no task verb"},
    {"kind": "task", "rule": "باید/انجام/ارسال/پیگیری/تماس بگیر/todo "
     "or a date with an action verb"},
    {"kind": "event", "rule": "جلسه/قرار/ملاقات/meeting + date/time"},
    {"kind": "person", "rule": "phone/email present, or شخص/مخاطب"},
    {"kind": "project", "rule": "پروژه/project keyword"},
    {"kind": "note", "rule": "default: free text with no stronger signal"},
]

_AMOUNT_RE = re.compile(
    r"(\d[\d,٬]*)\s*(میلیارد|میلیون|هزار)?\s*(تومان|ریال|IRR|Toman)?",
    re.IGNORECASE)
_MULTIPLIERS = {"هزار": 1_000, "میلیون": 1_000_000,
                "میلیارد": 1_000_000_000}
_DATE_RE = re.compile(r"(\d{4})[-/](\d{1,2})[-/](\d{1,2})")
_TIME_RE = re.compile(r"\b([01]?\d|2[0-3]):([0-5]\d)\b")
_PHONE_RE = re.compile(r"(\+?\d[\d\s-]{8,}\d)")
_EMAIL_RE = re.compile(r"[\w.+-]+@[\w-]+\.[\w.]+")


def parse_text(owner, text):
    """Extract mention/date/time/amount/phone/email from free text."""
    raw = text or ""
    normalized = raw.translate(FA_DIGITS)
    mentions = []
    for mention_type, title in services.parse_mentions(raw):
        resolved = registry.find_by_title(owner, title, mention_type)
        mentions.append({
            "title": title, "mention_type": mention_type,
            "resolved": registry.ref_of(resolved[0], resolved[1])
            if resolved else None})
    parsed_date = None
    date_match = _DATE_RE.search(normalized)
    if date_match:
        try:
            parsed_date = parse_date(date_match.group(0))
        except ValidationError:
            parsed_date = None
    # Relative Jalali-friendly words.
    today = timezone.localdate()
    if parsed_date is None:
        if "فردا" in raw or "tomorrow" in normalized.lower():
            parsed_date = today + timedelta(days=1)
        elif "امروز" in raw or "today" in normalized.lower():
            parsed_date = today
        elif "هفته بعد" in raw or "next week" in normalized.lower():
            parsed_date = today + timedelta(days=7)
    time_match = _TIME_RE.search(normalized)
    amount_irr = None
    amount_raw = None
    for match in _AMOUNT_RE.finditer(normalized):
        number, multiplier, currency = match.groups()
        if not multiplier and not currency:
            continue  # bare numbers are not money
        value = Decimal(number.replace(",", "").replace("٬", ""))
        value *= _MULTIPLIERS.get(multiplier, 1)
        if currency and currency.lower() in ("تومان", "toman"):
            value *= 10  # Toman -> Rial
        amount_irr = value
        amount_raw = match.group(0).strip()
        break
    email = _EMAIL_RE.search(normalized)
    phone = None
    for match in _PHONE_RE.finditer(normalized):
        digits = re.sub(r"\D", "", match.group(1))
        if 10 <= len(digits) <= 15:
            phone = match.group(1).strip()
            break
    return {
        "mentions": mentions,
        "date": parsed_date.isoformat() if parsed_date else None,
        "jalali_date": jalali_dict(parsed_date) if parsed_date else None,
        "time": time_match.group(0) if time_match else None,
        "amount_irr": _money(amount_irr) if amount_irr is not None else None,
        "amount_raw": amount_raw,
        "email": email.group(0) if email else None,
        "phone": phone,
    }


def classify(text, parsed):
    """Deterministic triage classification (63)."""
    lowered = (text or "").lower()
    has_amount = parsed.get("amount_irr") is not None
    if parsed.get("email") or parsed.get("phone") or \
            any(k in lowered for k in ("مخاطب", "شخص جدید", "contact")):
        return "person"
    if any(k in lowered for k in ("جلسه", "قرار", "ملاقات", "meeting")) \
            and (parsed.get("date") or parsed.get("time")):
        return "event"
    if has_amount and any(k in lowered for k in (
            "خرج", "خرید", "پرداخت", "هزینه", "expense", "paid", "buy")):
        return "expense"
    if any(k in lowered for k in ("پروژه", "project")) and not any(
            k in lowered for k in ("باید", "انجام")):
        return "project"
    if any(k in lowered for k in (
            "باید", "انجام", "ارسال", "پیگیری", "تماس بگیر", "todo",
            "یادم باشه", "چک کن")) or (parsed.get("date") and has_amount
                                      is False and len(lowered) < 120):
        return "task"
    if has_amount:
        return "expense"
    return "note"


def capture_payload(item):
    return {"id": str(item.id), "text": item.text, "kind": item.kind,
            "suggested_kind": item.kind, "status": item.status,
            "source": item.source, "parsed": item.parsed,
            "converted_type": item.converted_type,
            "converted_id": str(item.converted_id)
            if item.converted_id else None,
            "created_at": _iso(item.created_at),
            "updated_at": _iso(item.updated_at)}


def create_capture(owner, data):
    CaptureItem = apps.get_model("core", "CaptureItem")
    text = (data.get("text") or "").strip()
    if not text:
        raise ValidationError("text is required")
    parsed = parse_text(owner, text)
    kind = data.get("kind") or classify(text, parsed)
    item = CaptureItem.objects.create(
        owner=owner, text=text, kind=kind,
        source=data.get("source") or "manual", parsed=parsed)
    return item


def _clean_title(text, parsed):
    title = re.sub(r"\[\[[^\]]+\]\]", "", text or "")
    title = _DATE_RE.sub("", title.translate(FA_DIGITS))
    title = re.sub(r"\s+", " ", title).strip(" -:،")
    return (title or text or "بدون عنوان")[:500]


def create_entity(owner, target_type, text, parsed, data):
    """Create task/project/person/expense/event/note from capture or
    note text with parsed prefill (58/63). Returns (type, obj, extra)."""
    target_type = {"contact": "person", "transaction": "expense"}.get(
        target_type, target_type)
    title = data.get("title") or _clean_title(text, parsed)
    day = parse_date(data.get("date") or parsed.get("date"))
    tz = scheduling_tz(owner)
    mentions = [m["resolved"] for m in parsed.get("mentions", [])
                if m.get("resolved")]
    project_id = data.get("project_id") or next(
        (m["id"] for m in mentions if m["type"] == "project"), None)
    goal_id = data.get("goal_id") or next(
        (m["id"] for m in mentions if m["type"] == "goal"), None)
    contact_id = data.get("contact_id") or next(
        (m["id"] for m in mentions if m["type"] == "contact"), None)

    if target_type == "task":
        Task = apps.get_model("planner", "Task")
        due = None
        if day:
            hour = 18
            if parsed.get("time"):
                hour = int(parsed["time"].split(":")[0])
            due = datetime.combine(day, time(hour, 0), tzinfo=tz)
        task = Task.objects.create(
            owner=owner, title=title, description=data.get("description")
            or text, status="todo",
            horizon=data.get("horizon") or ("today" if day ==
                                            timezone.localdate()
                                            else "inbox"),
            priority=data.get("priority") or "medium", due_date=due,
            project_id=project_id, goal_id=goal_id)
        if contact_id:
            services.create_link(owner, "task", task.id, "contact",
                                 contact_id, "involves")
        return "task", task, {"title": task.title,
                              "due_date": _iso(task.due_date),
                              "jalali_due": jalali_dict(day) if day else None}
    if target_type == "project":
        Project = apps.get_model("projects", "Project")
        project = Project.objects.create(
            owner=owner, name=title[:500],
            description=data.get("description") or text,
            outcome=data.get("outcome") or "",
            target_date=datetime.combine(day, time(18, 0), tzinfo=tz)
            if day else None,
            area_id=data.get("area_id"))
        return "project", project, {"title": project.name}
    if target_type == "person":
        Contact = apps.get_model("people", "Contact")
        parts = title.split()
        contact = Contact.objects.create(
            owner=owner, first_name=data.get("first_name")
            or (parts[0] if parts else title),
            last_name=data.get("last_name")
            or " ".join(parts[1:]),
            email=data.get("email") or parsed.get("email") or "",
            phone=data.get("phone") or parsed.get("phone") or "",
            birthday=day if data.get("birthday") else None,
            description=text)
        return "contact", contact, {"title": registry.title_of(
            "contact", contact)}
    if target_type == "expense":
        FinancialAccount = apps.get_model("finance", "FinancialAccount")
        Transaction = apps.get_model("finance", "Transaction")
        amount = data.get("amount") or parsed.get("amount_irr")
        if amount is None:
            raise ValidationError(
                "amount is required (none parsed from text)")
        account = None
        if data.get("account_id"):
            account = FinancialAccount.objects.filter(
                owner=owner, id=data["account_id"],
                is_deleted=False).first()
            if account is None:
                raise NotFoundError("account not found")
        else:
            account = FinancialAccount.objects.filter(
                owner=owner, is_deleted=False, is_active=True,
                currency_code="IRR").order_by("sort_order").first()
        if account is None:
            raise ValidationError(
                "account_id is required (no IRR account exists)")
        tx = Transaction.objects.create(
            owner=owner, account=account, amount=Decimal(str(amount)),
            currency_code="IRR", transaction_type="expense",
            date=day or timezone.localdate(), description=title[:500],
            notes=text, project_id=project_id, goal_id=goal_id,
            contact_id=contact_id)
        account.current_balance -= tx.amount
        account.save(update_fields=["current_balance", "updated_at"])
        return "transaction", tx, {"title": tx.description,
                                   "amount": _money(tx.amount),
                                   "currency_code": "IRR",
                                   "account_id": str(account.id)}
    if target_type == "event":
        CalendarEvent = apps.get_model("planner", "CalendarEvent")
        if day is None:
            raise ValidationError("date is required for an event")
        hour, minute = 9, 0
        if parsed.get("time"):
            hour, minute = (int(p) for p in parsed["time"].split(":"))
        start = datetime.combine(day, time(hour, minute), tzinfo=tz)
        event = CalendarEvent.objects.create(
            owner=owner, title=title, description=text, start=start,
            end=start + timedelta(hours=1))
        if contact_id:
            event.contacts.add(contact_id)
        return "event", event, {"title": event.title,
                                "start": _iso(event.start)}
    if target_type == "note":
        Note = apps.get_model("notes", "Note")
        note = Note.objects.create(
            owner=owner, title=title, content=text, para_bucket="inbox",
            project_id=project_id, area_id=data.get("area_id"))
        return "note", note, {"title": note.title}
    raise ValidationError(f"Unknown target_type: {target_type}")


def convert_note(owner, note, data):
    """One-click note inbox conversion (58)."""
    text = "\n".join(p for p in (note.title, note.content) if p)
    parsed = parse_text(owner, text)
    target_type = data.get("target_type") or data.get("kind") or \
        classify(text, parsed)
    if target_type == "note":
        target_type = "task"
    entity_type, obj, extra = create_entity(
        owner, target_type, text, parsed,
        {**data, "title": data.get("title") or note.title or None,
         "project_id": data.get("project_id") or (
             str(note.project_id) if note.project_id else None),
         "area_id": data.get("area_id") or (
             str(note.area_id) if note.area_id else None)})
    services.create_link(owner, "note", note.id, entity_type, obj.id,
                         "related")
    if data.get("archive_note", True):
        note.archived_at = timezone.now()
        note.para_bucket = "archive"
        note.save(update_fields=["archived_at", "para_bucket", "updated_at"])
    return {"note_id": str(note.id), "target_type": target_type,
            "converted_type": entity_type, "converted_id": str(obj.id),
            "entity": {**registry.ref_of(entity_type, obj), **extra},
            "parsed": parsed, "note_archived": bool(note.archived_at)}


def triage_capture(owner, item, data):
    """Inbox triage: convert / dismiss / reclassify (63)."""
    action = data.get("action") or "convert"
    if action in ("classify", "classified"):  # frontend spelling
        action = "convert"
    if action == "dismiss":
        item.status = "dismissed"
        item.save(update_fields=["status", "updated_at"])
        return {"capture": capture_payload(item), "action": action}
    if action == "reclassify":
        item.kind = data.get("kind") or item.kind
        item.status = "triaged"
        item.save(update_fields=["kind", "status", "updated_at"])
        return {"capture": capture_payload(item), "action": action}
    if action != "convert":
        raise ValidationError(f"Unknown triage action: {action}")
    parsed = item.parsed or parse_text(owner, item.text)
    target_type = data.get("target_type") or data.get("kind") or item.kind
    entity_type, obj, extra = create_entity(
        owner, target_type, item.text, parsed, data)
    item.status = "converted"
    item.converted_type = entity_type
    item.converted_id = obj.id
    item.save(update_fields=["status", "converted_type", "converted_id",
                             "updated_at"])
    return {"capture": capture_payload(item), "action": action,
            "converted_type": entity_type, "converted_id": str(obj.id),
            "entity": {**registry.ref_of(entity_type, obj), **extra},
            "parsed": parsed}
