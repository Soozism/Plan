"""
Planner domain value objects.
"""
from __future__ import annotations
from dataclasses import dataclass
from datetime import datetime, timedelta
from typing import Optional
from shared.domain.entities import ValueObject
from shared.domain.value_objects import Timezone


@dataclass(frozen=True, slots=True)
class RecurrenceRule(ValueObject):
    """Recurrence rule value object (iCalendar RRULE compatible)."""
    frequency: str  # DAILY, WEEKLY, MONTHLY, YEARLY
    interval: int = 1
    by_weekday: list[str] = None  # MO, TU, WE, TH, FR, SA, SU
    by_month_day: list[int] = None
    by_month: list[int] = None
    count: Optional[int] = None
    until: Optional[datetime] = None

    def __post_init__(self):
        if self.by_weekday is None:
            object.__setattr__(self, "by_weekday", [])
        if self.by_month_day is None:
            object.__setattr__(self, "by_month_day", [])
        if self.by_month is None:
            object.__setattr__(self, "by_month", [])

    def to_rrule_string(self) -> str:
        """Convert to RRULE string."""
        parts = [f"FREQ={self.frequency.upper()}"]
        if self.interval > 1:
            parts.append(f"INTERVAL={self.interval}")
        if self.by_weekday:
            parts.append(f"BYDAY={','.join(self.by_weekday)}")
        if self.by_month_day:
            parts.append(f"BYMONTHDAY={','.join(map(str, self.by_month_day))}")
        if self.by_month:
            parts.append(f"BYMONTH={','.join(map(str, self.by_month))}")
        if self.count:
            parts.append(f"COUNT={self.count}")
        if self.until:
            parts.append(f"UNTIL={self.until.strftime('%Y%m%dT%H%M%SZ')}")
        return ";".join(parts)

    @classmethod
    def daily(cls, interval: int = 1, count: int = None, until: datetime = None) -> "RecurrenceRule":
        return cls(frequency="DAILY", interval=interval, count=count, until=until)

    @classmethod
    def weekly(cls, interval: int = 1, weekdays: list[str] = None, count: int = None, until: datetime = None) -> "RecurrenceRule":
        return cls(frequency="WEEKLY", interval=interval, by_weekday=weekdays or [], count=count, until=until)

    @classmethod
    def monthly(cls, interval: int = 1, month_days: list[int] = None, count: int = None, until: datetime = None) -> "RecurrenceRule":
        return cls(frequency="MONTHLY", interval=interval, by_month_day=month_days or [], count=count, until=until)

    @classmethod
    def yearly(cls, interval: int = 1, count: int = None, until: datetime = None) -> "RecurrenceRule":
        return cls(frequency="YEARLY", interval=interval, count=count, until=until)


@dataclass(frozen=True, slots=True)
class TimeSlot(ValueObject):
    """Time slot value object."""
    start: datetime
    end: datetime
    timezone: Timezone = None

    def __post_init__(self):
        if self.timezone is None:
            object.__setattr__(self, "timezone", Timezone.UTC())

    @property
    def duration(self) -> timedelta:
        return self.end - self.start

    def overlaps(self, other: "TimeSlot") -> bool:
        """Check if this time slot overlaps with another."""
        return self.start < other.end and self.end > other.start

    def contains(self, dt: datetime) -> bool:
        """Check if datetime falls within this slot."""
        return self.start <= dt < self.end

    def to_utc(self) -> "TimeSlot":
        """Convert to UTC timezone."""
        if self.timezone.name == "UTC":
            return self
        return TimeSlot(
            start=self.start.astimezone(self.timezone.tzinfo).astimezone(self.timezone.tzinfo.utcoffset(self.start)),
            end=self.end.astimezone(self.timezone.tzinfo).astimezone(self.timezone.tzinfo.utcoffset(self.end)),
            timezone=Timezone.UTC(),
        )
