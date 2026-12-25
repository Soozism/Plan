import '../../../core/utils/parsing.dart';
import '../../relations/domain/relations.dart' show areaFieldsFromJson;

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

  static CalendarEventType fromWire(String? value) =>
      CalendarEventType.values.firstWhere((e) => e.wire == value,
          orElse: () => CalendarEventType.other);
}

enum CalendarEventStatus {
  confirmed('confirmed'),
  tentative('tentative'),
  cancelled('cancelled');

  const CalendarEventStatus(this.wire);
  final String wire;

  static CalendarEventStatus fromWire(String? value) =>
      CalendarEventStatus.values.firstWhere((e) => e.wire == value,
          orElse: () => CalendarEventStatus.confirmed);
}

/// Mirrors `CalendarEventSerializer` and tolerates the raw
/// `CalendarEventDTO` list shape (`contact_ids` / `task_id` /
/// `habit_id` instead of `contacts` / `task` / `habit`, no `duration`
/// or `habit_title`).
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
    this.areaId,
    this.areaName,
    this.areaColor,
    this.projectId,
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
  final String? areaId;
  final String? areaName;
  final String? areaColor;
  final String? projectId;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  factory CalendarEvent.fromJson(Map<String, dynamic> json) {
    final start = parseApiDateTime(json['start']);
    final end = parseApiDateTime(json['end']);
    // DTO shape has no duration field (it is a property); derive it.
    final durationMinutes = parseApiDurationMinutes(json['duration']) ??
        (start != null && end != null ? end.difference(start).inMinutes : null);
    final (areaId, areaName, areaColor) = areaFieldsFromJson(json);
    return CalendarEvent(
      areaId: areaId,
      areaName: areaName,
      areaColor: areaColor,
      projectId: stringOrNull(json['project_id'] ?? json['project']),
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      eventType: CalendarEventType.fromWire(json['event_type']?.toString()),
      start: start,
      end: end,
      timezone: stringOrNull(json['timezone']) ?? 'UTC',
      allDay: boolOr(json['all_day']),
      location: (json['location'] ?? '').toString(),
      contactIds: stringIdList(json['contacts'] ?? json['contact_ids']),
      status: CalendarEventStatus.fromWire(json['status']?.toString()),
      recurrenceRule: stringOrNull(json['recurrence_rule']),
      recurrenceExceptions:
          (json['recurrence_exceptions'] as List<dynamic>? ?? const [])
              .toList(growable: false),
      reminderMinutes: (json['reminder_minutes'] as List<dynamic>? ?? const [])
          .map((e) => intOrNull(e))
          .whereType<int>()
          .toList(growable: false),
      taskId: stringOrNull(json['task']) ?? stringOrNull(json['task_id']),
      taskTitle: stringOrNull(json['task_title']),
      habitId: stringOrNull(json['habit']) ?? stringOrNull(json['habit_id']),
      habitTitle: stringOrNull(json['habit_title']),
      durationMinutes: durationMinutes,
      createdAt: parseApiDateTime(json['created_at']),
      updatedAt: parseApiDateTime(json['updated_at']),
    );
  }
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
    this.contactIds = const [],
    this.habitId,
    this.areaId,
    this.projectId,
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
  final List<String> contactIds;
  final String? habitId;
  final String? areaId;
  final String? projectId;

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
        'contacts': contactIds,
        'contact_ids': contactIds,
        'habit': habitId,
        'habit_id': habitId,
        'area_id': areaId,
        'project_id': projectId,
      };
}
