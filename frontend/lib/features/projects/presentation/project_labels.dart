import '../../../app/localization/generated/app_localizations.dart';
import '../../../core/design_system/components/surfaces.dart';
import '../domain/project.dart';

String projectStatusLabel(AppLocalizations l10n, ProjectStatus status) =>
    switch (status) {
      ProjectStatus.idea => l10n.projectStatusIdea,
      ProjectStatus.research => l10n.projectStatusResearch,
      ProjectStatus.planning => l10n.projectStatusPlanning,
      ProjectStatus.inProgress => l10n.projectStatusInProgress,
      ProjectStatus.testing => l10n.projectStatusTesting,
      ProjectStatus.completed => l10n.projectStatusCompleted,
      ProjectStatus.onHold => l10n.projectStatusOnHold,
      ProjectStatus.cancelled => l10n.projectStatusCancelled,
    };

BadgeTone projectStatusTone(ProjectStatus status) => switch (status) {
      ProjectStatus.idea => BadgeTone.neutral,
      ProjectStatus.research => BadgeTone.info,
      ProjectStatus.planning => BadgeTone.info,
      ProjectStatus.inProgress => BadgeTone.accent,
      ProjectStatus.testing => BadgeTone.warning,
      ProjectStatus.completed => BadgeTone.success,
      ProjectStatus.onHold => BadgeTone.warning,
      ProjectStatus.cancelled => BadgeTone.error,
    };

String projectPriorityLabel(AppLocalizations l10n, ProjectPriority priority) =>
    switch (priority) {
      ProjectPriority.low => l10n.projectPriorityLow,
      ProjectPriority.medium => l10n.projectPriorityMedium,
      ProjectPriority.high => l10n.projectPriorityHigh,
      ProjectPriority.urgent => l10n.projectPriorityUrgent,
    };

BadgeTone projectPriorityTone(ProjectPriority priority) => switch (priority) {
      ProjectPriority.low => BadgeTone.neutral,
      ProjectPriority.medium => BadgeTone.info,
      ProjectPriority.high => BadgeTone.warning,
      ProjectPriority.urgent => BadgeTone.error,
    };

String milestoneStatusLabel(AppLocalizations l10n, MilestoneStatus status) =>
    switch (status) {
      MilestoneStatus.notStarted => l10n.milestoneStatusNotStarted,
      MilestoneStatus.inProgress => l10n.milestoneStatusInProgress,
      MilestoneStatus.completed => l10n.milestoneStatusCompleted,
      MilestoneStatus.overdue => l10n.milestoneStatusOverdue,
      MilestoneStatus.cancelled => l10n.milestoneStatusCancelled,
    };

BadgeTone milestoneStatusTone(MilestoneStatus status) => switch (status) {
      MilestoneStatus.notStarted => BadgeTone.neutral,
      MilestoneStatus.inProgress => BadgeTone.accent,
      MilestoneStatus.completed => BadgeTone.success,
      MilestoneStatus.overdue => BadgeTone.error,
      MilestoneStatus.cancelled => BadgeTone.neutral,
    };

String workflowStageLabel(AppLocalizations l10n, WorkflowStage stage) =>
    switch (stage) {
      WorkflowStage.backlog => l10n.workflowStageBacklog,
      WorkflowStage.todo => l10n.workflowStageTodo,
      WorkflowStage.inProgress => l10n.workflowStageInProgress,
      WorkflowStage.review => l10n.workflowStageReview,
      WorkflowStage.done => l10n.workflowStageDone,
    };

BadgeTone workflowStageTone(WorkflowStage stage) => switch (stage) {
      WorkflowStage.backlog => BadgeTone.neutral,
      WorkflowStage.todo => BadgeTone.info,
      WorkflowStage.inProgress => BadgeTone.accent,
      WorkflowStage.review => BadgeTone.warning,
      WorkflowStage.done => BadgeTone.success,
    };
