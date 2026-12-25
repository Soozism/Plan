import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/localization/generated/app_localizations.dart';
import '../../../app/widgets/global_actions.dart';
import '../../../core/design_system/components/async_region.dart';
import '../../../core/design_system/components/buttons.dart';
import '../../../core/design_system/components/surfaces.dart';
import '../../../core/design_system/tokens.dart';
import '../../boards/presentation/habits_phase2.dart';
import '../../boards/presentation/module_boards.dart';
import '../../overview/presentation/overview_page.dart' show TaskRow;
import '../../phase3/presentation/phase3_pages.dart';
import 'tasks_controller.dart';
import '../../../core/utils/jalali.dart';

class MyDayPage extends ConsumerWidget {
  const MyDayPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final today = formatAppFullDate(DateTime.now(), locale);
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
                label: l10n.p3Morning,
                icon: Icons.wb_sunny_outlined,
                variant: AppButtonVariant.secondary,
                onPressed: () => context.go('/planner/ritual'),
              ),
              AppButton(
                label: l10n.p3NavDaily,
                icon: Icons.today_outlined,
                variant: AppButtonVariant.secondary,
                onPressed: () => context.go('/planner/daily'),
              ),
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
              loading: const Padding(
                  padding: EdgeInsets.all(Space.lg),
                  child: SkeletonRows(rows: 5)),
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
                    TaskRow(
                        task: task,
                        showDate: true,
                        onToggle: () => toggleTaskCompletion(ref, task)),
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
              title: l10n.overviewOverdue,
              flush: true,
              actions: [
                AppBadge(label: '${list.length}', tone: BadgeTone.error)
              ],
              child: Column(
                children: [
                  for (final task in list)
                    TaskRow(
                        task: task,
                        showDate: true,
                        onToggle: () => toggleTaskCompletion(ref, task)),
                ],
              ),
            ),
          ),
        ),
        const SliverToBoxAdapter(child: SizedBox(height: Space.lg)),
        const SliverToBoxAdapter(child: HabitsTodayCard()),
        const SliverToBoxAdapter(child: SizedBox(height: Space.lg)),
        const SliverToBoxAdapter(child: ReachOutTodayCard()),
        const SliverToBoxAdapter(child: SizedBox(height: Space.lg)),
        const SliverToBoxAdapter(
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: GlobalCaptureBar(),
          ),
        ),
        const SliverToBoxAdapter(child: SizedBox(height: Space.xl)),
      ],
    );
  }
}
