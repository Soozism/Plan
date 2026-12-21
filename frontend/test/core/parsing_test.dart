import 'package:flutter_test/flutter_test.dart';
import 'package:personal_os/core/utils/parsing.dart';

void main() {
  group('parseApiDateTime', () {
    test('parses backend UTC timestamps into local time', () {
      final parsed = parseApiDateTime('2026-12-19T10:15:30.123456Z');
      expect(parsed, isNotNull);
      expect(parsed!.isUtc, isFalse);
      expect(parsed.toUtc(), DateTime.utc(2026, 12, 19, 10, 15, 30, 123, 456));
    });

    test('returns null for empty or invalid input', () {
      expect(parseApiDateTime(null), isNull);
      expect(parseApiDateTime(''), isNull);
      expect(parseApiDateTime('not-a-date'), isNull);
    });

    test('formatApiDateTime round-trips as UTC Z string', () {
      final local = DateTime(2026, 1, 2, 3, 4, 5);
      final wire = formatApiDateTime(local)!;
      expect(wire, endsWith('Z'));
      expect(DateTime.parse(wire).toLocal(), local);
    });
  });

  test('formatApiDate emits YYYY-MM-DD', () {
    expect(formatApiDate(DateTime(2026, 3, 7)), '2026-03-07');
  });

  group('parseApiDurationMinutes (DRF DurationField)', () {
    test('parses HH:MM:SS', () {
      expect(parseApiDurationMinutes('01:30:00'), 90);
      expect(parseApiDurationMinutes('00:00:00'), 0);
    });

    test('parses day-prefixed durations', () {
      expect(parseApiDurationMinutes('1 02:00:00'), 1560);
      expect(parseApiDurationMinutes('2 00:10:00'), 2890);
    });

    test('handles negative and junk values', () {
      expect(parseApiDurationMinutes('-00:45:00'), -45);
      expect(parseApiDurationMinutes('junk'), isNull);
      expect(parseApiDurationMinutes(null), isNull);
    });
  });

  test('formatMinutes renders hours only when present', () {
    expect(formatMinutes(125), '2h 05m');
    expect(formatMinutes(45), '45m');
    expect(formatMinutes(-30), '-30m');
  });

  test('scalar coercion helpers', () {
    expect(stringOrNull('  '), isNull);
    expect(stringOrNull(' hi '), 'hi');
    expect(intOrNull('42'), 42);
    expect(intOrNull(4.9), 4);
    expect(doubleOrNull('1.5'), 1.5);
    expect(boolOr('true'), isTrue);
    expect(boolOr(1), isTrue);
    expect(boolOr(null), isFalse);
    expect(firstOrNull(['a', 'b']), 'a');
    expect(firstOrNull([]), isNull);
    expect(firstOrNull('x'), 'x');
  });
}
