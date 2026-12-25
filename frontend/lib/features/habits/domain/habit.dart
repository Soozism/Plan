import '../../../core/utils/parsing.dart';
import '../../relations/domain/relations.dart';

enum HabitStatus {
  active('active'),
  paused('paused'),
  completed('completed'),
  archived('archived');

  const HabitStatus(this.wire);
  final String wire;

  static HabitStatus fromWire(String? value) => HabitStatus.values.firstWhere(
        (e) => e.wire == value,
        orElse: () => HabitStatus.active,
      );
}

enum HabitScheduleType {
  daily('daily'),
  weekly('weekly'),
  monthly('monthly'),
  customRrule('custom_rrule');

  const HabitScheduleType(this.wire);
  final String wire;

  static HabitScheduleType fromWire(String? value) =>
      HabitScheduleType.values.firstWhere(
        (e) => e.wire == value,
        orElse: () => HabitScheduleType.daily,
      );
}

enum HabitFrequency {
  daily('daily'),
  weekly('weekly'),
  monthly('monthly'),
  custom('custom');

  const HabitFrequency(this.wire);
  final String wire;

  static HabitFrequency fromWire(String? value) =>
      HabitFrequency.values.firstWhere(
        (e) => e.wire == value,
        orElse: () => HabitFrequency.daily,
      );
}

enum HabitGoalType {
  streak('streak'),
  targetCount('target_count'),
  consistency('consistency');

  const HabitGoalType(this.wire);
  final String wire;

  static HabitGoalType fromWire(String? value) =>
      HabitGoalType.values.firstWhere(
        (e) => e.wire == value,
        orElse: () => HabitGoalType.streak,
      );
}

enum CompletionStatus {
  pending('pending'),
  completed('completed'),
  skipped('skipped'),
  failed('failed');

  const CompletionStatus(this.wire);
  final String wire;

  static CompletionStatus fromWire(String? value) =>
      CompletionStatus.values.firstWhere(
        (e) => e.wire == value,
        orElse: () => CompletionStatus.pending,
      );
}

class HabitSchedule {
  const HabitSchedule({
    this.scheduleType = HabitScheduleType.daily,
    this.frequency = HabitFrequency.daily,
    this.interval = 1,
    this.weekdays = const [],
    this.monthDays = const [],
    this.rrule = '',
    this.reminderTime,
  });

  final HabitScheduleType scheduleType;
  final HabitFrequency frequency;
  final int interval;
  final List<int> weekdays;
  final List<int> monthDays;
  final String rrule;
  final String? reminderTime;

  static List<int> _intList(dynamic value) {
    if (value is! List) return const [];
    return value.map(intOrNull).whereType<int>().toList(growable: false);
  }

  factory HabitSchedule.fromJson(Map<String, dynamic> json) => HabitSchedule(
        scheduleType:
            HabitScheduleType.fromWire(stringOrNull(json['schedule_type'])),
        frequency: HabitFrequency.fromWire(stringOrNull(json['frequency'])),
        interval: intOrNull(json['interval']) ?? 1,
        weekdays: _intList(json['weekdays']),
        monthDays: _intList(json['month_days']),
        rrule: (json['rrule'] ?? '').toString(),
        reminderTime: stringOrNull(json['reminder_time']),
      );
}

class HabitGoal {
  const HabitGoal({
    this.goalType = HabitGoalType.streak,
    this.targetValue = 0,
    this.targetDate,
    this.currentStreak = 0,
    this.longestStreak = 0,
    this.totalCompletions = 0,
  });

  final HabitGoalType goalType;
  final int targetValue;
  final DateTime? targetDate;
  final int currentStreak;
  final int longestStreak;
  final int totalCompletions;

  factory HabitGoal.fromJson(Map<String, dynamic> json) => HabitGoal(
        goalType: HabitGoalType.fromWire(stringOrNull(json['goal_type'])),
        targetValue: intOrNull(json['target_value']) ?? 0,
        targetDate: parseApiDateTime(json['target_date']),
        currentStreak: intOrNull(json['current_streak']) ?? 0,
        longestStreak: intOrNull(json['longest_streak']) ?? 0,
        totalCompletions: intOrNull(json['total_completions']) ?? 0,
      );
}

/// Server-computed habit statistics (`HabitStatisticsSerializer`).
class HabitStatistics {
  const HabitStatistics({
    this.totalCompletions = 0,
    this.totalScheduled = 0,
    this.currentStreak = 0,
    this.longestStreak = 0,
    this.completionRate = 0,
    this.lastCompleted,
    this.firstCompleted,
  });

  final int totalCompletions;
  final int totalScheduled;
  final int currentStreak;
  final int longestStreak;
  final double completionRate;
  final DateTime? lastCompleted;
  final DateTime? firstCompleted;

  factory HabitStatistics.fromJson(Map<String, dynamic> json) =>
      HabitStatistics(
        totalCompletions: intOrNull(json['total_completions']) ?? 0,
        totalScheduled: intOrNull(json['total_scheduled']) ?? 0,
        currentStreak: intOrNull(json['current_streak']) ?? 0,
        longestStreak: intOrNull(json['longest_streak']) ?? 0,
        completionRate: doubleOrNull(json['completion_rate']) ?? 0,
        lastCompleted: parseApiDateTime(json['last_completed']),
        firstCompleted: parseApiDateTime(json['first_completed']),
      );
}

class Habit {
  const Habit({
    required this.id,
    this.ownerId = '',
    this.title = '',
    this.description = '',
    this.status = HabitStatus.active,
    this.schedule = const HabitSchedule(),
    this.goal,
    this.statistics,
    this.startDate,
    this.endDate,
    this.archivedAt,
    this.areaId,
    this.areaName,
    this.areaColor,
    this.tagIds = const [],
    this.rollup,
    this.createdAt,
    this.updatedAt,
    this.kind = 'build',
    this.cue = '',
    this.stackPeriod,
    this.stackAfterId,
    this.isWaitlisted = false,
    this.strength,
    this.goalId,
  });

  final String id;
  final String ownerId;
  final String title;
  final String description;
  final HabitStatus status;
  final HabitSchedule schedule;
  final HabitGoal? goal;
  final HabitStatistics? statistics;
  final DateTime? startDate;
  final DateTime? endDate;
  final DateTime? archivedAt;
  final String? areaId;
  final String? areaName;
  final String? areaColor;
  final List<String> tagIds;
  final Rollup? rollup;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  /// Phase 2 (43): build/break/maintain, cue, routine stack,
  /// waitlist under the active cap, strength score, linked goal.
  final String kind;
  final String cue;
  final String? stackPeriod;
  final String? stackAfterId;
  final bool isWaitlisted;
  final double? strength;
  final String? goalId;

  factory Habit.fromJson(Map<String, dynamic> json) {
    final rawSchedule = json['schedule'];
    final rawGoal = json['goal'];
    final rawStats = json['statistics'];
    final HabitStatistics? stats;
    if (rawStats is Map) {
      stats = HabitStatistics.fromJson(Map<String, dynamic>.from(rawStats));
    } else if (json.containsKey('current_streak') ||
        json.containsKey('longest_streak')) {
      stats = HabitStatistics.fromJson(json);
    } else {
      stats = null;
    }
    final (areaId, areaName, areaColor) = areaFieldsFromJson(json);
    return Habit(
      id: (json['id'] ?? '').toString(),
      ownerId: stringOrNull(json['owner_id']) ?? '',
      title: (json['title'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      status: HabitStatus.fromWire(stringOrNull(json['status'])),
      schedule: rawSchedule is Map
          ? HabitSchedule.fromJson(Map<String, dynamic>.from(rawSchedule))
          : const HabitSchedule(),
      goal: rawGoal is Map
          ? HabitGoal.fromJson(Map<String, dynamic>.from(rawGoal))
          : null,
      statistics: stats,
      startDate: parseApiDateTime(json['start_date']),
      endDate: parseApiDateTime(json['end_date']),
      archivedAt: parseApiDateTime(json['archived_at']),
      areaId: areaId,
      areaName: areaName,
      areaColor: areaColor,
      tagIds: stringIdList(json['tag_ids'] ?? json['tags']),
      rollup: Rollup.fromJsonOrNull(json['rollup']),
      createdAt: parseApiDateTime(json['created_at']),
      updatedAt: parseApiDateTime(json['updated_at']),
      kind: stringOrNull(json['kind'] ?? json['habit_kind']) ?? 'build',
      cue: (json['cue'] ?? '').toString(),
      stackPeriod: stringOrNull(json['stack_period'] ?? json['stack']),
      stackAfterId: stringOrNull(json['stack_after_id'] ?? json['stack_after']),
      isWaitlisted: boolOr(json['is_waitlisted'] ?? json['waitlisted']) ||
          json['status'] == 'waitlisted',
      strength: doubleOrNull(json['strength']),
      goalId: stringOrNull(json['goal_id'] ?? json['linked_goal_id']),
    );
  }
}

class HabitCompletion {
  const HabitCompletion({
    required this.id,
    this.habitId = '',
    this.completionDate,
    this.status = CompletionStatus.pending,
    this.completedAt,
    this.notes = '',
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String habitId;
  final DateTime? completionDate;
  final CompletionStatus status;
  final DateTime? completedAt;
  final String notes;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  factory HabitCompletion.fromJson(Map<String, dynamic> json) =>
      HabitCompletion(
        id: (json['id'] ?? '').toString(),
        habitId: stringOrNull(json['habit_id']) ?? '',
        completionDate: parseApiDateTime(json['completion_date']),
        status: CompletionStatus.fromWire(stringOrNull(json['status'])),
        completedAt: parseApiDateTime(json['completed_at']),
        notes: (json['notes'] ?? '').toString(),
        createdAt: parseApiDateTime(json['created_at']),
        updatedAt: parseApiDateTime(json['updated_at']),
      );
}

/// One item of `GET /habits/due_today/` (`due_habits`).
class HabitDue {
  const HabitDue({
    required this.habit,
    this.isDueToday = true,
    this.todayCompletion,
    this.streakInfo = const {},
  });

  final Habit habit;
  final bool isDueToday;
  final HabitCompletion? todayCompletion;
  final Map<String, dynamic> streakInfo;

  bool get isCompletedToday =>
      todayCompletion?.status == CompletionStatus.completed;
  bool get isSkippedToday =>
      todayCompletion?.status == CompletionStatus.skipped;

  int? get currentStreak =>
      intOrNull(streakInfo['current_streak']) ??
      habit.statistics?.currentStreak;
  int? get longestStreak =>
      intOrNull(streakInfo['longest_streak']) ??
      habit.statistics?.longestStreak;

  factory HabitDue.fromJson(Map<String, dynamic> json) {
    final rawHabit = json['habit'];
    final rawCompletion = json['today_completion'];
    final rawStreak = json['streak_info'];
    return HabitDue(
      habit: Habit.fromJson(
          rawHabit is Map ? Map<String, dynamic>.from(rawHabit) : const {}),
      isDueToday: boolOr(json['is_due_today'], fallback: true),
      todayCompletion: rawCompletion is Map
          ? HabitCompletion.fromJson(Map<String, dynamic>.from(rawCompletion))
          : null,
      streakInfo:
          rawStreak is Map ? Map<String, dynamic>.from(rawStreak) : const {},
    );
  }
}

/// `GET /habits/due_today/` payload.
class DueToday {
  const DueToday({
    this.date,
    this.dueHabits = const [],
    this.completedToday = 0,
    this.totalDue = 0,
    this.completionRate = 0,
  });

  final DateTime? date;
  final List<HabitDue> dueHabits;
  final int completedToday;
  final int totalDue;
  final double completionRate;

  factory DueToday.fromJson(Map<String, dynamic> json) => DueToday(
        date: parseApiDateTime(json['date']),
        dueHabits: (json['due_habits'] as List<dynamic>? ?? const [])
            .whereType<Map>()
            .map((e) => HabitDue.fromJson(Map<String, dynamic>.from(e)))
            .toList(growable: false),
        completedToday: intOrNull(json['completed_today']) ?? 0,
        totalDue: intOrNull(json['total_due']) ?? 0,
        completionRate: doubleOrNull(json['completion_rate']) ?? 0,
      );
}

/// `GET /habits/streaks/` item (`HabitStreakSerializer`).
class HabitStreak {
  const HabitStreak({
    required this.habitId,
    this.habitTitle = '',
    this.currentStreak = 0,
    this.longestStreak = 0,
    this.lastCompleted,
  });

  final String habitId;
  final String habitTitle;
  final int currentStreak;
  final int longestStreak;
  final DateTime? lastCompleted;

  factory HabitStreak.fromJson(Map<String, dynamic> json) => HabitStreak(
        habitId: (json['habit_id'] ?? '').toString(),
        habitTitle: (json['habit_title'] ?? '').toString(),
        currentStreak: intOrNull(json['current_streak']) ?? 0,
        longestStreak: intOrNull(json['longest_streak']) ?? 0,
        lastCompleted: parseApiDateTime(json['last_completed']),
      );
}

/// Writable fields for `CreateHabitSerializer` / `UpdateHabitSerializer`.
class HabitDraft {
  const HabitDraft({
    this.title = '',
    this.description = '',
    this.scheduleType = HabitScheduleType.daily,
    this.frequency = HabitFrequency.daily,
    this.interval = 1,
    this.weekdays = const [],
    this.monthDays = const [],
    this.rrule = '',
    this.reminderTime,
    this.goalType,
    this.goalTargetValue,
    this.goalTargetDate,
    this.startDate,
    this.endDate,
    this.areaId,
    this.tagIds = const [],
    this.kind = 'build',
    this.cue = '',
    this.stackPeriod,
    this.isWaitlisted = false,
  });

  final String title;
  final String description;
  final HabitScheduleType scheduleType;
  final HabitFrequency frequency;
  final int interval;
  final List<int> weekdays;
  final List<int> monthDays;
  final String rrule;
  final String? reminderTime;
  final HabitGoalType? goalType;
  final int? goalTargetValue;
  final DateTime? goalTargetDate;
  final DateTime? startDate;
  final DateTime? endDate;
  final String? areaId;
  final List<String> tagIds;
  final String kind;
  final String cue;
  final String? stackPeriod;
  final bool isWaitlisted;

  Map<String, dynamic> toJson() => {
        'title': title.trim(),
        'description': description.trim(),
        'schedule_type': scheduleType.wire,
        'frequency': frequency.wire,
        'interval': interval,
        'weekdays': weekdays,
        'month_days': monthDays,
        'rrule': rrule.trim(),
        if (reminderTime != null) 'reminder_time': reminderTime,
        if (goalType != null) 'goal_type': goalType!.wire,
        if (goalTargetValue != null) 'goal_target_value': goalTargetValue,
        if (goalTargetDate != null)
          'goal_target_date': formatApiDate(goalTargetDate!),
        'start_date': startDate == null ? null : formatApiDate(startDate!),
        'end_date': endDate == null ? null : formatApiDate(endDate!),
        'area_id': areaId,
        'tag_ids': tagIds,
        if (kind != 'build') 'kind': kind,
        if (cue.trim().isNotEmpty) 'cue': cue.trim(),
        if (stackPeriod != null) 'stack_period': stackPeriod,
        if (isWaitlisted) 'is_waitlisted': true,
      };
}
