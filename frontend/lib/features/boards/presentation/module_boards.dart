/// Per-module kanban boards (feature 16) + horizons (28) + smart
/// filters (35) + blocked/next-action (9) + money on cards (10) +
/// people cadence board & today injection (46).
///
/// Drag is optimistic: the card moves immediately via a local override,
/// the PATCH runs against the existing endpoint, and a failure rolls
/// the override back with a snackbar. Success refreshes the module
/// controller so list and board stay one dataset.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/localization/generated/app_localizations.dart';
import '../../../core/api/api_result.dart';
import '../../../core/design_system/components/async_region.dart';
import '../../../core/design_system/components/surfaces.dart';
import '../../../core/design_system/tokens.dart';
import '../../../core/design_system/typography.dart';
import '../../../core/utils/jalali.dart';
import '../../finance/presentation/finance_controller.dart';
import '../../goals/domain/goal.dart';
import '../../goals/presentation/goals_controller.dart';
import '../../goals/presentation/goals_labels.dart';
import '../../people/domain/contact.dart';
import '../../people/presentation/people_controller.dart';
import '../../planner/domain/planner_task.dart';
import '../../planner/presentation/tasks_controller.dart';
import '../../projects/domain/project.dart';
import '../../projects/presentation/project_labels.dart';
import '../../projects/presentation/projects_controller.dart';
import '../data/boards_repository.dart';
import '../domain/boards.dart';
import 'board_widgets.dart';

/// Shared optimistic-move plumbing for every module board.
mixin _OptimisticMove<T extends ConsumerStatefulWidget> on ConsumerState<T> {
  final Map<String, String> overrides = {};

  Future<void> move(
    String id,
    String toKey,
    Future<ApiResult<void>> Function() patch, {
    VoidCallback? onSuccess,
  }) async {
    final previous = overrides[id];
    setState(() => overrides[id] = toKey);
    final res = await patch();
    if (!mounted) return;
    if (res.isSuccess) {
      onSuccess?.call();
    } else {
      setState(() {
        if (previous == null) {
          overrides.remove(id);
        } else {
          overrides[id] = previous;
        }
      });
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context).p2MoveFailed),
        ),
      );
    }
  }
}

String _taskStatusLabel(TaskStatus s) => switch (s) {
      TaskStatus.inbox => 'Inbox',
      TaskStatus.todo => 'To do',
      TaskStatus.inProgress => 'In progress',
      TaskStatus.done => 'Done',
      TaskStatus.cancelled => 'Cancelled',
    };

bool _smartMatch(PlannerTask task, String? key) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  return switch (key) {
    null => true,
    'next_actions' => task.isOpen && !task.isBlocked,
    'blocked' => task.isBlocked || task.blockedByIds.isNotEmpty,
    'overdue' => task.isOverdue,
    'due_today' => task.dueDate != null &&
        DateTime(task.dueDate!.year, task.dueDate!.month, task.dueDate!.day) ==
            today,
    'high_priority' => task.priority == TaskPriority.high ||
        task.priority == TaskPriority.urgent,
    'no_project' => task.projectId == null,
    'waiting' => task.contactIds.isNotEmpty,
    _ => true,
  };
}

/// Tasks kanban: by status, or by Things horizon (28).
class TasksBoard extends ConsumerStatefulWidget {
  const TasksBoard({super.key, this.onTapTask});

  final void Function(PlannerTask task)? onTapTask;

  @override
  ConsumerState<TasksBoard> createState() => _TasksBoardState();
}

class _TasksBoardState extends ConsumerState<TasksBoard> with _OptimisticMove {
  bool _byHorizon = false;
  String? _smartFilter;

  String _keyOf(PlannerTask task) {
    final override = overrides[task.id];
    if (override != null) return override;
    if (_byHorizon) {
      return (Horizon.fromWire(task.horizon) ??
              Horizon.derive(
                status: task.status.wire,
                startDate: task.startDate,
                dueDate: task.dueDate,
              ))
          .wire;
    }
    return task.status.wire;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final tasks = ref.watch(tasksControllerProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: Space.sm,
          runSpacing: Space.sm,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            ChoiceChip(
              label: Text(l10n.navTasks),
              selected: !_byHorizon,
              onSelected: (_) => setState(() {
                _byHorizon = false;
                overrides.clear();
              }),
                          ),
            ChoiceChip(
              label: Text(l10n.p2Horizons),
              selected: _byHorizon,
              onSelected: (_) => setState(() {
                _byHorizon = true;
                overrides.clear();
              }),
                          ),
          ],
        ),
        const SizedBox(height: Space.sm),
        SmartFilterChips(
          selected: _smartFilter,
          onChanged: (f) => setState(() => _smartFilter = f?.key),
        ),
        const SizedBox(height: Space.md),
        Expanded(
          child: AsyncRegion<TaskListState>(
            value: tasks,
            loading: const SkeletonRows(rows: 6),
            onRetry: () => ref.read(tasksControllerProvider.notifier).refresh(),
            builder: (state) {
              final items = state.items
                  .where((t) => _smartMatch(t, _smartFilter))
                  .toList();
              final order = _byHorizon
                  ? [
                      for (final h in Horizon.values)
                        (h.wire, horizonLabel(l10n, h)),
                    ]
                  : [
                      for (final s in TaskStatus.values)
                        (s.wire, _taskStatusLabel(s)),
                    ];
              return KanbanBoard<PlannerTask>(
                columns: groupColumns(
                  items,
                  keyOf: _keyOf,
                  order: order,
                  toneOf: (key) => switch (key) {
                    'done' || 'logbook' => BadgeTone.success,
                    'in_progress' || 'today' => BadgeTone.accent,
                    'inbox' => BadgeTone.warning,
                    _ => BadgeTone.neutral,
                  },
                ),
                onMove: (task, from, to) => move(
                  task.id,
                  to,
                  () => _byHorizon
                      ? ref
                          .read(boardsRepositoryProvider)
                          .moveTaskHorizon(task.id, to)
                      : ref
                          .read(boardsRepositoryProvider)
                          .moveTaskStatus(task.id, to),
                  onSuccess: () =>
                      ref.read(tasksControllerProvider.notifier).refresh(),
                ),
                cardBuilder: (context, task) => BoardCard(
                  title: task.title,
                  subtitle: [
                    if (task.projectName != null) task.projectName!,
                    if (task.goalTitle != null) task.goalTitle!,
                    if (task.dueDate != null)
                      formatAppDate(task.dueDate!, locale),
                  ].join(' · '),
                  onTap: () => widget.onTapTask?.call(task),
                  badges: [
                    if (task.isBlocked || task.blockedByIds.isNotEmpty)
                      AppBadge(label: l10n.p2Blocked, tone: BadgeTone.error),
                    if (task.isNextAction)
                      AppBadge(
                          label: l10n.p2NextAction, tone: BadgeTone.success),
                    if (task.rolloverCount > 0)
                      AppBadge(
                        label: l10n.p2Rollover(
                            formatAppCount(task.rolloverCount, locale)),
                        tone: BadgeTone.warning,
                      ),
                    if (task.isOverdue)
                      AppBadge(
                          label: l10n.p2FilterOverdue, tone: BadgeTone.error),
                  ],
                  footer: MoneyStrip(
                    spent: task.amount,
                    currency: task.currencyCode,
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

/// Projects kanban by workflow stage (16); outcome + target (36),
/// money vs budget (10), no-next-action flag (9/14).
class ProjectsBoard extends ConsumerStatefulWidget {
  const ProjectsBoard({super.key});

  @override
  ConsumerState<ProjectsBoard> createState() => _ProjectsBoardState();
}

class _ProjectsBoardState extends ConsumerState<ProjectsBoard>
    with _OptimisticMove {
  String _stageOf(Project project) {
    final override = overrides[project.id];
    if (override != null) return override;
    final explicit = project.currentStage;
    if (explicit != null &&
        WorkflowStage.values.any((s) => s.wire == explicit)) {
      return explicit;
    }
    return switch (project.status) {
      ProjectStatus.idea || ProjectStatus.research => 'backlog',
      ProjectStatus.planning => 'todo',
      ProjectStatus.inProgress || ProjectStatus.testing => 'in_progress',
      ProjectStatus.completed => 'done',
      ProjectStatus.onHold || ProjectStatus.cancelled => 'backlog',
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final projects = ref.watch(projectsControllerProvider);
    return AsyncRegion<ProjectListState>(
      value: projects,
      loading: const SkeletonRows(rows: 6),
      onRetry: () => ref.read(projectsControllerProvider.notifier).refresh(),
      builder: (state) => KanbanBoard<Project>(
        columns: groupColumns(
          state.items,
          keyOf: _stageOf,
          order: [
            for (final s in WorkflowStage.values)
              (s.wire, workflowStageLabel(l10n, s)),
          ],
          toneOf: (key) => workflowStageTone(WorkflowStage.fromWire(key)),
        ),
        onMove: (project, from, to) => move(
          project.id,
          to,
          () => ref
              .read(boardsRepositoryProvider)
              .moveProjectStage(project.id, to),
          onSuccess: () =>
              ref.read(projectsControllerProvider.notifier).refresh(),
        ),
        cardBuilder: (context, project) => BoardCard(
          title: project.title,
          subtitle: project.outcome.isNotEmpty
              ? project.outcome
              : project.description,
          onTap: () => context.go('/projects/${project.id}'),
          badges: [
            AppBadge(
              label: projectStatusLabel(l10n, project.status),
              tone: projectStatusTone(project.status),
            ),
            if (project.targetDate != null)
              AppBadge(
                label:
                    '${l10n.p2TargetDate}: ${formatAppDate(project.targetDate!, locale)}',
              ),
            if (project.hasNextAction == false && !project.isClosed)
              AppBadge(
                label: l10n.p2ProjectsNoNext,
                tone: BadgeTone.warning,
              ),
          ],
          footer: MoneyStrip(
            spent: project.rollup?.spentAmount,
            budget: project.rollup?.budgetAmount ??
                project.budget?.toStringAsFixed(0),
            currency: project.rollup?.currencyCode ?? project.budgetCurrency,
          ),
        ),
      ),
    );
  }
}

/// Goals kanban by health (16).
class GoalsBoard extends ConsumerStatefulWidget {
  const GoalsBoard({super.key});

  @override
  ConsumerState<GoalsBoard> createState() => _GoalsBoardState();
}

class _GoalsBoardState extends ConsumerState<GoalsBoard> with _OptimisticMove {
  String _healthOf(Goal goal) {
    final override = overrides[goal.id];
    if (override != null) return override;
    final explicit = goal.health;
    if (explicit != null) return explicit;
    return switch (deriveGoalHealth(
      status: goal.status.wire,
      progress: goal.progress?.percentage ?? goal.rollup?.krPercent,
      startDate: goal.startDate,
      targetDate: goal.targetDate,
    )) {
      GoalHealth.onTrack => 'on_track',
      GoalHealth.atRisk => 'at_risk',
      GoalHealth.offTrack => 'off_track',
      GoalHealth.done => 'done',
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final goals = ref.watch(goalsControllerProvider);
    return AsyncRegion<GoalListState>(
      value: goals,
      loading: const SkeletonRows(rows: 6),
      onRetry: () => ref.read(goalsControllerProvider.notifier).refresh(),
      builder: (state) => KanbanBoard<Goal>(
        columns: groupColumns(
          state.items,
          keyOf: _healthOf,
          order: [
            ('on_track', healthLabel(l10n, GoalHealth.onTrack)),
            ('at_risk', healthLabel(l10n, GoalHealth.atRisk)),
            ('off_track', healthLabel(l10n, GoalHealth.offTrack)),
            ('done', healthLabel(l10n, GoalHealth.done)),
          ],
          toneOf: (key) => switch (key) {
            'on_track' => BadgeTone.success,
            'at_risk' => BadgeTone.warning,
            'off_track' => BadgeTone.error,
            _ => BadgeTone.neutral,
          },
        ),
        onMove: (goal, from, to) => move(
          goal.id,
          to,
          () => ref.read(boardsRepositoryProvider).moveGoalHealth(goal.id, to),
          onSuccess: () => ref.read(goalsControllerProvider.notifier).refresh(),
        ),
        cardBuilder: (context, goal) {
          final progress = goal.progress?.percentage ?? goal.rollup?.krPercent;
          return BoardCard(
            title: goal.title,
            subtitle: goal.outcome.isNotEmpty ? goal.outcome : goal.description,
            onTap: () => context.go('/goals/${goal.id}'),
            badges: [
              AppBadge(
                label: goalStatusLabel(l10n, goal.status),
                tone: goalStatusTone(goal.status),
              ),
              if (goal.targetDate != null)
                AppBadge(
                  label:
                      '${l10n.p2TargetDate}: ${formatAppDate(goal.targetDate!, locale)}',
                ),
              if (progress != null)
                AppBadge(
                  label: '${formatAppCount(progress.round(), locale)}%',
                  tone: BadgeTone.accent,
                ),
            ],
            footer: MoneyStrip(
              spent: goal.rollup?.spentAmount,
              budget: goal.rollup?.budgetAmount,
              currency: goal.rollup?.currencyCode,
            ),
          );
        },
      ),
    );
  }
}

/// People cadence board (46): overdue / this week / good / dormant.
class PeopleCadenceBoard extends ConsumerStatefulWidget {
  const PeopleCadenceBoard({super.key});

  @override
  ConsumerState<PeopleCadenceBoard> createState() => _PeopleCadenceBoardState();
}

class _PeopleCadenceBoardState extends ConsumerState<PeopleCadenceBoard>
    with _OptimisticMove {
  String _keyOf(Contact contact) {
    final override = overrides[contact.id];
    if (override != null) return override;
    if (contact.cadenceStatus != null) {
      return switch (cadenceStatusFromWire(contact.cadenceStatus)) {
        CadenceStatus.overdue => 'overdue',
        CadenceStatus.thisWeek => 'this_week',
        CadenceStatus.good => 'good',
        CadenceStatus.dormant => 'dormant',
      };
    }
    return switch (deriveCadence(
      cadenceDays: contact.cadenceDays,
      lastTouch: contact.lastTouch ?? contact.rollup?.lastContactAt,
      nextDue: contact.nextDue,
      archived: contact.isArchived,
    )) {
      CadenceStatus.overdue => 'overdue',
      CadenceStatus.thisWeek => 'this_week',
      CadenceStatus.good => 'good',
      CadenceStatus.dormant => 'dormant',
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final people = ref.watch(peopleControllerProvider);
    return AsyncRegion<PeopleListState>(
      value: people,
      loading: const SkeletonRows(rows: 6),
      onRetry: () => ref.read(peopleControllerProvider.notifier).refresh(),
      builder: (state) => KanbanBoard<Contact>(
        columns: groupColumns(
          state.items,
          keyOf: _keyOf,
          order: [
            ('overdue', cadenceLabel(l10n, CadenceStatus.overdue)),
            ('this_week', cadenceLabel(l10n, CadenceStatus.thisWeek)),
            ('good', cadenceLabel(l10n, CadenceStatus.good)),
            ('dormant', cadenceLabel(l10n, CadenceStatus.dormant)),
          ],
          toneOf: (key) => switch (key) {
            'overdue' => BadgeTone.error,
            'this_week' => BadgeTone.warning,
            'good' => BadgeTone.success,
            _ => BadgeTone.neutral,
          },
        ),
        onMove: (contact, from, to) => move(
          contact.id,
          to,
          () => ref
              .read(boardsRepositoryProvider)
              .moveContactCadence(contact.id, to),
          onSuccess: () =>
              ref.read(peopleControllerProvider.notifier).refresh(),
        ),
        cardBuilder: (context, contact) {
          final lastTouch = contact.lastTouch ?? contact.rollup?.lastContactAt;
          return BoardCard(
            title: contact.name,
            subtitle: contact.context.isNotEmpty
                ? contact.context
                : contact.description,
            leading: AppAvatar(name: contact.name, id: contact.id, size: 28),
            onTap: () => context.go('/people/${contact.id}'),
            badges: [
              AppBadge(
                label: lastTouch == null
                    ? l10n.p2NeverContacted
                    : '${l10n.p2LastTouch}: ${formatAppDate(lastTouch, locale)}',
              ),
              if (contact.nextDue != null)
                AppBadge(
                  label:
                      '${l10n.p2NextDue}: ${formatAppDate(contact.nextDue!, locale)}',
                  tone: BadgeTone.warning,
                ),
              if (contact.openPromise.isNotEmpty)
                AppBadge(
                  label: '${l10n.p2OpenPromise}: ${contact.openPromise}',
                  tone: BadgeTone.accent,
                ),
            ],
            footer: MoneyStrip(
              spent: contact.amount ?? contact.rollup?.spentAmount,
              currency: contact.currencyCode ?? contact.rollup?.currencyCode,
            ),
          );
        },
      ),
    );
  }
}

/// Today injection card (46): who to reach out to, with context and
/// the open promise — a bare name gets ignored, context does not.
class ReachOutTodayCard extends ConsumerWidget {
  const ReachOutTodayCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final t = context.type;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final people = ref.watch(peopleControllerProvider);
    return AppPanel(
      title: l10n.p2ReachOutToday,
      child: AsyncRegion<PeopleListState>(
        value: people,
        loading: const SkeletonRows(rows: 3),
        onRetry: () => ref.read(peopleControllerProvider.notifier).refresh(),
        builder: (state) {
          final due = state.items.where((contact) {
            final status = contact.cadenceStatus != null
                ? cadenceStatusFromWire(contact.cadenceStatus)
                : deriveCadence(
                    cadenceDays: contact.cadenceDays,
                    lastTouch:
                        contact.lastTouch ?? contact.rollup?.lastContactAt,
                    nextDue: contact.nextDue,
                    archived: contact.isArchived,
                  );
            return status == CadenceStatus.overdue ||
                status == CadenceStatus.thisWeek;
          }).toList();
          if (due.isEmpty) {
            return Text(l10n.p2CadenceGood, style: t.bodySecondary);
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final contact in due.take(5))
                Material(
                    color: Colors.transparent,
                    child: ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: AppAvatar(
                          name: contact.name, id: contact.id, size: 30),
                      title: Text(contact.name, style: t.body),
                      subtitle: Text(
                        [
                          if (contact.context.isNotEmpty) contact.context,
                          if (contact.openPromise.isNotEmpty)
                            '${l10n.p2OpenPromise}: ${contact.openPromise}',
                          if (contact.nextDue != null)
                            '${l10n.p2NextDue}: ${formatAppDate(contact.nextDue!, locale)}',
                        ].join(' · '),
                        style: t.caption,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing:
                          const Icon(Icons.arrow_forward_rounded, size: 16),
                      onTap: () => context.go('/people/${contact.id}'),
                    )),
            ],
          );
        },
      ),
    );
  }
}

/// Finance envelopes kanban by funding status (16).
class FinanceEnvelopesBoard extends ConsumerStatefulWidget {
  const FinanceEnvelopesBoard({super.key});

  @override
  ConsumerState<FinanceEnvelopesBoard> createState() =>
      _FinanceEnvelopesBoardState();
}

class _FinanceEnvelopesBoardState extends ConsumerState<FinanceEnvelopesBoard>
    with _OptimisticMove {
  String _keyOf(BudgetOverview overview) {
    final budget = overview.budget;
    final override = overrides[budget.id];
    if (override != null) return override;
    if (budget.fundingStatus != null) return budget.fundingStatus!;
    return switch (deriveFunding(
      spent: double.tryParse(overview.performance?.spent ?? ''),
      budget: double.tryParse(budget.targetAmount ?? budget.amount ?? ''),
      funded: double.tryParse(budget.fundedAmount ?? ''),
      isOverBudget: overview.performance?.isOverBudget,
    )) {
      FundingStatus.funded => 'funded',
      FundingStatus.partial => 'partial',
      FundingStatus.unfunded => 'unfunded',
      FundingStatus.overspent => 'overspent',
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final budgets = ref.watch(financeBudgetOverviewProvider);
    return AsyncRegion<List<BudgetOverview>>(
      value: budgets,
      loading: const SkeletonRows(rows: 6),
      onRetry: () => ref.invalidate(financeBudgetOverviewProvider),
      builder: (items) => KanbanBoard<BudgetOverview>(
        columns: groupColumns(
          items,
          keyOf: _keyOf,
          order: [
            ('funded', fundingLabel(l10n, FundingStatus.funded)),
            ('partial', fundingLabel(l10n, FundingStatus.partial)),
            ('unfunded', fundingLabel(l10n, FundingStatus.unfunded)),
            ('overspent', fundingLabel(l10n, FundingStatus.overspent)),
          ],
          toneOf: (key) => switch (key) {
            'funded' => BadgeTone.success,
            'partial' => BadgeTone.warning,
            'overspent' => BadgeTone.error,
            _ => BadgeTone.neutral,
          },
        ),
        onMove: (overview, from, to) => move(
          overview.budget.id,
          to,
          () => ref
              .read(boardsRepositoryProvider)
              .moveBudgetFunding(overview.budget.id, to),
          onSuccess: () => ref.invalidate(financeBudgetOverviewProvider),
        ),
        cardBuilder: (context, overview) {
          final budget = overview.budget;
          return BoardCard(
            title: budget.name,
            subtitle: budget.categoryName,
            badges: [
              if (overview.performance?.isNearLimit == true)
                AppBadge(label: l10n.p2BudgetAlerts, tone: BadgeTone.warning),
              if (budget.goalId != null)
                AppBadge(label: l10n.navGoals, tone: BadgeTone.accent),
              if (budget.projectId != null)
                AppBadge(label: l10n.navProjects, tone: BadgeTone.accent),
            ],
            footer: MoneyStrip(
              spent: overview.performance?.spent ?? budget.fundedAmount,
              budget: budget.targetAmount ?? budget.amount,
              currency: budget.currencyCode,
            ),
          );
        },
      ),
    );
  }
}
