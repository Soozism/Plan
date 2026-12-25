/// Jalali (Shamsi / Persian) calendar conversion and locale-aware date
/// formatting for the presentation layer.
///
/// Design choice: Jalali is shown everywhere, regardless of UI
/// locale — planner day/week/month, every date picker and every date
/// display, with Saturday-first weeks and Persian month/weekday
/// names even in the English UI. Only the digits follow the locale
/// (Persian digits in `fa`, ASCII digits otherwise). The backend API
/// stays ISO Gregorian everywhere — conversion happens only when a
/// date is displayed or picked, never in wire payloads
/// (`formatApiDate` / `formatApiDateTime` in `parsing.dart` are
/// untouched).
///
/// No third-party package: the conversion is the arithmetic Persian
/// calendar (the well-known 33-year-cycle "breaks" algorithm), which
/// avoids adding a dependency that may not support this project's very
/// new Flutter / `material_ui` stack. It is covered by unit tests
/// including Nowruz boundaries and Gregorian↔Jalali round-trips.
library;

/// True when [locale] (a language tag such as `fa` or `fa-IR`) is
/// Persian. The calendar is Jalali in every locale; this only picks
/// digit shaping (and a few non-date labels such as the currency).
bool isFaLocale(String locale) => locale.toLowerCase().startsWith('fa');

const List<String> jalaliMonthNamesFa = [
  'فروردین',
  'اردیبهشت',
  'خرداد',
  'تیر',
  'مرداد',
  'شهریور',
  'مهر',
  'آبان',
  'آذر',
  'دی',
  'بهمن',
  'اسفند',
];

/// Full weekday names, Saturday first (the Persian week starts Saturday).
const List<String> jalaliWeekdayNamesFa = [
  'شنبه',
  'یکشنبه',
  'دوشنبه',
  'سه‌شنبه',
  'چهارشنبه',
  'پنجشنبه',
  'جمعه',
];

/// One-letter weekday labels, Saturday first, for calendar headers.
const List<String> jalaliWeekdayShortFa = ['ش', 'ی', 'د', 'س', 'چ', 'پ', 'ج'];

/// Converts ASCII digits in [value] to Persian digits (۰۱۲۳۴۵۶۷۸۹).
String toFaDigits(String value) {
  const fa = ['۰', '۱', '۲', '۳', '۴', '۵', '۶', '۷', '۸', '۹'];
  final buffer = StringBuffer();
  for (final unit in value.codeUnits) {
    if (unit >= 0x30 && unit <= 0x39) {
      buffer.write(fa[unit - 0x30]);
    } else {
      buffer.writeCharCode(unit);
    }
  }
  return buffer.toString();
}

/// A date in the Jalali calendar. [month] is 1–12, [day] is 1–31.
class JalaliDate {
  const JalaliDate(this.year, this.month, this.day);

  /// The Jalali date for the local calendar day of [date].
  factory JalaliDate.fromDateTime(DateTime date) {
    final local = date.toLocal();
    return _dayNumberToJalali(
        _gregorianToDayNumber(local.year, local.month, local.day));
  }

  final int year;
  final int month;
  final int day;

  bool get isLeapYear => jalaliIsLeapYear(year);

  int get monthLength => jalaliMonthLength(year, month);

  String get monthNameFa => jalaliMonthNamesFa[month - 1];

  /// Gregorian date (local midnight) for this Jalali date. This is the
  /// value handed back to the rest of the app / API layer.
  DateTime toDateTime() {
    final (gy, gm, gd) =
        _dayNumberToGregorian(_jalaliToDayNumber(year, month, day));
    return DateTime(gy, gm, gd);
  }

  /// Dart weekday of this date: Monday = 1 … Sunday = 7.
  int get weekday => toDateTime().weekday;

  /// Column in a Saturday-first week grid: Saturday = 0 … Friday = 6.
  int get saturdayFirstColumn => (weekday + 1) % 7;

  JalaliDate addMonths(int months) {
    final total = (year * 12 + (month - 1)) + months;
    final newYear = total ~/ 12;
    final newMonth = total % 12 + 1;
    final maxDay = jalaliMonthLength(newYear, newMonth);
    return JalaliDate(newYear, newMonth, day > maxDay ? maxDay : day);
  }

  @override
  bool operator ==(Object other) =>
      other is JalaliDate &&
      other.year == year &&
      other.month == month &&
      other.day == day;

  @override
  int get hashCode => Object.hash(year, month, day);

  @override
  String toString() =>
      '${year.toString().padLeft(4, '0')}-${month.toString().padLeft(2, '0')}-${day.toString().padLeft(2, '0')}';
}

bool jalaliIsLeapYear(int year) => _jalaliCalendar(year).leap == 0;

int jalaliMonthLength(int year, int month) {
  if (month <= 6) return 31;
  if (month <= 11) return 30;
  return jalaliIsLeapYear(year) ? 30 : 29;
}

// ---------------------------------------------------------------------------
// Conversion core: arithmetic Persian calendar (33-year-cycle breaks table).
// Integer division truncates toward zero, matching Dart's `~/`.
// ---------------------------------------------------------------------------

const List<int> _breaks = [
  -61,
  9,
  38,
  199,
  426,
  686,
  756,
  818,
  1111,
  1181,
  1210,
  1635,
  2060,
  2097,
  2192,
  2262,
  2324,
  2394,
  2456,
  3178,
];

int _div(int a, int b) => a ~/ b;

int _mod(int a, int b) => a - _div(a, b) * b;

class _JalaliYearInfo {
  const _JalaliYearInfo(
      {required this.leap,
      required this.gregorianYear,
      required this.marchDay});

  /// 0 when [JalaliDate.year] is a leap year, otherwise years since leap.
  final int leap;
  final int gregorianYear;

  /// Day of March (Gregorian) on which Farvardin 1 falls.
  final int marchDay;
}

_JalaliYearInfo _jalaliCalendar(int jalaliYear) {
  final gregorianYear = jalaliYear + 621;
  var leapJalali = -14;
  var previousBreak = _breaks[0];
  if (jalaliYear < previousBreak || jalaliYear >= _breaks.last) {
    throw ArgumentError.value(
        jalaliYear, 'jalaliYear', 'outside supported Jalali year range');
  }
  var jump = 0;
  for (var i = 1; i < _breaks.length; i++) {
    final breakYear = _breaks[i];
    jump = breakYear - previousBreak;
    if (jalaliYear < breakYear) break;
    leapJalali += _div(jump, 33) * 8 + _div(_mod(jump, 33), 4);
    previousBreak = breakYear;
  }
  var n = jalaliYear - previousBreak;
  leapJalali += _div(n, 33) * 8 + _div(_mod(n, 33) + 3, 4);
  if (_mod(jump, 33) == 4 && jump - n == 4) leapJalali += 1;

  final leapGregorian = _div(gregorianYear, 4) -
      _div((_div(gregorianYear, 100) + 1) * 3, 4) -
      150;
  final marchDay = 20 + leapJalali - leapGregorian;

  if (jump - n < 6) {
    n = n - jump + _div(jump + 4, 33) * 33;
  }
  var leap = _mod(_mod(n + 1, 33) - 1, 4);
  if (leap == -1) leap = 4;
  return _JalaliYearInfo(
      leap: leap, gregorianYear: gregorianYear, marchDay: marchDay);
}

int _gregorianToDayNumber(int gy, int gm, int gd) {
  var dayNumber = _div((gy + _div(gm - 8, 6) + 100100) * 1461, 4) +
      _div(153 * _mod(gm + 9, 12) + 2, 5) +
      gd -
      34840408;
  dayNumber =
      dayNumber - _div(_div(gy + 100100 + _div(gm - 8, 6), 100) * 3, 4) + 752;
  return dayNumber;
}

(int, int, int) _dayNumberToGregorian(int dayNumber) {
  var j = 4 * dayNumber + 139361631;
  j += _div(_div(4 * dayNumber + 183187720, 146097) * 3, 4) * 4 - 3908;
  final i = _div(_mod(j, 1461), 4) * 5 + 308;
  final gd = _div(_mod(i, 153), 5) + 1;
  final gm = _mod(_div(i, 153), 12) + 1;
  final gy = _div(j, 1461) - 100100 + _div(8 - gm, 6);
  return (gy, gm, gd);
}

int _jalaliToDayNumber(int jy, int jm, int jd) {
  final info = _jalaliCalendar(jy);
  return _gregorianToDayNumber(info.gregorianYear, 3, info.marchDay) +
      (jm - 1) * 31 -
      _div(jm, 7) * (jm - 7) +
      jd -
      1;
}

JalaliDate _dayNumberToJalali(int dayNumber) {
  final gregorianYear = _dayNumberToGregorian(dayNumber).$1;
  var jalaliYear = gregorianYear - 621;
  final info = _jalaliCalendar(jalaliYear);
  final farvardin1 = _gregorianToDayNumber(gregorianYear, 3, info.marchDay);
  var k = dayNumber - farvardin1;
  if (k >= 0) {
    if (k <= 185) {
      return JalaliDate(jalaliYear, 1 + _div(k, 31), _mod(k, 31) + 1);
    }
    k -= 186;
  } else {
    jalaliYear -= 1;
    k += 179;
    if (info.leap == 1) k += 1;
  }
  return JalaliDate(jalaliYear, 7 + _div(k, 30), _mod(k, 30) + 1);
}

// ---------------------------------------------------------------------------
// Formatting. Always Jalali with Persian month/weekday names; only the
// digits follow the locale. Formatted manually so it never depends on
// intl locale data having been initialized (unit tests, early start).
// ---------------------------------------------------------------------------

/// [value] with Persian digits in `fa`, ASCII digits otherwise.
String _digits(String value, String locale) =>
    isFaLocale(locale) ? toFaDigits(value) : value;

/// `2 دی 1405` in en, `۲ دی ۱۴۰۵` in fa.
String formatAppDate(DateTime date, String locale) {
  final j = JalaliDate.fromDateTime(date);
  return _digits('${j.day} ${j.monthNameFa} ${j.year}', locale);
}

/// `2 دی` in en, `۲ دی` in fa.
String formatAppMonthDay(DateTime date, String locale) {
  final j = JalaliDate.fromDateTime(date);
  return _digits('${j.day} ${j.monthNameFa}', locale);
}

/// `دی 1405` in en, `دی ۱۴۰۵` in fa.
String formatAppMonthYear(DateTime date, String locale) {
  final j = JalaliDate.fromDateTime(date);
  return _digits('${j.monthNameFa} ${j.year}', locale);
}

/// Full weekday + date: `چهارشنبه 2 دی 1405` in en (ASCII digits),
/// `چهارشنبه ۲ دی ۱۴۰۵` in fa.
String formatAppFullDate(DateTime date, String locale) {
  final j = JalaliDate.fromDateTime(date);
  final weekday = jalaliWeekdayNamesFa[j.saturdayFirstColumn];
  return _digits('$weekday ${j.day} ${j.monthNameFa} ${j.year}', locale);
}

/// Calendar day-section header: compact `چ 2`, full `چهارشنبه، 2 دی`
/// (Persian digits in fa).
String formatAppDayHeader(DateTime date, String locale,
    {bool compact = false}) {
  final j = JalaliDate.fromDateTime(date);
  if (compact) {
    return _digits(
        '${jalaliWeekdayShortFa[j.saturdayFirstColumn]} ${j.day}', locale);
  }
  final weekday = jalaliWeekdayNamesFa[j.saturdayFirstColumn];
  return _digits('$weekday، ${j.day} ${j.monthNameFa}', locale);
}

/// Time of day (`Hm`), with Persian digits in fa.
String formatAppTime(DateTime date, String locale) {
  final hour = date.hour.toString().padLeft(2, '0');
  final minute = date.minute.toString().padLeft(2, '0');
  return _digits('$hour:$minute', locale);
}

/// Jalali date + `Hm` time.
String formatAppDateTime(DateTime date, String locale) =>
    '${formatAppDate(date, locale)} ${formatAppTime(date, locale)}';

/// Jalali date + locale-style time (`jm`: 12-hour in en, `Hm` in fa).
String formatAppDateTimeJm(DateTime date, String locale) {
  if (isFaLocale(locale)) return formatAppDateTime(date, locale);
  final hour24 = date.hour;
  final suffix = hour24 < 12 ? 'AM' : 'PM';
  final hour12 = hour24 % 12 == 0 ? 12 : hour24 % 12;
  final minute = date.minute.toString().padLeft(2, '0');
  return '${formatAppDate(date, locale)} $hour12:$minute $suffix';
}

/// Jalali month/day + `Hm` time.
String formatAppMonthDayTime(DateTime date, String locale) =>
    '${formatAppMonthDay(date, locale)} ${formatAppTime(date, locale)}';

/// Jalali day-of-month number for calendar cells, localized digits.
String formatAppDayNumber(DateTime date, String locale) =>
    _digits('${JalaliDate.fromDateTime(date).day}', locale);

/// Small count with localized digits (Persian digits in fa).
String formatAppCount(int count, String locale) => _digits('$count', locale);

/// Weekday header labels in display order: always Saturday-first
/// Persian labels, in every UI locale.
List<String> appWeekdayHeaderLabels(String locale) => jalaliWeekdayShortFa;

/// Start (local midnight) of the Saturday-first week containing [date].
DateTime startOfAppWeek(DateTime date, String locale) {
  final day = DateTime(date.year, date.month, date.day);
  return day.subtract(Duration(days: (day.weekday + 1) % 7));
}

/// Column of [date] in the Saturday-first week grid (0 = Saturday).
int appWeekColumn(DateTime date, String locale) => (date.weekday + 1) % 7;

/// Gregorian bounds `[first, next)` of the Jalali month containing
/// [anchor].
(DateTime, DateTime) appMonthRange(DateTime anchor, String locale) {
  final j = JalaliDate.fromDateTime(anchor);
  final first = JalaliDate(j.year, j.month, 1);
  return (first.toDateTime(), first.addMonths(1).toDateTime());
}

/// First day of the Jalali month [months] away from [anchor]'s month.
/// Used for month-view navigation; the result stays a Gregorian
/// [DateTime].
DateTime addAppMonths(DateTime anchor, int months, String locale) {
  final j = JalaliDate.fromDateTime(anchor);
  return JalaliDate(j.year, j.month, 1).addMonths(months).toDateTime();
}
