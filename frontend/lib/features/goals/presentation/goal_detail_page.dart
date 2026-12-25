import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/localization/generated/app_localizations.dart';
import '../../../core/design_system/components/async_region.dart';
import '../../../core/design_system/components/buttons.dart';
import '../../../core/design_system/components/surfaces.dart';
import '../../../core/design_system/tokens.dart';
import '../../../core/design_system/typography.dart';
import '../../../core/errors/error_copy.dart';
import '../../boards/presentation/board_widgets.dart';
import '../domain/goal.dart';
import 'goals_controller.dart';
import 'goals_forms.dart';
import 'goals_labels.dart';
import '../../../core/utils/jalali.dart';
import '../../relations/domain/relations.dart';
import '../../phase3/presentation/phase3_sections.dart';
import '../../finance/presentation/transactions_section.dart';
import '../../planner/presentation/tasks_page.dart';
import '../../relations/presentation/direct_add.dart';
import '../../relations/presentation/related_panel.dart';

class GoalDetailPage extends ConsumerStatefulWidget {
  const GoalDetailPage({super.key, required this.goalId});

  final String goalId;

  @override
  ConsumerState<GoalDetailPage> createState() => _GoalDetailPageState();
}

class _GoalDetailPageState extends ConsumerState<GoalDetailPage> {
  Future<void> _refresh() async {
    ref.invalidate(goalDetailProvider(widget.goalId));
    try {
      await ref.read(goalDetailProvider(widget.goalId).future);
    } on Object {
      // AsyncRegion renders the failure.
    }
  }

  Future<void> _run(Goal goal, String action) async {
    final deleted = await handleGoalAction(context, ref, goal, action);
    if (deleted && mounted) context.go('/goals');
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final detail = ref.watch(goalDetailProvider(widget.goalId));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: AppButton(
            label: l10n.goalsBack,
            variant: AppButtonVariant.link,
            icon: Icons.arrow_back_rounded,
            onPressed: () => context.go('/goals'),
          ),
        ),
        const SizedBox(height: Space.sm),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _refresh,
            child: AsyncRegion<GoalDetail>(
              value: detail,
              loading: const SingleChildScrollView(
                physics: AlwaysScrollableScrollPhysics(),
                child: SkeletonBlock(height: 320),
              ),
              onRetry: () => ref.invalidate(goalDetailProvider(widget.goalId)),
              scrollableError: true,
              builder: (data) => LayoutBuilder(
                builder: (context, constraints) {
                  final wide = constraints.maxWidth >= 900;
                  final overview = _GoalOverview(
                    goal: data.goal,
                    progress: data.progress,
                    onAction: (action) => _run(data.goal, action),
                  );
                  final keyResults = _KeyResultsPanel(
                      goalId: data.goal.id, keyResults: data.keyResults);
                  final milestones = _MilestonesPanel(
                      goalId: data.goal.id, milestones: data.milestones);
                  final relations = RelationsSection(
                    entityType: EntityTypes.goal,
                    entityId: data.goal.id,
                  );
                  final directAdd = _GoalDirectAdd(goal: data.goal);
                  return SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    child: wide
                        ? Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                flex: 5,
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    overview,
                                    const SizedBox(height: Space.md),
                                    directAdd,
                                    const SizedBox(height: Space.md),
                                    relations,
                                  ],
                                ),
                              ),
                              const SizedBox(width: Space.lg),
                              Expanded(
                                flex: 6,
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    keyResults,
                                    const SizedBox(height: Space.md),
                                    milestones,
                                  ],
                                ),
                              ),
                            ],
                          )
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              overview,
                              const SizedBox(height: Space.md),
                              directAdd,
                              const SizedBox(height: Space.md),
                              keyResults,
                              const SizedBox(height: Space.md),
                              milestones,
                              const SizedBox(height: Space.md),
                              relations,
                            ],
                          ),
                  );
                },
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _Meta extends StatelessWidget {
  const _Meta({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final t = context.type;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, style: t.caption),
        const SizedBox(height: 2),
        Text(value, style: t.body),
      ],
    );
  }
}

class _GoalOverview extends StatelessWidget {
  const _GoalOverview(
      {required this.goal, required this.progress, required this.onAction});

  final Goal goal;
  final GoalProgress? progress;
  final ValueChanged<String> onAction;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final t = context.type;
    final p = progress;

    return AppPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: Space.xs,
            runSpacing: Space.xs,
            children: [
              AppBadge(
                  label: goalStatusLabel(l10n, goal.status),
                  tone: goalStatusTone(goal.status)),
              AppBadge(label: goalTypeLabel(l10n, goal.goalType)),
              AreaChip(
                  areaId: goal.areaId,
                  areaName: goal.areaName,
                  areaColor: goal.areaColor),
            ],
          ),
          if (goal.rollup != null) ...[
            const SizedBox(height: Space.sm),
            RollupChips(rollup: goal.rollup),
          ],
          const SizedBox(height: Space.sm),
          Text(goal.title, style: t.pageTitle),
          if (goal.outcome.isNotEmpty) ...[
            const SizedBox(height: Space.sm),
            Text('${l10n.p2Outcome}: ${goal.outcome}', style: t.body),
          ],
          const SizedBox(height: Space.sm),
          MoneyStrip(
            spent: goal.rollup?.spentAmount,
            budget: goal.rollup?.budgetAmount,
            currency: goal.rollup?.currencyCode,
          ),
          if (goal.description.isNotEmpty) ...[
            const SizedBox(height: Space.sm),
            Text(goal.description, style: t.body),
          ],
          if (goal.startDate != null ||
              goal.targetDate != null ||
              goal.completedAt != null) ...[
            const SizedBox(height: Space.md),
            Wrap(
              spacing: Space.lg,
              runSpacing: Space.sm,
              children: [
                if (goal.startDate != null)
                  _Meta(
                      label: l10n.goalsStartDateLabel,
                      value: formatAppDate(goal.startDate!, locale)),
                if (goal.targetDate != null)
                  _Meta(
                      label: l10n.goalsTargetDateLabel,
                      value: formatAppDate(goal.targetDate!, locale)),
                if (goal.completedAt != null)
                  _Meta(
                      label: l10n.goalStatusCompleted,
                      value: formatAppDate(goal.completedAt!, locale)),
              ],
            ),
          ],
          if (p != null) ...[
            const SizedBox(height: Space.lg),
            Row(
              children: [
                Text(l10n.goalsProgressTitle, style: t.label),
                const Spacer(),
                Text('${formatMetric(p.percentage)}%', style: t.numeric),
              ],
            ),
            const SizedBox(height: Space.xs),
            GoalProgressBar(progress: p),
            const SizedBox(height: Space.xs),
            Text(l10n.goalsProgressSummary(p.completed, p.total),
                style: t.caption),
          ],
          const SizedBox(height: Space.lg),
          Wrap(
            spacing: Space.sm,
            runSpacing: Space.sm,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (goal.status == GoalStatus.notStarted ||
                  goal.status == GoalStatus.onHold)
                AppButton(
                  label: l10n.goalsStartAction,
                  icon: Icons.play_arrow_rounded,
                  onPressed: () => onAction('start'),
                ),
              if (goal.status == GoalStatus.inProgress) ...[
                AppButton(
                  label: l10n.goalsCompleteAction,
                  icon: Icons.check_rounded,
                  onPressed: () => onAction('complete'),
                ),
                AppButton(
                  label: l10n.goalsPauseAction,
                  variant: AppButtonVariant.secondary,
                  icon: Icons.pause_rounded,
                  onPressed: () => onAction('pause'),
                ),
              ],
              if (!goal.isClosed)
                AppButton(
                  label: l10n.goalsCancelAction,
                  variant: AppButtonVariant.ghost,
                  onPressed: () => onAction('cancel'),
                ),
              AppButton(
                label: l10n.goalsEdit,
                variant: AppButtonVariant.secondary,
                icon: Icons.edit_outlined,
                onPressed: () => onAction('edit'),
              ),
              AppIconButton(
                icon: Icons.delete_outline_rounded,
                tooltip: l10n.delete,
                danger: true,
                onPressed: () => onAction('delete'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _KeyResultsPanel extends StatelessWidget {
  const _KeyResultsPanel({required this.goalId, required this.keyResults});

  final String goalId;
  final List<KeyResult> keyResults;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.colors;
    return AppPanel(
      title: l10n.goalsKeyResultsTitle,
      actions: [
        AppIconButton(
          icon: Icons.add_rounded,
          tooltip: l10n.goalsKeyResultAdd,
          onPressed: () =>
              showGoalsSheet(context, KeyResultForm(goalId: goalId)),
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (keyResults.isEmpty)
            EmptyState(
              compact: true,
              icon: Icons.speed_rounded,
              title: l10n.goalsKeyResultsEmpty,
              body: l10n.goalsKeyResultsEmptyBody,
            )
          else
            for (var i = 0; i < keyResults.length; i++) ...[
              if (i > 0) Divider(height: 1, color: c.divider),
              _KeyResultTile(goalId: goalId, keyResult: keyResults[i]),
            ],
        ],
      ),
    );
  }
}

class _KeyResultTile extends ConsumerWidget {
  const _KeyResultTile({required this.goalId, required this.keyResult});

  final String goalId;
  final KeyResult keyResult;

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final ok = await confirmGoalsAction(
      context,
      title: l10n.goalsKeyResultDeleteTitle,
      body: l10n.goalsKeyResultDeleteBody(keyResult.title),
      confirmLabel: l10n.delete,
    );
    if (!ok || !context.mounted) return;
    final error =
        await deleteKeyResult(ref, goalId: goalId, keyResultId: keyResult.id);
    if (!context.mounted) return;
    showGoalsSnack(
        context,
        error == null
            ? l10n.goalsKeyResultDeleted
            : localizedErrorMessage(l10n, error));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final t = context.type;
    final kr = keyResult;
    final target =
        '${formatMetric(kr.targetValue)}${kr.unit.isEmpty ? '' : ' ${kr.unit}'}';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Space.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(kr.title,
                        style: t.heading,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis),
                    if (kr.description.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(kr.description, style: t.bodySecondary),
                    ],
                  ],
                ),
              ),
              AppIconButton(
                icon: Icons.edit_outlined,
                tooltip: l10n.goalsKeyResultEdit,
                onPressed: () => showGoalsSheet(
                    context, KeyResultForm(goalId: goalId, existing: kr)),
              ),
              AppIconButton(
                icon: Icons.delete_outline_rounded,
                tooltip: l10n.delete,
                danger: true,
                onPressed: () => _delete(context, ref),
              ),
            ],
          ),
          const SizedBox(height: Space.xs),
          Wrap(
            spacing: Space.sm,
            runSpacing: Space.xs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              AppBadge(label: keyResultTypeLabel(l10n, kr.keyResultType)),
              Text(
                '${l10n.goalsKeyResultCurrent}: ${formatMetric(kr.currentValue)} · '
                '${l10n.goalsKeyResultTarget}: $target',
                style: t.caption,
              ),
            ],
          ),
          const SizedBox(height: Space.sm),
          Wrap(
            spacing: Space.sm,
            runSpacing: Space.sm,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              AppButton(
                label: l10n.goalsKeyResultProgressTitle,
                variant: AppButtonVariant.secondary,
                icon: Icons.trending_up_rounded,
                onPressed: () => showGoalsSheet(context,
                    KeyResultProgressForm(goalId: goalId, keyResult: kr)),
              ),
              KrCheckinButton(
                keyResultId: kr.id,
                title: kr.title,
                currentValue: kr.currentValue,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MilestonesPanel extends StatelessWidget {
  const _MilestonesPanel({required this.goalId, required this.milestones});

  final String goalId;
  final List<GoalMilestone> milestones;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.colors;
    return AppPanel(
      title: l10n.goalsMilestonesTitle,
      actions: [
        AppIconButton(
          icon: Icons.add_rounded,
          tooltip: l10n.goalsMilestoneAdd,
          onPressed: () =>
              showGoalsSheet(context, MilestoneForm(goalId: goalId)),
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (milestones.isEmpty)
            EmptyState(
              compact: true,
              icon: Icons.flag_outlined,
              title: l10n.goalsMilestonesEmpty,
              body: l10n.goalsMilestonesEmptyBody,
            )
          else
            for (var i = 0; i < milestones.length; i++) ...[
              if (i > 0) Divider(height: 1, color: c.divider),
              _MilestoneTile(goalId: goalId, milestone: milestones[i]),
            ],
        ],
      ),
    );
  }
}

class _MilestoneTile extends ConsumerWidget {
  const _MilestoneTile({required this.goalId, required this.milestone});

  final String goalId;
  final GoalMilestone milestone;

  Future<void> _complete(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final error =
        await completeMilestone(ref, goalId: goalId, milestoneId: milestone.id);
    if (!context.mounted) return;
    showGoalsSnack(
        context,
        error == null
            ? l10n.goalsMilestoneCompleted
            : localizedErrorMessage(l10n, error));
  }

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final ok = await confirmGoalsAction(
      context,
      title: l10n.goalsMilestoneDeleteTitle,
      body: l10n.goalsMilestoneDeleteBody(milestone.title),
      confirmLabel: l10n.delete,
    );
    if (!ok || !context.mounted) return;
    final error =
        await deleteMilestone(ref, goalId: goalId, milestoneId: milestone.id);
    if (!context.mounted) return;
    showGoalsSnack(
        context,
        error == null
            ? l10n.goalsMilestoneDeleted
            : localizedErrorMessage(l10n, error));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final t = context.type;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final m = milestone;
    final completed = m.status == MilestoneStatus.completed;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Space.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(m.title,
                        style: t.heading,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis),
                    if (m.description.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(m.description, style: t.bodySecondary),
                    ],
                  ],
                ),
              ),
              AppIconButton(
                icon: Icons.edit_outlined,
                tooltip: l10n.goalsMilestoneEdit,
                onPressed: () => showGoalsSheet(
                    context, MilestoneForm(goalId: goalId, existing: m)),
              ),
              AppIconButton(
                icon: Icons.delete_outline_rounded,
                tooltip: l10n.delete,
                danger: true,
                onPressed: () => _delete(context, ref),
              ),
            ],
          ),
          const SizedBox(height: Space.xs),
          Wrap(
            spacing: Space.sm,
            runSpacing: Space.xs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              AppBadge(
                  label: milestoneStatusLabel(l10n, m.status),
                  tone: milestoneStatusTone(m.status)),
              if (m.dueDate != null)
                Text(
                  '${l10n.goalsMilestoneDueLabel}: ${formatAppDate(m.dueDate!, locale)}',
                  style: t.caption,
                ),
            ],
          ),
          if (!completed) ...[
            const SizedBox(height: Space.sm),
            AppButton(
              label: l10n.goalsMilestoneCompleteAction,
              variant: AppButtonVariant.secondary,
              icon: Icons.check_rounded,
              onPressed: () => _complete(context, ref),
            ),
          ],
        ],
      ),
    );
  }
}

/// Direct-add from the goal: task / note / transaction prefilled
/// and linked to this goal (and its area/project).
class _GoalDirectAdd extends ConsumerWidget {
  const _GoalDirectAdd({required this.goal});

  final Goal goal;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final goalRef =
        EntityRef(type: EntityTypes.goal, id: goal.id, title: goal.title);
    return AppPanel(
      title: l10n.hubQuickAdd,
      child: Wrap(
        spacing: Space.sm,
        runSpacing: Space.sm,
        children: [
          AppButton(
            label: l10n.directAddTask,
            icon: Icons.add_task_rounded,
            variant: AppButtonVariant.secondary,
            onPressed: () => showTaskEditor(context, ref,
                initialAreaId: goal.areaId,
                initialGoal: goalRef,
                initialProject: goal.projectId == null
                    ? null
                    : EntityRef(
                        type: EntityTypes.project,
                        id: goal.projectId!,
                        title: '')),
          ),
          AppButton(
            label: l10n.directAddNote,
            icon: Icons.note_add_outlined,
            variant: AppButtonVariant.secondary,
            onPressed: () => showDirectAddNote(context, ref,
                areaId: goal.areaId,
                goalId: goal.id,
                parentType: EntityTypes.goal,
                parentId: goal.id),
          ),
          AppButton(
            label: l10n.directAddTransaction,
            icon: Icons.account_balance_wallet_outlined,
            variant: AppButtonVariant.secondary,
            onPressed: () => showTransactionEditor(context, ref,
                initialAreaId: goal.areaId, initialGoal: goalRef),
          ),
        ],
      ),
    );
  }
}
