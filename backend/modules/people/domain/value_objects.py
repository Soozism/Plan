"""People domain value objects."""
from __future__ import annotations
from dataclasses import dataclass
from datetime import time
from typing import Optional
from shared.domain.value_objects import ValueObject


@dataclass(frozen=True, slots=True)
class TimeOfDay(ValueObject):
    """Time of day without date."""

    hour: int
    minute: int = 0

    def __post_init__(self):
        if not 0 <= self.hour <= 23:
            raise ValueError("Hour must be between 0 and 23")
        if not 0 <= self.minute <= 59:
            raise ValueError("Minute must be between 0 and 59")

    def __lt__(self, other: "TimeOfDay") -> bool:
        return (self.hour, self.minute) < (other.hour, other.minute)

    def __le__(self, other: "TimeOfDay") -> bool:
        return (self.hour, self.minute) <= (other.hour, other.minute)

    def __gt__(self, other: "TimeOfDay") -> bool:
        return (self.hour, self.minute) > (other.hour, other.minute)

    def __ge__(self, other: "TimeOfDay") -> bool:
        return (self.hour, self.minute) >= (other.hour, other.minute)

    def to_time(self) -> time:
        return time(self.hour, self.minute)

    @classmethod
    def from_time(cls, t: time) -> "TimeOfDay":
        return cls(hour=t.hour, minute=t.minute)

    @classmethod
    def from_string(cls, s: str) -> "TimeOfDay":
        """Parse HH:MM or HH:MM:SS string."""
        parts = s.split(":")
        hour = int(parts[0])
        minute = int(parts[1]) if len(parts) > 1 else 0
        return cls(hour=hour, minute=minute)

    def __str__(self) -> str:
        return f"{self.hour:02d}:{self.minute:02d}"


@dataclass(frozen=True, slots=True)
class TimeRange(ValueObject):
    """Time range within a day."""

    start: TimeOfDay
    end: TimeOfDay

    def __post_init__(self):
        if self.start >= self.end:
            raise ValueError("Start time must be before end time")

    def contains(self, t: TimeOfDay) -> bool:
        return self.start <= t < self.end

    def overlaps(self, other: "TimeRange") -> bool:
        return self.start < other.end and other.start < self.end

    def duration_minutes(self) -> int:
        start_min = self.start.hour * 60 + self.start.minute
        end_min = self.end.hour * 60 + self.end.minute
        return end_min - start_min


@dataclass(frozen=True, slots=True)
class WeekdaySchedule(ValueObject):
    """Schedule for a specific weekday."""

    weekday: int  # 0=Monday, 6=Sunday
    time_ranges: list[TimeRange]
    availability_type: str = "free"

    def __post_init__(self):
        if not 0 <= self.weekday <= 6:
            raise ValueError("Weekday must be between 0 (Monday) and 6 (Sunday)")