/// Habits phase 2: active cap + waitlist + cue/stack summary (43),
/// Jalali-year heatmap with streak/strength (21), habits in daily
/// view (44).
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/localization/generated/app_localizations.dart';
import '../../../core/design_system/components/async_region.dart';
import '../../../core/design_system/components/surfaces.dart';
import '../../../core/design_system/tokens.dart';
import '../../../core/design_system/typography.dart';
import '../../../core/utils/jalali.dart';
import '../../habits/domain/habit.dart';
import '../../habits/presentation/habits_controller.dart';
import '../data/boards_repository.dart';
import '../domain/boards.dart';
import 'board_widgets.dart';

bool _isActive(Habit habit) =>
    habit.status == HabitStatus.active && !habit.isWaitlisted;

/// Cap / waitlist / stack strip + heatmap picker for the habits page.
class HabitsPhase2Section extends ConsumerStatefulWidget {
  const HabitsPhase2Section({super.key});

  @override
  ConsumerState<HabitsPhase2Section> createState() =>
      _HabitsPhase2SectionState();
}

class _HabitsPhase2SectionState extends ConsumerState<HabitsPhase2Section> {
  String? _selectedId;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final t = context.type;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final habits = ref.watch(habitsControllerProvider);
    return AsyncRegion<HabitListState>(
      value: habits,
      loading: const SkeletonRows(rows: 3),
      onRetry: () => ref.invalidate(habitsControllerProvider),
      builder: (state) {
        final active = state.items.where(_isActive).toList();
        final waitlist = state.items.where((h) => h.isWaitlisted).toList();
        final morning =
            active.where((h) => h.stackPeriod == 'morning').toList();
        final evening =
            active.where((h) => h.stackPeriod == 'evening').toList();
        final selected = state.items.firstWhere(
          (h) => h.id == _selectedId,
          orElse: () =>
              state.items.isEmpty ? const Habit(id: '') : state.items.first,
        );
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            AppPanel(
              title: l10n.p2HabitCap,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Text(
                        '${formatAppCount(active.length, locale)} / ${formatAppCount(defaultHabitCap, locale)}',
                        style: t.numericLarge,
                      ),
                      const SizedBox(width: Space.md),
                      Expanded(
                        child: LinearProgressIndicator(
                          value: (active.length / defaultHabitCap)
                              .clamp(0.0, 1.0)
                              .toDouble(),
                          minHeight: 8,
                          borderRadius: Radii.allFull,
                          color: habitCapReached(active.length)
                              ? context.colors.warning
                              : context.colors.accent,
                        ),
                      ),
                    ],
                  ),
                  if (habitCapReached(active.length)) ...[
                    const SizedBox(height: Space.sm),
                    Text(l10n.p2HabitCapReached, style: t.caption),
                  ],
                  if (waitlist.isNotEmpty) ...[
                    const SizedBox(height: Space.md),
                    Text(l10n.p2HabitWaitlist, style: t.heading),
                    const SizedBox(height: Space.xs),
                    Wrap(
                      spacing: Space.xs,
                      runSpacing: Space.xs,
                      children: [
                        for (final habit in waitlist)
                          AppBadge(
                            label: habit.title,
                            tone: BadgeTone.warning,
                            icon: Icons.hourglass_empty_rounded,
                          ),
                      ],
                    ),
                  ],
                  if (morning.isNotEmpty || evening.isNotEmpty) ...[
                    const SizedBox(height: Space.md),
                    if (morning.isNotEmpty)
                      Text(
                        '${l10n.p2HabitStackMorning}: ${morning.map((h) => h.title).join(' → ')}',
                        style: t.bodySecondary,
                      ),
                    if (evening.isNotEmpty)
                      Text(
                        '${l10n.p2HabitStackEvening}: ${evening.map((h) => h.title).join(' → ')}',
                        style: t.bodySecondary,
                      ),
                  ],
                  for (final habit in active)
                    if (habit.cue.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: Space.xs),
                        child: Text(
                          '${habit.title} — ${l10n.p2HabitCue}: ${habit.cue}',
                          style: t.caption,
                        ),
                      ),
                ],
              ),
            ),
            if (state.items.isNotEmpty) ...[
              const SizedBox(height: Space.md),
              Wrap(
                spacing: Space.xs,
                runSpacing: Space.xs,
                children: [
                  for (final habit in state.items)
                    ChoiceChip(
                      label: Text(habit.title),
                      selected: habit.id == selected.id,
                      onSelected: (_) => setState(() => _selectedId = habit.id),
                                          ),
                ],
              ),
              const SizedBox(height: Space.md),
              _HeatmapForHabit(habit: selected),
            ],
          ],
        );
      },
    );
  }
}

class _HeatmapForHabit extends ConsumerWidget {
  const _HeatmapForHabit({required this.habit});

  final Habit habit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final heatmap = ref.watch(habitHeatmapProvider(habit.id));
    return heatmap.when(
      data: (data) => HabitHeatmapPanel(title: habit.title, heatmap: data),
      loading: () => const SkeletonRows(rows: 6),
      // Endpoint not live yet: streak/strength from the habit payload,
      // empty year grid — never fabricated completions.
      error: (_, __) => HabitHeatmapPanel(
        title: habit.title,
        heatmap: HabitHeatmap(
          streak:
              habit.statistics?.currentStreak ?? habit.goal?.currentStreak ?? 0,
          longestStreak: habit.statistics?.longestStreak,
          strength: habit.strength,
        ),
      ),
    );
  }
}

/// Habits due today, for My Day / calendar daily surfaces (44).
class HabitsTodayCard extends ConsumerWidget {
  const HabitsTodayCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final t = context.type;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final due = ref.watch(dueTodayProvider);
    return AppPanel(
      title: l10n.p2CardHabit,
      child: AsyncRegion<DueToday>(
        value: due,
        loading: const SkeletonRows(rows: 2),
        isEmpty: (data) => data.dueHabits.isEmpty,
        empty: Text(l10n.habitsTodayEmptyTitle, style: t.bodySecondary),
        onRetry: () => ref.invalidate(dueTodayProvider),
        builder: (data) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final item in data.dueHabits)
              Material(
                  color: Colors.transparent,
                  child: ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      item.isCompletedToday
                          ? Icons.check_circle_rounded
                          : Icons.circle_outlined,
                      size: 18,
                      color: item.isCompletedToday
                          ? context.colors.success
                          : context.colors.textTertiary,
                    ),
                    title: Text(item.habit.title, style: t.body),
                    subtitle: item.habit.cue.isEmpty
                        ? null
                        : Text(
                            '${l10n.p2HabitCue}: ${item.habit.cue}',
                            style: t.caption,
                          ),
                    trailing: AppBadge(
                      label:
                          '${l10n.p2Streak} ${formatAppCount(item.currentStreak ?? 0, locale)}',
                      tone: BadgeTone.success,
                    ),
                  )),
          ],
        ),
      ),
    );
  }
}
