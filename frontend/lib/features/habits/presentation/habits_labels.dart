import '../../../app/localization/generated/app_localizations.dart';
import '../../../core/design_system/components/surfaces.dart';
import '../domain/habit.dart';

String habitStatusLabel(AppLocalizations l10n, HabitStatus status) =>
    switch (status) {
      HabitStatus.active => l10n.habitsStatusActive,
      HabitStatus.paused => l10n.habitsStatusPaused,
      HabitStatus.completed => l10n.habitsStatusCompleted,
      HabitStatus.archived => l10n.habitsStatusArchived,
    };

BadgeTone habitStatusTone(HabitStatus status) => switch (status) {
      HabitStatus.active => BadgeTone.accent,
      HabitStatus.paused => BadgeTone.warning,
      HabitStatus.completed => BadgeTone.success,
      HabitStatus.archived => BadgeTone.neutral,
    };

String habitScheduleTypeLabel(AppLocalizations l10n, HabitScheduleType type) =>
    switch (type) {
      HabitScheduleType.daily => l10n.habitsScheduleDaily,
      HabitScheduleType.weekly => l10n.habitsScheduleWeekly,
      HabitScheduleType.monthly => l10n.habitsScheduleMonthly,
      HabitScheduleType.customRrule => l10n.habitsScheduleCustom,
    };

String habitFrequencyLabel(AppLocalizations l10n, HabitFrequency frequency) =>
    switch (frequency) {
      HabitFrequency.daily => l10n.habitsFrequencyDaily,
      HabitFrequency.weekly => l10n.habitsFrequencyWeekly,
      HabitFrequency.monthly => l10n.habitsFrequencyMonthly,
      HabitFrequency.custom => l10n.habitsFrequencyCustom,
    };

String habitGoalTypeLabel(AppLocalizations l10n, HabitGoalType type) =>
    switch (type) {
      HabitGoalType.streak => l10n.habitsGoalTypeStreak,
      HabitGoalType.targetCount => l10n.habitsGoalTypeTargetCount,
      HabitGoalType.consistency => l10n.habitsGoalTypeConsistency,
    };

String completionStatusLabel(AppLocalizations l10n, CompletionStatus status) =>
    switch (status) {
      CompletionStatus.pending => l10n.habitsCompletionPending,
      CompletionStatus.completed => l10n.habitsCompletionCompleted,
      CompletionStatus.skipped => l10n.habitsCompletionSkipped,
      CompletionStatus.failed => l10n.habitsCompletionFailed,
    };

BadgeTone completionStatusTone(CompletionStatus status) => switch (status) {
      CompletionStatus.pending => BadgeTone.neutral,
      CompletionStatus.completed => BadgeTone.success,
      CompletionStatus.skipped => BadgeTone.warning,
      CompletionStatus.failed => BadgeTone.error,
    };

String habitWeekdayLabel(AppLocalizations l10n, int day) => switch (day) {
      0 => l10n.habitsWeekdayMon,
      1 => l10n.habitsWeekdayTue,
      2 => l10n.habitsWeekdayWed,
      3 => l10n.habitsWeekdayThu,
      4 => l10n.habitsWeekdayFri,
      5 => l10n.habitsWeekdaySat,
      _ => l10n.habitsWeekdaySun,
    };

/// Human schedule summary for list rows (display only, no metric math).
String habitScheduleSummary(AppLocalizations l10n, HabitSchedule schedule) {
  final base = habitScheduleTypeLabel(l10n, schedule.scheduleType);
  if (schedule.scheduleType == HabitScheduleType.weekly &&
      schedule.weekdays.isNotEmpty) {
    final days =
        schedule.weekdays.map((d) => habitWeekdayLabel(l10n, d)).join(', ');
    return '$base · $days';
  }
  if (schedule.interval > 1) {
    return '$base · ${l10n.habitsEveryDays(schedule.interval)}';
  }
  return base;
}
