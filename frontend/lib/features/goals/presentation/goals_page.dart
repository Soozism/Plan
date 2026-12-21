import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/localization/generated/app_localizations.dart';
import '../../../core/design_system/components/async_region.dart';
import '../../../core/design_system/components/buttons.dart';
import '../../../core/design_system/components/surfaces.dart';
import '../../../core/design_system/tokens.dart';
import '../../../core/design_system/typography.dart';
import '../data/goals_repository.dart';
import '../domain/goal.dart';
import 'goals_controller.dart';
import 'goals_forms.dart';
import 'goals_labels.dart';

class GoalsPage extends ConsumerStatefulWidget {
  const GoalsPage({super.key});

  @override
  ConsumerState<GoalsPage> createState() => _GoalsPageState();
}

class _GoalsPageState extends ConsumerState<GoalsPage> {
  GoalStatus? _status;

  void _apply(GoalStatus? status) {
    setState(() => _status = status);
    ref.read(goalsControllerProvider.notifier).applyFilter(GoalsQuery(status: status));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final goals = ref.watch(goalsControllerProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PageHeader(
          title: l10n.navGoals,
          subtitle: l10n.goalsSubtitle,
          actions: [
            AppButton(
              label: l10n.goalsNew,
              icon: Icons.add_rounded,
              onPressed: () => showGoalsSheet(context, const GoalForm()),
            ),
          ],
        ),
        const SizedBox(height: Space.md),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _FilterChip(
                label: l10n.goalsAllStatuses,
                selected: _status == null,
                onTap: () => _apply(null),
              ),
              for (final s in GoalStatus.values) ...[
                const SizedBox(width: Space.xs),
                _FilterChip(
                  label: goalStatusLabel(l10n, s),
                  selected: _status == s,
                  onTap: () => _apply(s),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: Space.md),
        Expanded(
          child: RefreshIndicator(
            onRefresh: () => ref.read(goalsControllerProvider.notifier).refresh(),
            child: AsyncRegion<GoalListState>(
              value: goals,
              loading: const SingleChildScrollView(
                physics: AlwaysScrollableScrollPhysics(),
                child: SkeletonRows(rows: 6),
              ),
              isEmpty: (state) => state.items.isEmpty,
              empty: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                child: EmptyState(
                  icon: Icons.flag_outlined,
                  title: _status == null ? l10n.goalsEmptyTitle : l10n.goalsEmptyFilteredTitle,
                  body: _status == null ? l10n.goalsEmptyBody : l10n.goalsEmptyFilteredBody,
                  action: _status == null
                      ? AppButton(
                          label: l10n.goalsNew,
                          icon: Icons.add_rounded,
                          onPressed: () => showGoalsSheet(context, const GoalForm()),
                        )
                      : null,
                ),
              ),
              onRetry: () => ref.invalidate(goalsControllerProvider),
              builder: (state) => ListView.separated(
                physics: const AlwaysScrollableScrollPhysics(),
                itemCount: state.items.length,
                separatorBuilder: (_, __) => const SizedBox(height: Space.sm),
                itemBuilder: (_, index) => _GoalTile(goal: state.items[index]),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.type;
    return Material(
      color: selected ? c.accentSubtle : c.surface,
      shape: RoundedRectangleBorder(
        borderRadius: Radii.allMd,
        side: BorderSide(color: selected ? c.accent : c.border),
      ),
      child: InkWell(
        borderRadius: Radii.allMd,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: Space.md, vertical: Space.sm),
          child: Text(label, style: t.label.copyWith(color: selected ? c.accentText : c.textSecondary)),
        ),
      ),
    );
  }
}

class _GoalTile extends ConsumerWidget {
  const _GoalTile({required this.goal});

  final Goal goal;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final c = context.colors;
    final t = context.type;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final progress = goal.progress;

    return Material(
      color: c.surface,
      shape: RoundedRectangleBorder(
        borderRadius: Radii.allMd,
        side: BorderSide(color: c.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.push('/goals/${goal.id}'),
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(Space.md, Space.sm, Space.xs, Space.sm),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(goal.title, style: t.heading, maxLines: 2, overflow: TextOverflow.ellipsis),
                    const SizedBox(height: Space.xs),
                    Wrap(
                      spacing: Space.xs,
                      runSpacing: Space.xs,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        AppBadge(label: goalStatusLabel(l10n, goal.status), tone: goalStatusTone(goal.status)),
                        AppBadge(label: goalTypeLabel(l10n, goal.goalType)),
                        if (goal.targetDate != null)
                          Text(
                            '${l10n.goalsTargetDateLabel}: ${DateFormat.yMMMd(locale).format(goal.targetDate!)}',
                            style: t.caption,
                          ),
                      ],
                    ),
                    if (progress != null) ...[
                      const SizedBox(height: Space.sm),
                      GoalProgressBar(progress: progress),
                      const SizedBox(height: Space.xs),
                      Text(
                        '${l10n.goalsProgressSummary(progress.completed, progress.total)} · '
                        '${formatMetric(progress.percentage)}%',
                        style: t.caption,
                      ),
                    ],
                  ],
                ),
              ),
              PopupMenuButton<String>(
                tooltip: l10n.goalsActions,
                icon: Icon(Icons.more_vert_rounded, size: 18, color: c.textSecondary),
                color: c.surfaceRaised,
                surfaceTintColor: Colors.transparent,
                position: PopupMenuPosition.under,
                onSelected: (action) => handleGoalAction(context, ref, goal, action),
                itemBuilder: (ctx) => goalActionMenu(ctx, goal),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
