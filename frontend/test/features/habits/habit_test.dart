import 'package:flutter_test/flutter_test.dart';
import 'package:personal_os/features/habits/domain/habit.dart';

void main() {
  group('Habit', () {
    test('fromJson parses full HabitSerializer payload with nested objects', () {
      final habit = Habit.fromJson({
        'id': 'h-1',
        'owner_id': 'u-1',
        'title': 'Read',
        'description': 'Read 20 pages',
        'status': 'active',
        'schedule': {
          'schedule_type': 'weekly',
          'frequency': 'weekly',
          'interval': 1,
          'weekdays': [0, 2, 4],
          'month_days': [],
          'rrule': '',
          'reminder_time': '07:30',
        },
        'goal': {
          'goal_type': 'target_count',
          'target_value': 20,
          'target_date': '2027-01-01T00:00:00Z',
          'current_streak': 4,
          'longest_streak': 9,
          'total_completions': 12,
        },
        'statistics': {
          'total_completions': 12,
          'total_scheduled': 20,
          'current_streak': 4,
          'longest_streak': 9,
          'completion_rate': '60.00',
          'last_completed': '2026-12-19T08:00:00Z',
          'first_completed': '2026-11-01T08:00:00Z',
        },
        'start_date': '2026-11-01T00:00:00Z',
        'end_date': null,
        'archived_at': null,
        'created_at': '2026-10-30T09:00:00Z',
        'updated_at': '2026-12-19T09:00:00Z',
      });

      expect(habit.id, 'h-1');
      expect(habit.ownerId, 'u-1');
      expect(habit.title, 'Read');
      expect(habit.status, HabitStatus.active);
      expect(habit.schedule.scheduleType, HabitScheduleType.weekly);
      expect(habit.schedule.weekdays, [0, 2, 4]);
      expect(habit.schedule.reminderTime, '07:30');
      expect(habit.goal!.goalType, HabitGoalType.targetCount);
      expect(habit.goal!.targetValue, 20);
      expect(habit.goal!.currentStreak, 4);
      expect(habit.statistics!.totalCompletions, 12);
      expect(habit.statistics!.completionRate, 60);
      expect(habit.startDate!.toUtc(), DateTime.utc(2026, 11, 1));
      expect(habit.endDate, isNull);
      expect(habit.archivedAt, isNull);
    });

    test('fromJson lifts flat statistics and defaults missing fields', () {
      final habit = Habit.fromJson({
        'id': 'h-2',
        'title': 'Stretch',
        'status': 'paused',
        'current_streak': '3',
        'longest_streak': 7,
      });

      expect(habit.status, HabitStatus.paused);
      expect(habit.schedule.scheduleType, HabitScheduleType.daily);
      expect(habit.goal, isNull);
      expect(habit.statistics, isNotNull);
      expect(habit.statistics!.currentStreak, 3);
      expect(habit.statistics!.longestStreak, 7);
      expect(habit.statistics!.totalCompletions, 0);
      expect(habit.description, '');
    });

    test('fromJson handles missing statistics and unknown enums', () {
      final habit = Habit.fromJson({'id': 'h-3', 'status': 'mystery'});

      expect(habit.status, HabitStatus.active);
      expect(habit.statistics, isNull);
      expect(habit.goal, isNull);
      expect(habit.title, '');
    });
  });

  group('HabitSchedule', () {
    test('fromJson parses numeric lists and drops invalid entries', () {
      final schedule = HabitSchedule.fromJson({
        'schedule_type': 'custom_rrule',
        'frequency': 'custom',
        'interval': '3',
        'weekdays': [1, '2', null, 'x'],
        'month_days': ['15'],
        'rrule': 'FREQ=DAILY;INTERVAL=3',
        'reminder_time': '21:00',
      });

      expect(schedule.scheduleType, HabitScheduleType.customRrule);
      expect(schedule.frequency, HabitFrequency.custom);
      expect(schedule.interval, 3);
      expect(schedule.weekdays, [1, 2]);
      expect(schedule.monthDays, [15]);
      expect(schedule.rrule, 'FREQ=DAILY;INTERVAL=3');
      expect(schedule.reminderTime, '21:00');
    });

    test('fromJson defaults non-list and unknown values', () {
      final schedule = HabitSchedule.fromJson({
        'schedule_type': 'nope',
        'frequency': 'nope',
        'interval': null,
        'weekdays': 'mon',
        'month_days': 5,
      });

      expect(schedule.scheduleType, HabitScheduleType.daily);
      expect(schedule.frequency, HabitFrequency.daily);
      expect(schedule.interval, 1);
      expect(schedule.weekdays, isEmpty);
      expect(schedule.monthDays, isEmpty);
      expect(schedule.rrule, '');
      expect(schedule.reminderTime, isNull);
    });
  });

  group('HabitStatistics', () {
    test('fromJson parses decimal completion rate and dates', () {
      final stats = HabitStatistics.fromJson({
        'total_completions': '12',
        'total_scheduled': 20,
        'current_streak': 4,
        'longest_streak': 9,
        'completion_rate': '60.00',
        'last_completed': '2026-12-19T08:00:00Z',
        'first_completed': '2026-11-01T08:00:00Z',
      });

      expect(stats.totalCompletions, 12);
      expect(stats.totalScheduled, 20);
      expect(stats.currentStreak, 4);
      expect(stats.longestStreak, 9);
      expect(stats.completionRate, 60);
      expect(stats.lastCompleted!.toUtc(), DateTime.utc(2026, 12, 19, 8));
      expect(stats.firstCompleted!.toUtc(), DateTime.utc(2026, 11, 1, 8));
    });

    test('fromJson defaults when empty', () {
      final stats = HabitStatistics.fromJson(const {});

      expect(stats.totalCompletions, 0);
      expect(stats.totalScheduled, 0);
      expect(stats.currentStreak, 0);
      expect(stats.longestStreak, 0);
      expect(stats.completionRate, 0);
      expect(stats.lastCompleted, isNull);
      expect(stats.firstCompleted, isNull);
    });
  });

  group('HabitCompletion', () {
    test('fromJson parses status, date and notes', () {
      final completion = HabitCompletion.fromJson({
        'id': 'c-1',
        'habit_id': 'h-1',
        'completion_date': '2026-12-19T00:00:00Z',
        'status': 'skipped',
        'completed_at': null,
        'notes': 'Travel day',
        'created_at': '2026-12-19T07:00:00Z',
      });

      expect(completion.id, 'c-1');
      expect(completion.habitId, 'h-1');
      expect(completion.completionDate!.toUtc(), DateTime.utc(2026, 12, 19));
      expect(completion.status, CompletionStatus.skipped);
      expect(completion.completedAt, isNull);
      expect(completion.notes, 'Travel day');
    });

    test('fromJson defaults unknown status to pending', () {
      final completion = HabitCompletion.fromJson({'id': 'c-2', 'status': 'weird'});

      expect(completion.status, CompletionStatus.pending);
      expect(completion.notes, '');
      expect(completion.completionDate, isNull);
    });
  });

  group('HabitDue', () {
    test('fromJson parses today completion and streak info getters', () {
      final due = HabitDue.fromJson({
        'habit': {
          'id': 'h-1',
          'title': 'Read',
          'statistics': {'current_streak': 1, 'longest_streak': 2},
        },
        'is_due_today': true,
        'today_completion': {
          'id': 'c-1',
          'habit_id': 'h-1',
          'completion_date': '2026-12-20T00:00:00Z',
          'status': 'completed',
        },
        'streak_info': {'current_streak': 5, 'longest_streak': 9},
      });

      expect(due.habit.id, 'h-1');
      expect(due.isDueToday, isTrue);
      expect(due.isCompletedToday, isTrue);
      expect(due.isSkippedToday, isFalse);
      expect(due.currentStreak, 5);
      expect(due.longestStreak, 9);
    });

    test('detects skipped completion and falls back to habit statistics', () {
      final skipped = HabitDue.fromJson({
        'habit': {
          'id': 'h-2',
          'title': 'Stretch',
          'statistics': {'current_streak': 3, 'longest_streak': 7},
        },
        'today_completion': {'id': 'c-2', 'status': 'skipped'},
        'streak_info': <String, dynamic>{},
      });

      expect(skipped.isDueToday, isTrue);
      expect(skipped.isSkippedToday, isTrue);
      expect(skipped.isCompletedToday, isFalse);
      expect(skipped.currentStreak, 3);
      expect(skipped.longestStreak, 7);
    });

    test('fromJson tolerates missing nested payloads', () {
      final due = HabitDue.fromJson({'habit': {'id': 'h-3'}});

      expect(due.habit.id, 'h-3');
      expect(due.isCompletedToday, isFalse);
      expect(due.isSkippedToday, isFalse);
      expect(due.currentStreak, isNull);
      expect(due.longestStreak, isNull);
    });
  });

  group('DueToday', () {
    test('fromJson parses date, due habits and server summary counts', () {
      final due = DueToday.fromJson({
        'date': '2026-12-20T00:00:00Z',
        'due_habits': [
          {
            'habit': {'id': 'h-1', 'title': 'Read'},
            'is_due_today': true,
            'streak_info': {'current_streak': 5},
          },
          {
            'habit': {'id': 'h-2', 'title': 'Stretch'},
            'is_due_today': true,
            'today_completion': {'id': 'c-2', 'status': 'completed'},
          },
        ],
        'completed_today': 1,
        'total_due': 2,
        'completion_rate': '50.00',
      });

      expect(due.date!.toUtc(), DateTime.utc(2026, 12, 20));
      expect(due.dueHabits, hasLength(2));
      expect(due.dueHabits.first.habit.title, 'Read');
      expect(due.dueHabits.first.currentStreak, 5);
      expect(due.dueHabits.last.isCompletedToday, isTrue);
      expect(due.completedToday, 1);
      expect(due.totalDue, 2);
      expect(due.completionRate, 50);
    });

    test('fromJson defaults to empty list and zero counts', () {
      final due = DueToday.fromJson(const {});

      expect(due.date, isNull);
      expect(due.dueHabits, isEmpty);
      expect(due.completedToday, 0);
      expect(due.totalDue, 0);
      expect(due.completionRate, 0);
    });
  });

  group('HabitStreak', () {
    test('fromJson parses streak serializer payload', () {
      final streak = HabitStreak.fromJson({
        'habit_id': 'h-1',
        'habit_title': 'Read',
        'current_streak': '5',
        'longest_streak': 9,
        'last_completed': '2026-12-19T08:00:00Z',
      });

      expect(streak.habitId, 'h-1');
      expect(streak.habitTitle, 'Read');
      expect(streak.currentStreak, 5);
      expect(streak.longestStreak, 9);
      expect(streak.lastCompleted!.toUtc(), DateTime.utc(2026, 12, 19, 8));
    });

    test('fromJson defaults missing values', () {
      final streak = HabitStreak.fromJson({'habit_id': 'h-9'});

      expect(streak.habitTitle, '');
      expect(streak.currentStreak, 0);
      expect(streak.longestStreak, 0);
      expect(streak.lastCompleted, isNull);
    });
  });

  group('HabitDraft and HabitGoal', () {
    test('toJson sends all schedule fields and trims strings', () {
      final json = HabitDraft(
        title: '  Read  ',
        description: ' 20 pages ',
        scheduleType: HabitScheduleType.weekly,
        frequency: HabitFrequency.weekly,
        interval: 2,
        weekdays: const [0, 2, 4],
        monthDays: const [],
        rrule: ' FREQ=WEEKLY ',
        reminderTime: '07:30',
        startDate: DateTime(2026, 12, 1),
        endDate: DateTime(2027, 6, 1),
      ).toJson();

      expect(json, {
        'title': 'Read',
        'description': '20 pages',
        'schedule_type': 'weekly',
        'frequency': 'weekly',
        'interval': 2,
        'weekdays': [0, 2, 4],
        'month_days': <int>[],
        'rrule': 'FREQ=WEEKLY',
        'reminder_time': '07:30',
        'start_date': '2026-12-01',
        'end_date': '2027-06-01',
        'area_id': null,
        'tag_ids': <String>[],
      });
      expect(json.containsKey('goal_type'), isFalse);
      expect(json.containsKey('goal_target_value'), isFalse);
      expect(json.containsKey('goal_target_date'), isFalse);
    });

    test('toJson includes goal fields only when provided', () {
      final json = const HabitDraft(
        title: 'Run',
        goalType: HabitGoalType.consistency,
        goalTargetValue: 80,
        goalTargetDate: null,
      ).toJson();

      expect(json['goal_type'], 'consistency');
      expect(json['goal_target_value'], 80);
      expect(json.containsKey('goal_target_date'), isFalse);
      expect(json.containsKey('reminder_time'), isFalse);
      expect(json['start_date'], isNull);
      expect(json['end_date'], isNull);
      expect(json['weekdays'], isEmpty);
    });

    test('toJson formats goal target date', () {
      final json = HabitDraft(
        title: 'Run',
        goalType: HabitGoalType.streak,
        goalTargetValue: 30,
        goalTargetDate: DateTime(2027, 1, 31),
      ).toJson();

      expect(json['goal_type'], 'streak');
      expect(json['goal_target_value'], 30);
      expect(json['goal_target_date'], '2027-01-31');
    });

    test('HabitGoal.fromJson parses goal fields and defaults', () {
      final goal = HabitGoal.fromJson({
        'goal_type': 'streak',
        'target_value': '30',
        'target_date': '2027-01-31T00:00:00Z',
        'current_streak': 5,
        'longest_streak': 11,
        'total_completions': 40,
      });

      expect(goal.goalType, HabitGoalType.streak);
      expect(goal.targetValue, 30);
      expect(goal.targetDate!.toUtc(), DateTime.utc(2027, 1, 31));
      expect(goal.currentStreak, 5);
      expect(goal.longestStreak, 11);
      expect(goal.totalCompletions, 40);

      final empty = HabitGoal.fromJson(const {});
      expect(empty.goalType, HabitGoalType.streak);
      expect(empty.targetValue, 0);
      expect(empty.targetDate, isNull);
    });

    test('enum fromWire maps unknown values to defaults', () {
      expect(HabitStatus.fromWire('archived'), HabitStatus.archived);
      expect(HabitStatus.fromWire('nope'), HabitStatus.active);
      expect(HabitScheduleType.fromWire('monthly'), HabitScheduleType.monthly);
      expect(HabitScheduleType.fromWire(null), HabitScheduleType.daily);
      expect(HabitFrequency.fromWire('custom'), HabitFrequency.custom);
      expect(HabitFrequency.fromWire('nope'), HabitFrequency.daily);
      expect(HabitGoalType.fromWire('target_count'), HabitGoalType.targetCount);
      expect(HabitGoalType.fromWire('nope'), HabitGoalType.streak);
      expect(CompletionStatus.fromWire('failed'), CompletionStatus.failed);
      expect(CompletionStatus.fromWire('nope'), CompletionStatus.pending);
    });
  });
}
