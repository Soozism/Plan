import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../app/localization/generated/app_localizations.dart';
import '../../../app/widgets/global_actions.dart';
import '../../../core/design_system/components/async_region.dart';
import '../../../core/design_system/components/buttons.dart';
import '../../../core/design_system/components/surfaces.dart';
import '../../../core/design_system/tokens.dart';
import '../../../core/design_system/typography.dart';
import '../../overview/presentation/overview_page.dart' show TaskRow;
import 'tasks_controller.dart';

class MyDayPage extends ConsumerWidget {
  const MyDayPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final today = DateFormat.MMMMEEEEd(locale).format(DateTime.now());
    final todayTasks = ref.watch(todayTasksProvider);
    final overdue = ref.watch(overdueTasksProvider);

    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: PageHeader(
            title: l10n.navMyDay,
            subtitle: today,
            actions: [
              AppButton(
                label: l10n.quickCapture,
                icon: Icons.add_rounded,
                onPressed: () => showQuickCapture(context, ref),
              ),
            ],
          ),
        ),
        const SliverToBoxAdapter(child: SizedBox(height: Space.lg)),
        SliverToBoxAdapter(
          child: AppPanel(
            title: l10n.overviewTodayTasks,
            flush: true,
            child: AsyncRegion(
              value: todayTasks,
              loading: const Padding(padding: EdgeInsets.all(Space.lg), child: SkeletonRows(rows: 5)),
              isEmpty: (list) => list.isEmpty,
              empty: EmptyState(
                title: l10n.overviewEmptyTitle,
                body: l10n.overviewEmptyBody,
                compact: true,
                action: AppButton(
                  label: l10n.quickCapture,
                  variant: AppButtonVariant.secondary,
                  icon: Icons.add_rounded,
                  onPressed: () => showQuickCapture(context, ref),
                ),
              ),
              onRetry: () => ref.invalidate(todayTasksProvider),
              builder: (list) => Column(
                children: [
                  for (final task in list)
                    TaskRow(task: task, showDate: true, onToggle: () => toggleTaskCompletion(ref, task)),
                ],
              ),
            ),
          ),
        ),
        const SliverToBoxAdapter(child: SizedBox(height: Space.lg)),
        SliverToBoxAdapter(
          child: AsyncRegion(
            value: overdue,
            loading: const SizedBox.shrink(),
            isEmpty: (list) => list.isEmpty,
            empty: const SizedBox.shrink(),
            onRetry: () => ref.invalidate(overdueTasksProvider),
            builder: (list) => AppPanel(
              title: 'Overdue',
              flush: true,
              actions: [AppBadge(label: '${list.length}', tone: BadgeTone.error)],
              child: Column(
                children: [
                  for (final task in list)
                    TaskRow(task: task, showDate: true, onToggle: () => toggleTaskCompletion(ref, task)),
                ],
              ),
            ),
          ),
        ),
        const SliverToBoxAdapter(child: SizedBox(height: Space.lg)),
        const SliverToBoxAdapter(child: _SchedulePendingNote()),
        const SliverToBoxAdapter(child: SizedBox(height: Space.xl)),
      ],
    );
  }
}

class _SchedulePendingNote extends StatelessWidget {
  const _SchedulePendingNote();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.type;
    return AppPanel(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.schedule_rounded, size: 16, color: c.textTertiary),
          const SizedBox(width: Space.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Today’s timeline', style: t.heading),
                const SizedBox(height: Space.xs),
                Text(
                  'Events, time blocks, time tracking and the schedule timeline appear here once the '
                  'Calendar view is built (Phase 2). Tasks above are live from the planner API.',
                  style: t.bodySecondary,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
