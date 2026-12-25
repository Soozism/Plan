"""Jalali (Shamsi) calendar conversion + Saturday-first weeks.

Gregorian dates are stored everywhere; Jalali is a computed label
(phase-2 contract). Algorithm: the well-known arithmetic jalaali
conversion (33-year cycle breaks), no external dependency.
"""
from __future__ import annotations

from datetime import date, timedelta

MONTH_NAMES_FA = ["فروردین", "اردیبهشت", "خرداد", "تیر", "مرداد", "شهریور",
                  "مهر", "آبان", "آذر", "دی", "بهمن", "اسفند"]
WEEKDAY_NAMES_FA = ["شنبه", "یکشنبه", "دوشنبه", "سه‌شنبه", "چهارشنبه",
                    "پنجشنبه", "جمعه"]  # Saturday first
_FA_DIGITS = str.maketrans("0123456789", "۰۱۲۳۴۵۶۷۸۹")
_BREAKS = [-61, 9, 38, 199, 426, 686, 756, 818, 1111, 1181, 1210,
           1635, 2060, 2097, 2192, 2262, 2324, 2394, 2456, 3178]


def _div(a, b):
    return int(a / b) if (a < 0) != (b < 0) and a % b else a // b


def _mod(a, b):
    return a - _div(a, b) * b


def _jal_cal(jy):
    bl = len(_BREAKS)
    gy = jy + 621
    leap_j = -14
    jp = _BREAKS[0]
    jump = 0
    for i in range(1, bl):
        jm = _BREAKS[i]
        jump = jm - jp
        if jy < jm:
            break
        leap_j += _div(jump, 33) * 8 + _div(_mod(jump, 33), 4)
        jp = jm
    n = jy - jp
    leap_j += _div(n, 33) * 8 + _div(_mod(n, 33) + 3, 4)
    if _mod(jump, 33) == 4 and jump - n == 4:
        leap_j += 1
    leap_g = _div(gy, 4) - _div((_div(gy, 100) + 1) * 3, 4) - 150
    march = 20 + leap_j - leap_g
    if jump - n < 6:
        n = n - jump + _div(jump + 4, 33) * 33
    leap = _mod(_mod(n + 1, 33) - 1, 4)
    if leap == -1:
        leap = 4
    return leap, gy, march


def _g2d(gy, gm, gd):
    d = (_div((gy + _div(gm - 8, 6) + 100100) * 1461, 4)
         + _div(153 * _mod(gm + 9, 12) + 2, 5) + gd - 34840408)
    return d - _div(_div(gy + 100100 + _div(gm - 8, 6), 100) * 3, 4) + 752


def _d2g(jdn):
    j = 4 * jdn + 139361631
    j += _div(_div(4 * jdn + 183187720, 146097) * 3, 4) * 4 - 3908
    i = _div(_mod(j, 1461), 4) * 5 + 308
    gd = _div(_mod(i, 153), 5) + 1
    gm = _mod(_div(i, 153), 12) + 1
    gy = _div(j, 1461) - 100100 + _div(8 - gm, 6)
    return gy, gm, gd


def _j2d(jy, jm, jd):
    _, gy, march = _jal_cal(jy)
    return _g2d(gy, 3, march) + (jm - 1) * 31 - _div(jm, 7) * (jm - 7) + jd - 1


def _d2j(jdn):
    gy, _, _ = _d2g(jdn)
    jy = gy - 621
    leap, _, march = _jal_cal(jy)
    jdn1f = _g2d(gy, 3, march)
    k = jdn - jdn1f
    if k >= 0:
        if k <= 185:
            return jy, 1 + _div(k, 31), _mod(k, 31) + 1
        k -= 186
    else:
        jy -= 1
        k += 179
        if leap == 1:
            k += 1
    return jy, 7 + _div(k, 30), _mod(k, 30) + 1


def is_leap_jalali(year: int) -> bool:
    return _jal_cal(year)[0] == 0


def jalali_month_length(year: int, month: int) -> int:
    if month <= 6:
        return 31
    if month <= 11:
        return 30
    return 30 if is_leap_jalali(year) else 29


def to_jalali(day: date) -> tuple[int, int, int]:
    return _d2j(_g2d(day.year, day.month, day.day))


def from_jalali(year: int, month: int, day: int) -> date:
    if not 1 <= month <= 12 or not 1 <= day <= jalali_month_length(year, month):
        raise ValueError(f"Invalid Jalali date {year}-{month}-{day}")
    gy, gm, gd = _d2g(_j2d(year, month, day))
    return date(gy, gm, gd)


def jalali_dict(day: date) -> dict:
    jy, jm, jd = to_jalali(day)
    label = f"{jy:04d}-{jm:02d}-{jd:02d}"
    label_fa = f"{jd} {MONTH_NAMES_FA[jm - 1]} {jy}".translate(_FA_DIGITS)
    return {"year": jy, "month": jm, "day": jd,
            "month_name": MONTH_NAMES_FA[jm - 1],
            "label": label, "label_fa": label_fa}


def week_start_saturday(day: date) -> date:
    """Saturday of the Jalali week containing ``day`` (Sat..Fri)."""
    return day - timedelta(days=(day.weekday() - 5) % 7)


def week_days(day: date) -> list[date]:
    start = week_start_saturday(day)
    return [start + timedelta(days=i) for i in range(7)]


def weekday_index_saturday(day: date) -> int:
    """0=Saturday .. 6=Friday."""
    return (day.weekday() - 5) % 7
