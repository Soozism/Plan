import '../../../app/localization/generated/app_localizations.dart';
import '../../../core/design_system/components/surfaces.dart';
import '../domain/goal.dart';

String goalStatusLabel(AppLocalizations l10n, GoalStatus status) =>
    switch (status) {
      GoalStatus.notStarted => l10n.goalStatusNotStarted,
      GoalStatus.inProgress => l10n.goalStatusInProgress,
      GoalStatus.completed => l10n.goalStatusCompleted,
      GoalStatus.onHold => l10n.goalStatusOnHold,
      GoalStatus.cancelled => l10n.goalStatusCancelled,
    };

BadgeTone goalStatusTone(GoalStatus status) => switch (status) {
      GoalStatus.notStarted => BadgeTone.neutral,
      GoalStatus.inProgress => BadgeTone.accent,
      GoalStatus.completed => BadgeTone.success,
      GoalStatus.onHold => BadgeTone.warning,
      GoalStatus.cancelled => BadgeTone.error,
    };

String goalTypeLabel(AppLocalizations l10n, GoalType type) => switch (type) {
      GoalType.longTerm => l10n.goalTypeLongTerm,
      GoalType.shortTerm => l10n.goalTypeShortTerm,
      GoalType.objective => l10n.goalTypeObjective,
    };

String keyResultTypeLabel(AppLocalizations l10n, KeyResultType type) =>
    switch (type) {
      KeyResultType.number => l10n.goalKeyResultTypeNumber,
      KeyResultType.percentage => l10n.goalKeyResultTypePercentage,
      KeyResultType.boolean => l10n.goalKeyResultTypeBoolean,
      KeyResultType.currency => l10n.goalKeyResultTypeCurrency,
      KeyResultType.duration => l10n.goalKeyResultTypeDuration,
    };

String milestoneStatusLabel(AppLocalizations l10n, MilestoneStatus status) =>
    switch (status) {
      MilestoneStatus.pending => l10n.goalMilestoneStatusPending,
      MilestoneStatus.inProgress => l10n.goalMilestoneStatusInProgress,
      MilestoneStatus.completed => l10n.goalMilestoneStatusCompleted,
      MilestoneStatus.overdue => l10n.goalMilestoneStatusOverdue,
    };

BadgeTone milestoneStatusTone(MilestoneStatus status) => switch (status) {
      MilestoneStatus.pending => BadgeTone.neutral,
      MilestoneStatus.inProgress => BadgeTone.accent,
      MilestoneStatus.completed => BadgeTone.success,
      MilestoneStatus.overdue => BadgeTone.error,
    };

/// Formats numeric values without trailing `.0` noise.
String formatMetric(double value) {
  if (value == value.roundToDouble()) return value.round().toString();
  return value.toStringAsFixed(2).replaceFirst(RegExp(r'0+$'), '');
}
