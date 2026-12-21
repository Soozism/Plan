"""
Timezone utilities for Personal OS.
"""
import pytz
from datetime import datetime, timezone as dt_timezone
from django.utils import timezone as django_timezone
from shared.domain.value_objects import Timezone


def utc_now() -> datetime:
    """Get current UTC time."""
    return django_timezone.now()


def get_user_timezone(user) -> Timezone:
    """Get user's timezone or default to UTC."""
    if hasattr(user, "settings") and user.settings.timezone:
        return Timezone(name=user.settings.timezone)
    return Timezone.UTC()


def localize_datetime(dt: datetime, tz: Timezone | str) -> datetime:
    """Localize naive datetime to timezone."""
    if isinstance(tz, str):
        tz = Timezone(name=tz)
    if dt.tzinfo is None:
        return tz.localize(dt)
    return dt.astimezone(tz.tzinfo)


def to_utc(dt: datetime, tz: Timezone | str | None = None) -> datetime:
    """Convert datetime to UTC."""
    if dt.tzinfo is not None:
        return dt.astimezone(dt_timezone.utc)
    if tz:
        return localize_datetime(dt, tz).astimezone(dt_timezone.utc)
    return django_timezone.make_aware(dt, dt_timezone.utc)


def from_utc(dt: datetime, tz: Timezone | str) -> datetime:
    """Convert UTC datetime to target timezone."""
    if isinstance(tz, str):
        tz = Timezone(name=tz)
    if dt.tzinfo is None:
        dt = dt.replace(tzinfo=dt_timezone.utc)
    return dt.astimezone(tz.tzinfo)


def get_date_in_timezone(dt: datetime, tz: Timezone | str) -> datetime:
    """Get date component in target timezone."""
    return from_utc(dt, tz).date()


def get_datetime_range_for_date(date, tz: Timezone | str) -> tuple[datetime, datetime]:
    """Get UTC datetime range for a date in a timezone."""
    if isinstance(tz, str):
        tz = Timezone(name=tz)
    start = tz.localize(datetime.combine(date, datetime.min.time()))
    end = tz.localize(datetime.combine(date, datetime.max.time()))
    return start.astimezone(dt_timezone.utc), end.astimezone(dt_timezone.utc)
