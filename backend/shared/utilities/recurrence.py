"""
Recurrence utilities for Personal OS.
"""
import uuid
from datetime import datetime, timedelta, date
from typing import Generator
import pytz
from icalendar import vRecur
from dateutil.rrule import rrule, DAILY, WEEKLY, MONTHLY, YEARLY, rrulestr
from dateutil.rrule import MO, TU, WE, TH, FR, SA, SU
from shared.domain.value_objects import Timezone


WEEKDAY_MAP = {
    "MO": MO, "TU": TU, "WE": WE, "TH": TH,
    "FR": FR, "SA": SA, "SU": SU,
}


def parse_rrule(rrule_str: str, dtstart: datetime) -> rrule:
    """Parse RRULE string into dateutil rrule object."""
    return rrulestr(rrule_str, dtstart=dtstart)


def build_rrule(
    freq: str,
    interval: int = 1,
    byweekday: list[str] | None = None,
    bymonthday: list[int] | None = None,
    bymonth: list[int] | None = None,
    count: int | None = None,
    until: datetime | None = None,
) -> str:
    """Build RRULE string from components."""
    parts = [f"FREQ={freq.upper()}"]
    if interval > 1:
        parts.append(f"INTERVAL={interval}")
    if byweekday:
        parts.append(f"BYDAY={','.join(byweekday)}")
    if bymonthday:
        parts.append(f"BYMONTHDAY={','.join(map(str, bymonthday))}")
    if bymonth:
        parts.append(f"BYMONTH={','.join(map(str, bymonth))}")
    if count:
        parts.append(f"COUNT={count}")
    if until:
        parts.append(f"UNTIL={until.strftime('%Y%m%dT%H%M%SZ')}")
    return ";".join(parts)


def calculate_next_occurrence(
    rrule_str: str,
    dtstart: datetime,
    after: datetime,
    tz: Timezone | None = None,
) -> datetime | None:
    """Calculate next occurrence after a given datetime."""
    try:
        rule = parse_rrule(rrule_str, dtstart)
        if tz:
            after = after.astimezone(tz.tzinfo)
        next_occ = rule.after(after, inc=False)
        if next_occ and tz:
            return next_occ.astimezone(pytz.UTC)
        return next_occ
    except Exception:
        return None


def generate_occurrences(
    rrule_str: str,
    dtstart: datetime,
    tz: Timezone | None = None,
    max_count: int = 100,
) -> Generator[datetime, None, None]:
    """Generate occurrences up to max_count."""
    try:
        rule = parse_rrule(rrule_str, dtstart)
        count = 0
        for occ in rule:
            if count >= max_count:
                break
            if tz:
                occ = occ.astimezone(pytz.UTC)
            yield occ
            count += 1
    except Exception:
        return


def get_occurrences_in_range(
    rrule_str: str,
    dtstart: datetime,
    range_start: datetime,
    range_end: datetime,
    tz: Timezone | None = None,
) -> list[datetime]:
    """Get all occurrences within a date range."""
    rule = parse_rrule(rrule_str, dtstart)
    if tz:
        range_start = range_start.astimezone(tz.tzinfo)
        range_end = range_end.astimezone(tz.tzinfo)
    return list(rule.between(range_start, range_end, inc=True))


def expand_recurrence_exceptions(
    rrule_str: str,
    dtstart: datetime,
    exdates: list[datetime],
    tz: Timezone | None = None,
) -> list[datetime]:
    """Generate occurrences excluding exception dates."""
    occurrences = []
    for occ in generate_occurrences(rrule_str, dtstart, tz):
        if occ not in exdates:
            occurrences.append(occ)
    return occurrences
