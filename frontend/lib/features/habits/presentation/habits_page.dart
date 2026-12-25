import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import '../../../app/widgets/orbit_composer.dart';

import '../../../app/localization/generated/app_localizations.dart';
import '../../../core/design_system/components/async_region.dart';
import '../../../core/design_system/components/buttons.dart';
import '../../../core/design_system/components/surfaces.dart';
import '../../../core/design_system/tokens.dart';
import '../../../core/design_system/typography.dart';
import '../../../core/errors/error_copy.dart';
import '../../boards/presentation/habits_phase2.dart';
import '../../phase4/presentation/phase4_pages.dart';
import '../domain/habit.dart';
import 'habits_controller.dart';
import 'habits_forms.dart';
import 'habits_labels.dart';
import '../../relations/domain/relations.dart';
import '../../relations/presentation/area_widgets.dart';
import '../../relations/presentation/related_panel.dart';

class HabitsPage extends ConsumerStatefulWidget {
  const HabitsPage({super.key});

  @override
  ConsumerState<HabitsPage> createState() => _HabitsPageState();
}

class _HabitsPageState extends ConsumerState<HabitsPage> {
  final Set<String> _expanded = {};
  final Set<String> _pending = {};
  String? _areaId;

  Future<void> _refresh() async {
    ref.invalidate(dueTodayProvider);
    await ref.read(habitsControllerProvider.notifier).refresh();
    try {
      await ref.read(dueTodayProvider.future);
    } on Object {
      // AsyncRegion renders the failure.
    }
  }

  Future<void> _guard(String id, Future<void> Function() action) async {
    if (_pending.contains(id)) return;
    setState(() => _pending.add(id));
    try {
      await action();
    } finally {
      if (mounted) setState(() => _pending.remove(id));
    }
  }

  Future<void> _complete(HabitDue due) async {
    final l10n = AppLocalizations.of(context);
    final id = due.habit.id;
    await _guard(id, () async {
      final error = await completeHabit(ref, id);
      if (!mounted) return;
      showHabitsSnack(
          context,
          error == null
              ? l10n.habitsCompletedToast
              : localizedErrorMessage(l10n, error));
    });
  }

  Future<void> _skip(HabitDue due) async {
    final l10n = AppLocalizations.of(context);
    final id = due.habit.id;
    await _guard(id, () async {
      final error = await skipHabit(ref, id);
      if (!mounted) return;
      showHabitsSnack(
          context,
          error == null
              ? l10n.habitsSkippedToast
              : localizedErrorMessage(l10n, error));
    });
  }

  Future<void> _onAction(Habit habit, String action) async {
    final l10n = AppLocalizations.of(context);
    if (action == 'edit') {
      await showHabitsSheet(context, HabitForm(existing: habit));
      return;
    }
    if (action == 'delete') {
      final ok = await confirmHabitsAction(
        context,
        title: l10n.habitsDeleteTitle,
        body: l10n.habitsDeleteBody(habit.title),
        confirmLabel: l10n.delete,
      );
      if (!ok || !mounted) return;
      await _guard(habit.id, () async {
        final error = await deleteHabit(ref, habit.id);
        if (!mounted) return;
        showHabitsSnack(
            context,
            error == null
                ? l10n.habitsDeleted
                : localizedErrorMessage(l10n, error));
        if (error == null) setState(() => _expanded.remove(habit.id));
      });
      return;
    }
    await _guard(habit.id, () async {
      final error = await runHabitAction(ref, habit.id, action);
      if (!mounted) return;
      final success = switch (action) {
        'activate' => l10n.habitsActivated,
        'pause' => l10n.habitsPaused,
        'archive' => l10n.habitsArchived,
        'unarchive' => l10n.habitsUnarchived,
        _ => l10n.habitsSaved,
      };
      showHabitsSnack(context,
          error == null ? success : localizedErrorMessage(l10n, error));
    });
  }

  Widget _buildToday(BuildContext context, AsyncValue<DueToday> due) {
    final l10n = AppLocalizations.of(context);
    final c = context.colors;
    return AsyncRegion<DueToday>(
      value: due,
      loading: const SkeletonRows(rows: 3),
      isEmpty: (data) => data.dueHabits.isEmpty,
      empty: EmptyState(
        compact: true,
        icon: Icons.wb_sunny_outlined,
        title: l10n.habitsTodayEmptyTitle,
        body: l10n.habitsTodayEmptyBody,
      ),
      onRetry: () => ref.invalidate(dueTodayProvider),
      builder: (data) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (data.totalDue > 0)
            Padding(
              padding: const EdgeInsets.only(bottom: Space.sm),
              child: Text(
                l10n.habitsTodaySummary(data.completedToday, data.totalDue),
                style: context.type.caption,
              ),
            ),
          for (var i = 0; i < data.dueHabits.length; i++) ...[
            if (i > 0) Divider(height: 1, color: c.divider),
            _DueTile(
              due: data.dueHabits[i],
              busy: _pending.contains(data.dueHabits[i].habit.id),
              onComplete: () => _complete(data.dueHabits[i]),
              onSkip: () => _skip(data.dueHabits[i]),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildAll(BuildContext context, AsyncValue<HabitListState> habits) {
    final l10n = AppLocalizations.of(context);
    final c = context.colors;
    return AsyncRegion<HabitListState>(
      value: habits,
      loading: const SkeletonRows(rows: 4),
      isEmpty: (state) => state.items.isEmpty,
      empty: EmptyState(
        compact: true,
        icon: Icons.check_circle_outline_rounded,
        title: l10n.habitsEmptyTitle,
        body: l10n.habitsEmptyBody,
        action: AppButton(
          label: l10n.habitsNew,
          icon: Icons.add_rounded,
          onPressed: () => showOrbitComposer(context, ref, initialKind: OrbitKind.habit),
        ),
      ),
      onRetry: () => ref.invalidate(habitsControllerProvider),
      builder: (state) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < state.items.length; i++) ...[
            if (i > 0) Divider(height: 1, color: c.divider),
            _HabitTile(
              habit: state.items[i],
              expanded: _expanded.contains(state.items[i].id),
              busy: _pending.contains(state.items[i].id),
              onToggle: () {
                final id = state.items[i].id;
                setState(() {
                  if (!_expanded.remove(id)) _expanded.add(id);
                });
              },
              onAction: (action) => _onAction(state.items[i], action),
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final habits = ref.watch(habitsControllerProvider);
    final due = ref.watch(dueTodayProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PageHeader(
          title: l10n.navHabits,
          subtitle: l10n.habitsSubtitle,
          actions: [
            AppButton(
              label: l10n.habitsNew,
              icon: Icons.add_rounded,
              onPressed: () => showOrbitComposer(context, ref, initialKind: OrbitKind.habit),
            ),
          ],
        ),
        const SizedBox(height: Space.md),
        AreaFilterChips(
          selectedAreaId: _areaId,
          onChanged: (areaId) {
            setState(() => _areaId = areaId);
            ref.read(habitsControllerProvider.notifier).setAreaFilter(areaId);
          },
        ),
        const SizedBox(height: Space.md),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _refresh,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                const HabitSuggestionsSection(),
                AppPanel(
                    title: l10n.habitsTodayTitle,
                    child: _buildToday(context, due)),
                const SizedBox(height: Space.md),
                AppPanel(
                    title: l10n.habitsAllTitle,
                    child: _buildAll(context, habits)),
                const SizedBox(height: Space.md),
                const HabitsPhase2Section(),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _DueTile extends StatelessWidget {
  const _DueTile({
    required this.due,
    required this.busy,
    required this.onComplete,
    required this.onSkip,
  });

  final HabitDue due;
  final bool busy;
  final VoidCallback onComplete;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final t = context.type;
    final streak = due.currentStreak;
    final done = due.isSkippedToday || due.isCompletedToday;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Space.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(due.habit.title,
              style: t.heading, maxLines: 2, overflow: TextOverflow.ellipsis),
          const SizedBox(height: Space.xs),
          Wrap(
            spacing: Space.xs,
            runSpacing: Space.xs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (streak != null && streak > 0)
                AppBadge(
                  label: l10n.habitsStreakBadge(streak),
                  tone: BadgeTone.warning,
                  icon: Icons.local_fire_department_rounded,
                ),
              if (due.isCompletedToday)
                AppBadge(
                    label: l10n.habitsCompletedToday, tone: BadgeTone.success),
              if (due.isSkippedToday)
                AppBadge(
                    label: l10n.habitsSkippedToday, tone: BadgeTone.neutral),
            ],
          ),
          if (!done) ...[
            const SizedBox(height: Space.sm),
            Wrap(
              spacing: Space.sm,
              runSpacing: Space.xs,
              children: [
                AppButton(
                  label: l10n.habitsCompleteAction,
                  icon: Icons.check_rounded,
                  loading: busy,
                  onPressed: busy ? null : onComplete,
                ),
                AppButton(
                  label: l10n.habitsSkipAction,
                  variant: AppButtonVariant.ghost,
                  onPressed: busy ? null : onSkip,
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _HabitTile extends StatelessWidget {
  const _HabitTile({
    required this.habit,
    required this.expanded,
    required this.busy,
    required this.onToggle,
    required this.onAction,
  });

  final Habit habit;
  final bool expanded;
  final bool busy;
  final VoidCallback onToggle;
  final ValueChanged<String> onAction;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.colors;
    final t = context.type;
    final streak = habit.statistics?.currentStreak ?? habit.goal?.currentStreak;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Space.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(habit.title,
                        style: t.heading,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis),
                    if (habit.description.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        habit.description,
                        style: t.bodySecondary,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                    const SizedBox(height: Space.xs),
                    Wrap(
                      spacing: Space.xs,
                      runSpacing: Space.xs,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        AppBadge(
                          label: habitStatusLabel(l10n, habit.status),
                          tone: habitStatusTone(habit.status),
                        ),
                        Text(habitScheduleSummary(l10n, habit.schedule),
                            style: t.caption),
                        if (streak != null && streak > 0)
                          AppBadge(
                              label: l10n.habitsStreakBadge(streak),
                              tone: BadgeTone.warning),
                        AreaChip(
                            areaId: habit.areaId,
                            areaName: habit.areaName,
                            areaColor: habit.areaColor),
                      ],
                    ),
                    if (habit.rollup != null) ...[
                      const SizedBox(height: Space.sm),
                      RollupChips(rollup: habit.rollup),
                    ],
                  ],
                ),
              ),
              AppIconButton(
                icon: expanded
                    ? Icons.expand_less_rounded
                    : Icons.insights_outlined,
                tooltip: l10n.habitsHistoryAction,
                selected: expanded,
                onPressed: onToggle,
              ),
              PopupMenuButton<String>(
                tooltip: l10n.habitsActions,
                icon: Icon(Icons.more_vert_rounded,
                    size: 18, color: c.textSecondary),
                color: c.surfaceRaised,
                surfaceTintColor: Colors.transparent,
                position: PopupMenuPosition.under,
                enabled: !busy,
                onSelected: onAction,
                itemBuilder: (ctx) => habitActionMenu(ctx, habit),
              ),
            ],
          ),
          if (expanded)
            Padding(
              padding: const EdgeInsets.only(top: Space.sm),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  HabitHistoryPanel(habitId: habit.id),
                  const SizedBox(height: Space.md),
                  RelationsSection(
                      entityType: EntityTypes.habit, entityId: habit.id),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
