import '../../../core/utils/parsing.dart';

/// Mirrors `TimeBlockSerializer`.
class TimeBlock {
  const TimeBlock({
    required this.id,
    this.taskId,
    this.taskTitle,
    this.start,
    this.end,
    this.timezone = 'UTC',
    this.isCompleted = false,
    this.isCancelled = false,
    this.durationMinutes,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String? taskId;
  final String? taskTitle;
  final DateTime? start;
  final DateTime? end;
  final String timezone;
  final bool isCompleted;
  final bool isCancelled;
  final int? durationMinutes;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  bool get isActive => !isCompleted && !isCancelled;

  factory TimeBlock.fromJson(Map<String, dynamic> json) => TimeBlock(
        id: (json['id'] ?? '').toString(),
        taskId: stringOrNull(json['task']),
        taskTitle: stringOrNull(json['task_title']),
        start: parseApiDateTime(json['start']),
        end: parseApiDateTime(json['end']),
        timezone: stringOrNull(json['timezone']) ?? 'UTC',
        isCompleted: boolOr(json['is_completed']),
        isCancelled: boolOr(json['is_cancelled']),
        durationMinutes: parseApiDurationMinutes(json['duration']),
        createdAt: parseApiDateTime(json['created_at']),
        updatedAt: parseApiDateTime(json['updated_at']),
      );
}

/// Writable fields for creating/updating time blocks.
class TimeBlockDraft {
  const TimeBlockDraft({
    this.taskId,
    this.start,
    this.end,
    this.timezone = 'UTC',
    this.isCompleted = false,
    this.isCancelled = false,
  });

  final String? taskId;
  final DateTime? start;
  final DateTime? end;
  final String timezone;
  final bool isCompleted;
  final bool isCancelled;

  // Backend `TimeBlockViewSet.create` reads `task_id`, while update uses `task`.
  Map<String, dynamic> toCreateJson() => {
        'task_id': taskId,
        'start': formatApiDateTime(start),
        'end': formatApiDateTime(end),
        'timezone': timezone,
      };

  Map<String, dynamic> toUpdateJson() => {
        'task': taskId,
        'start': formatApiDateTime(start),
        'end': formatApiDateTime(end),
        'is_completed': isCompleted,
        'is_cancelled': isCancelled,
      };
}
