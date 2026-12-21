import '../../../core/utils/parsing.dart';

enum CalendarEventType {
  personal('personal'),
  work('work'),
  meeting('meeting'),
  deadline('deadline'),
  reminder('reminder'),
  blocked('blocked'),
  other('other');

  const CalendarEventType(this.wire);
  final String wire;

  static CalendarEventType fromWire(String? value) => CalendarEventType.values
      .firstWhere((e) => e.wire == value, orElse: () => CalendarEventType.other);
}

enum CalendarEventStatus {
  confirmed('confirmed'),
  tentative('tentative'),
  cancelled('cancelled');

  const CalendarEventStatus(this.wire);
  final String wire;

  static CalendarEventStatus fromWire(String? value) => CalendarEventStatus.values
      .firstWhere((e) => e.wire == value, orElse: () => CalendarEventStatus.confirmed);
}

/// Mirrors `CalendarEventSerializer`.
class CalendarEvent {
  const CalendarEvent({
    required this.id,
    required this.title,
    this.description = '',
    this.eventType = CalendarEventType.other,
    this.start,
    this.end,
    this.timezone = 'UTC',
    this.allDay = false,
    this.location = '',
    this.contactIds = const [],
    this.status = CalendarEventStatus.confirmed,
    this.recurrenceRule,
    this.recurrenceExceptions = const [],
    this.reminderMinutes = const [],
    this.taskId,
    this.taskTitle,
    this.habitId,
    this.habitTitle,
    this.durationMinutes,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String title;
  final String description;
  final CalendarEventType eventType;
  final DateTime? start;
  final DateTime? end;
  final String timezone;
  final bool allDay;
  final String location;
  final List<String> contactIds;
  final CalendarEventStatus status;
  final String? recurrenceRule;
  final List<dynamic> recurrenceExceptions;
  final List<int> reminderMinutes;
  final String? taskId;
  final String? taskTitle;
  final String? habitId;
  final String? habitTitle;
  final int? durationMinutes;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  factory CalendarEvent.fromJson(Map<String, dynamic> json) => CalendarEvent(
        id: (json['id'] ?? '').toString(),
        title: (json['title'] ?? '').toString(),
        description: (json['description'] ?? '').toString(),
        eventType: CalendarEventType.fromWire(json['event_type'] as String?),
        start: parseApiDateTime(json['start']),
        end: parseApiDateTime(json['end']),
        timezone: stringOrNull(json['timezone']) ?? 'UTC',
        allDay: boolOr(json['all_day']),
        location: (json['location'] ?? '').toString(),
        contactIds: (json['contacts'] as List<dynamic>? ?? const [])
            .map((e) => e.toString())
            .toList(growable: false),
        status: CalendarEventStatus.fromWire(json['status'] as String?),
        recurrenceRule: stringOrNull(json['recurrence_rule']),
        recurrenceExceptions: (json['recurrence_exceptions'] as List<dynamic>? ?? const [])
            .toList(growable: false),
        reminderMinutes: (json['reminder_minutes'] as List<dynamic>? ?? const [])
            .map((e) => intOrNull(e))
            .whereType<int>()
            .toList(growable: false),
        taskId: stringOrNull(json['task']),
        taskTitle: stringOrNull(json['task_title']),
        habitId: stringOrNull(json['habit']),
        habitTitle: stringOrNull(json['habit_title']),
        durationMinutes: parseApiDurationMinutes(json['duration']),
        createdAt: parseApiDateTime(json['created_at']),
        updatedAt: parseApiDateTime(json['updated_at']),
      );
}

/// Writable fields accepted by CalendarEventCreateSerializer.
class CalendarEventDraft {
  const CalendarEventDraft({
    this.title = '',
    this.description = '',
    this.eventType = CalendarEventType.personal,
    this.start,
    this.end,
    this.timezone = 'UTC',
    this.allDay = false,
    this.location = '',
    this.status = CalendarEventStatus.confirmed,
    this.recurrenceRule,
    this.reminderMinutes = const [],
    this.taskId,
  });

  final String title;
  final String description;
  final CalendarEventType eventType;
  final DateTime? start;
  final DateTime? end;
  final String timezone;
  final bool allDay;
  final String location;
  final CalendarEventStatus status;
  final String? recurrenceRule;
  final List<int> reminderMinutes;
  final String? taskId;

  Map<String, dynamic> toJson() => {
        'title': title.trim(),
        'description': description.trim(),
        'event_type': eventType.wire,
        'start': formatApiDateTime(start),
        'end': formatApiDateTime(end),
        'timezone': timezone,
        'all_day': allDay,
        'location': location.trim(),
        'status': status.wire,
        'recurrence_rule': recurrenceRule,
        'reminder_minutes': reminderMinutes,
        'task': taskId,
      };
}
