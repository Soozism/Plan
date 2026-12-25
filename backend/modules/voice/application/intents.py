"""Local voice-command intent parsing (English + Persian patterns).

``parse_intent(text)`` returns a structured intent the client can
preview and confirm before anything is created -- interpreting never
mutates data by itself:

  {"intent": "create_task"|"create_note"|"create_reminder"|"unknown",
   "confidence": 0.0-1.0, "language": "en"|"fa",
   "entities": {"title": str, "content"?: str, "due_text"?: str,
                "due_date"?: ISO date, "priority"?: str},
   "raw_text": str}

Due phrases understood: today/tomorrow (+fa امروز/فردا/پس‌فردا),
weekday names (en), "in N days" / «N روز دیگه». Times are kept as
``due_text`` only; resolving a clock time needs the user's timezone
and is left to the confirming client.
"""
from __future__ import annotations

import re
from datetime import timedelta

from django.utils import timezone

_FA_DIGITS = str.maketrans("۰۱۲۳۴۵۶۷۸۹", "0123456789")
_WEEKDAYS = {
    "monday": 0, "tuesday": 1, "wednesday": 2, "thursday": 3,
    "friday": 4, "saturday": 5, "sunday": 6,
}

_PATTERNS = [
    # (intent, regex with named group "title")
    ("create_reminder", re.compile(
        r"^(?:remind me(?: to)?|set (?:a )?reminder(?: to| for)?)\s+(?P<title>.+)$",
        re.IGNORECASE)),
    ("create_reminder", re.compile(
        r"^(?:یادم بنداز|یادآوری کن|یادآوری بذار|یادآوری بگذار)\s*(?:که)?\s*(?P<title>.+)$")),
    ("create_task", re.compile(
        r"^(?:create|add|new)\s+(?:a\s+)?task(?:\s*[:\-])?\s*(?P<title>.+)$",
        re.IGNORECASE)),
    ("create_task", re.compile(
        r"^(?:یه|یک)?\s*تسک\s+(?:بساز|اضافه کن|درست کن)\s*[:\-]?\s*(?P<title>.+)$")),
    ("create_task", re.compile(
        r"^تسک[:\-]\s*(?P<title>.+)$")),
    ("create_task", re.compile(
        r"^(?:کار|وظیفه)\s+(?:بساز|اضافه کن)\s*[:\-]?\s*(?P<title>.+)$")),
    ("create_note", re.compile(
        r"^(?:create|add|take|new)\s+(?:a\s+)?note(?:\s*[:\-])?\s*(?P<title>.+)$",
        re.IGNORECASE)),
    ("create_note", re.compile(
        r"^(?:یه|یک)?\s*یادداشت\s+(?:بنویس|بساز|اضافه کن|ثبت کن)\s*[:\-]?\s*(?P<title>.+)$")),
    ("create_note", re.compile(
        r"^یادداشت[:\-]\s*(?P<title>.+)$")),
]


def _extract_due(title: str):
    """Pull a trailing/embedded due phrase out of ``title``.

    Returns (clean_title, due_date_or_None, due_text_or_None).
    """
    today = timezone.localdate()
    lowered = title.lower()
    checks = [
        (r"\bday after tomorrow\b|پس‌فردا|پس فردا", 2),
        (r"\btomorrow\b|فردا", 1),
        (r"\btoday\b|امروز", 0),
    ]
    for pattern, offset in checks:
        match = re.search(pattern, lowered)
        if match:
            clean = (title[:match.start()] + title[match.end():])
            clean = re.sub(r"\s+(for|on|by|تا|برای)\s*$", "", clean.strip())
            clean = re.sub(r"\s+", " ", clean).strip(" ,،")
            return clean, today + timedelta(days=offset), match.group(0)

    match = re.search(r"\bin\s+(\d+)\s+days?\b", lowered)
    if not match:
        match = re.search(r"(\d+)\s*روز\s*(?:دیگه|دیگر|بعد)", title.translate(_FA_DIGITS))
    if match:
        offset = int(match.group(1))
        clean = (title[:match.start()] + title[match.end():])
        clean = re.sub(r"\s+", " ", clean).strip(" ,،")
        return clean, today + timedelta(days=offset), match.group(0)

    for name, weekday in _WEEKDAYS.items():
        match = re.search(rf"\b(?:on\s+)?{name}\b", lowered)
        if match:
            offset = (weekday - today.weekday()) % 7 or 7
            clean = (title[:match.start()] + title[match.end():])
            clean = re.sub(r"\s+", " ", clean).strip(" ,،")
            return clean, today + timedelta(days=offset), match.group(0)
    return title.strip(), None, None


def _extract_priority(title: str):
    lowered = title.lower()
    for keyword, priority in [
        ("urgent", "urgent"), ("فوری", "urgent"),
        ("high priority", "high"), ("اولویت بالا", "high"),
        ("low priority", "low"), ("اولویت پایین", "low"),
    ]:
        if keyword in lowered:
            clean = re.sub(re.escape(keyword), "", title, flags=re.IGNORECASE)
            clean = re.sub(r"\s+", " ", clean).strip(" ,،")
            return clean, priority
    return title, None


def parse_intent(text: str) -> dict:
    raw = (text or "").strip()
    language = "fa" if re.search(r"[\u0600-\u06FF]", raw) else "en"
    for intent, pattern in _PATTERNS:
        match = pattern.match(raw)
        if not match:
            continue
        title = match.group("title").strip()
        title, due_date, due_text = _extract_due(title)
        title, priority = _extract_priority(title)
        entities = {"title": title}
        if intent == "create_note":
            entities["content"] = title
        if due_date is not None:
            entities["due_date"] = due_date.isoformat()
            entities["due_text"] = due_text
        if priority:
            entities["priority"] = priority
        return {
            "intent": intent,
            "confidence": 0.9 if title else 0.5,
            "language": language,
            "entities": entities,
            "raw_text": raw,
        }
    return {
        "intent": "unknown",
        "confidence": 0.0,
        "language": language,
        "entities": {"title": raw},
        "raw_text": raw,
    }
