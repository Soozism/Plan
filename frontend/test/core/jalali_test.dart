import 'package:flutter_test/flutter_test.dart';
import 'package:personal_os/core/utils/jalali.dart';

void main() {
  group('Gregorian to Jalali conversion', () {
    test('2026-12-23 is 1405-10-02 (2 Dey 1405)', () {
      // Note: 1404-10-02 is 2025-12-23, not 2026-12-23.
      expect(JalaliDate.fromDateTime(DateTime(2026, 12, 23)), const JalaliDate(1405, 10, 2));
      expect(JalaliDate.fromDateTime(DateTime(2025, 12, 23)), const JalaliDate(1404, 10, 2));
    });

    test('Nowruz boundary around leap year 1403', () {
      // 1403 is a leap year: Esfand has 30 days.
      expect(JalaliDate.fromDateTime(DateTime(2025, 3, 20)), const JalaliDate(1403, 12, 30));
      expect(JalaliDate.fromDateTime(DateTime(2025, 3, 21)), const JalaliDate(1404, 1, 1));
      // 1404 is not a leap year: Esfand has 29 days.
      expect(JalaliDate.fromDateTime(DateTime(2026, 3, 20)), const JalaliDate(1404, 12, 29));
      expect(JalaliDate.fromDateTime(DateTime(2026, 3, 21)), const JalaliDate(1405, 1, 1));
    });

    test('known anchors', () {
      expect(JalaliDate.fromDateTime(DateTime(2000, 1, 1)), const JalaliDate(1378, 10, 11));
      expect(JalaliDate.fromDateTime(DateTime(1979, 2, 11)), const JalaliDate(1357, 11, 22));
      expect(JalaliDate.fromDateTime(DateTime(2024, 3, 20)), const JalaliDate(1403, 1, 1));
    });

    test('leap years and month lengths', () {
      expect(jalaliIsLeapYear(1403), isTrue);
      expect(jalaliIsLeapYear(1404), isFalse);
      expect(jalaliIsLeapYear(1408), isTrue);
      expect(jalaliMonthLength(1403, 12), 30);
      expect(jalaliMonthLength(1404, 12), 29);
      expect(jalaliMonthLength(1405, 1), 31);
      expect(jalaliMonthLength(1405, 7), 30);
    });
  });

  group('Jalali to Gregorian conversion', () {
    test('converts back to Gregorian midnight', () {
      expect(const JalaliDate(1405, 10, 2).toDateTime(), DateTime(2026, 12, 23));
      expect(const JalaliDate(1404, 1, 1).toDateTime(), DateTime(2025, 3, 21));
      expect(const JalaliDate(1403, 12, 30).toDateTime(), DateTime(2025, 3, 20));
    });

    test('round-trip Gregorian -> Jalali -> Gregorian for every day 2023-2027', () {
      var day = DateTime(2023, 1, 1);
      final end = DateTime(2028, 1, 1);
      while (day.isBefore(end)) {
        expect(JalaliDate.fromDateTime(day).toDateTime(), day, reason: '$day');
        day = DateTime(day.year, day.month, day.day + 1);
      }
    });

    test('round-trip Jalali -> Gregorian -> Jalali across leap years', () {
      for (var year = 1395; year <= 1415; year++) {
        for (var month = 1; month <= 12; month++) {
          for (final day in [1, 15, jalaliMonthLength(year, month)]) {
            final jalali = JalaliDate(year, month, day);
            expect(JalaliDate.fromDateTime(jalali.toDateTime()), jalali, reason: '$jalali');
          }
        }
      }
    });

    test('addMonths clamps to the target month length', () {
      expect(const JalaliDate(1404, 6, 31).addMonths(1), const JalaliDate(1404, 7, 30));
      expect(const JalaliDate(1404, 12, 29).addMonths(1), const JalaliDate(1405, 1, 29));
      expect(const JalaliDate(1405, 1, 1).addMonths(-1), const JalaliDate(1404, 12, 1));
    });
  });

  group('locale-aware formatting', () {
    final date = DateTime(2026, 12, 23, 14, 5);

    test('fa shows Jalali with Persian digits and month names', () {
      expect(formatAppDate(date, 'fa'), '۲ دی ۱۴۰۵');
      expect(formatAppMonthDay(date, 'fa'), '۲ دی');
      expect(formatAppMonthYear(date, 'fa'), 'دی ۱۴۰۵');
      expect(formatAppFullDate(date, 'fa'), 'چهارشنبه ۲ دی ۱۴۰۵');
      expect(formatAppDateTime(date, 'fa'), '۲ دی ۱۴۰۵ ۱۴:۰۵');
      expect(formatAppDayNumber(date, 'fa'), '۲');
    });

    test('en is Jalali too, with Persian names and ASCII digits', () {
      expect(formatAppDate(date, 'en'), '2 دی 1405');
      expect(formatAppMonthDay(date, 'en'), '2 دی');
      expect(formatAppMonthYear(date, 'en'), 'دی 1405');
      expect(formatAppFullDate(date, 'en'), 'چهارشنبه 2 دی 1405');
      expect(formatAppDateTime(date, 'en'), '2 دی 1405 14:05');
      expect(formatAppDayNumber(date, 'en'), '2');
      expect(formatAppDayHeader(date, 'en', compact: true), 'چ 2');
      expect(formatAppDayHeader(date, 'en'), 'چهارشنبه، 2 دی');
      expect(formatAppCount(3, 'en'), '3');
      expect(formatAppCount(3, 'fa'), '۳');
    });

    test('week starts Saturday in both locales', () {
      // 2026-12-23 is a Wednesday.
      for (final locale in ['fa', 'en']) {
        expect(startOfAppWeek(date, locale), DateTime(2026, 12, 19), reason: locale);
        expect(appWeekColumn(DateTime(2026, 12, 19), locale), 0, reason: locale);
        expect(appWeekColumn(DateTime(2026, 12, 25), locale), 6, reason: locale); // Friday
        expect(appWeekdayHeaderLabels(locale), jalaliWeekdayShortFa, reason: locale);
      }
    });

    test('month range is the Jalali month in both locales', () {
      for (final locale in ['fa', 'en']) {
        final (first, next) = appMonthRange(date, locale);
        expect(first, DateTime(2026, 12, 22), reason: locale); // 1 Dey 1405
        expect(next, DateTime(2027, 1, 21), reason: locale); // 1 Bahman 1405
        expect(addAppMonths(date, 1, locale), DateTime(2027, 1, 21), reason: locale);
        expect(addAppMonths(date, -1, locale), DateTime(2026, 11, 22), reason: locale);
      }
    });
  });
}
