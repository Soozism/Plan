/// Small, well-tested parsing helpers for the backend's DRF formats.
/// DRF emits durations as `HH:MM:SS[.ffffff]` and datetimes in UTC with `Z`.
library;

DateTime? parseApiDateTime(dynamic value) {
  if (value == null) return null;
  if (value is DateTime) return value;
  final raw = value.toString().trim();
  if (raw.isEmpty) return null;
  return DateTime.tryParse(raw)?.toLocal();
}

String? formatApiDateTime(DateTime? value) {
  if (value == null) return null;
  final utc = value.toUtc();
  String two(int n) => n.toString().padLeft(2, '0');
  return '${utc.year.toString().padLeft(4, '0')}-${two(utc.month)}-${two(utc.day)}'
      'T${two(utc.hour)}:${two(utc.minute)}:${two(utc.second)}Z';
}

String formatApiDate(DateTime value) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '${value.year.toString().padLeft(4, '0')}-${two(value.month)}-${two(value.day)}';
}

/// Parses a duration into minutes. Accepts numeric minutes (serializer
/// shape), DRF DurationField strings (`HH:MM:SS[.ffffff]` or
/// `D HH:MM:SS`), and ISO-8601 durations (`P1DT02H30M00S`) as emitted
/// when a raw DTO `timedelta` is JSON-encoded.
int? parseApiDurationMinutes(dynamic value) {
  if (value == null) return null;
  if (value is num) return value.round();
  final raw = value.toString().trim();
  if (raw.isEmpty) return null;
  final numeric = double.tryParse(raw);
  if (numeric != null) return numeric.round();
  final iso = RegExp(
    r'^(-)?P(?:(\d+)D)?(?:T(?:(\d+)H)?(?:(\d+)M)?(?:(\d+(?:\.\d+)?)S)?)?$',
  ).firstMatch(raw);
  if (iso != null &&
      (iso.group(2) != null ||
          iso.group(3) != null ||
          iso.group(4) != null ||
          iso.group(5) != null)) {
    final days = int.tryParse(iso.group(2) ?? '') ?? 0;
    final hours = int.tryParse(iso.group(3) ?? '') ?? 0;
    final minutes = int.tryParse(iso.group(4) ?? '') ?? 0;
    final seconds = double.tryParse(iso.group(5) ?? '') ?? 0;
    final total =
        days * 24 * 60 + hours * 60 + minutes + (seconds / 60).round();
    return iso.group(1) == '-' ? -total : total;
  }
  var rest = raw;
  var days = 0;
  if (rest.contains(' ')) {
    final parts = rest.split(' ');
    days = int.tryParse(parts.first) ?? 0;
    rest = parts.length > 1 ? parts[1] : '00:00:00';
  }
  final negative = rest.startsWith('-');
  if (negative) rest = rest.substring(1);
  final segments = rest.split(':');
  if (segments.length < 2) return null;
  final h = int.tryParse(segments[0]) ?? 0;
  final m = int.tryParse(segments[1]) ?? 0;
  final totalMinutes = days * 24 * 60 + h * 60 + m;
  return negative ? -totalMinutes : totalMinutes;
}

/// Formats minutes as `2h 05m` / `45m`, localized digits handled by caller via intl if needed.
String formatMinutes(int minutes) {
  final negative = minutes < 0;
  final abs = minutes.abs();
  final h = abs ~/ 60;
  final m = abs % 60;
  final body = h > 0 ? '${h}h ${m.toString().padLeft(2, '0')}m' : '${m}m';
  return negative ? '-$body' : body;
}

/// Reads the first value from a possibly-list query param.
String? firstOrNull(dynamic value) {
  if (value == null) return null;
  if (value is List) return value.isEmpty ? null : value.first.toString();
  return value.toString();
}

/// Id list from either wire shape: a list of ids (serializer `tags`,
/// DTO `tag_ids`) or a list of objects carrying an `id` (`tag_details`).
List<String> stringIdList(dynamic value) {
  if (value is! List) return const [];
  final out = <String>[];
  for (final e in value) {
    final id = e is Map ? stringOrNull(e['id']) : stringOrNull(e);
    if (id != null) out.add(id);
  }
  return out.toList(growable: false);
}

String? stringOrNull(dynamic value) {
  if (value == null) return null;
  final s = value.toString().trim();
  return s.isEmpty ? null : s;
}

int? intOrNull(dynamic value) {
  if (value == null) return null;
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value.toString());
}

double? doubleOrNull(dynamic value) {
  if (value == null) return null;
  if (value is double) return value;
  if (value is num) return value.toDouble();
  return double.tryParse(value.toString());
}

bool boolOr(dynamic value, {bool fallback = false}) {
  if (value is bool) return value;
  if (value is num) return value != 0;
  if (value is String) return value.toLowerCase() == 'true';
  return fallback;
}
