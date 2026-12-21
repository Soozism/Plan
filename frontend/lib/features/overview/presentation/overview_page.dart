import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../app/localization/generated/app_localizations.dart';
import '../../../core/design_system/components/async_region.dart';
import '../../../core/design_system/components/buttons.dart';
import '../../../core/design_system/components/surfaces.dart';
import '../../../core/design_system/tokens.dart';
import '../../../core/design_system/typography.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../planner/domain/planner_task.dart';
import '../../planner/presentation/tasks_controller.dart';

class OverviewPage extends ConsumerWidget {
  const OverviewPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final wc = Breakpoints.of(MediaQuery.sizeOf(context).width);
    final auth = ref.watch(authControllerProvider);
    final userName = auth is AuthAuthenticated ? auth.user.firstName : '';

    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: PageHeader(
            title: _greeting(l10n, userName),
            subtitle: l10n.overviewSubtitle,
            actions: [
              AppButton(
                label: l10n.navTasks,
                variant: AppButtonVariant.secondary,
                trailingIcon: Icons.arrow_forward_rounded,
                onPressed: () => context.go('/planner/tasks'),
              ),
            ],
          ),
        ),
        const SliverToBoxAdapter(child: SizedBox(height: Space.lg)),
        SliverToBoxAdapter(
          child: wc.columns >= 2
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    Expanded(flex: 3, child: _TodayTasksWidget()),
                    SizedBox(width: Space.lg),
                    Expanded(flex: 2, child: _RightColumn()),
                  ],
                )
              : const Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _TodayTasksWidget(),
                    SizedBox(height: Space.lg),
                    _RightColumn(),
                  ],
                ),
        ),
        const SliverToBoxAdapter(child: SizedBox(height: Space.xl)),
      ],
    );
  }

  String _greeting(AppLocalizations l10n, String name) {
    final h = DateTime.now().hour;
    final base = h < 12
        ? l10n.overviewGreetingMorning
        : h < 17
            ? l10n.overviewGreetingAfternoon
            : l10n.overviewGreetingEvening;
    return name.trim().isEmpty ? base : '$base, ${name.trim()}';
  }
}

class _RightColumn extends StatelessWidget {
  const _RightColumn();

  @override
  Widget build(BuildContext context) {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _OverdueWidget(),
        SizedBox(height: Space.lg),
        _OverviewRoadmapPanel(),
      ],
    );
  }
}

class _TodayTasksWidget extends ConsumerWidget {
  const _TodayTasksWidget();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tasks = ref.watch(todayTasksProvider);
    return AppPanel(
      title: l10n.overviewTodayTasks,
      flush: true,
      actions: [
        AppButton(
          label: l10n.navTasks,
          variant: AppButtonVariant.ghost,
          onPressed: () => context.go('/planner/tasks'),
        ),
      ],
      child: AsyncRegion<List<PlannerTask>>(
        value: tasks,
        loading: const Padding(padding: EdgeInsets.all(Space.lg), child: SkeletonRows(rows: 4)),
        isEmpty: (list) => list.isEmpty,
        empty: EmptyState(
          title: l10n.overviewEmptyTitle,
          body: l10n.overviewEmptyBody,
          compact: true,
          action: AppButton(
            label: l10n.navTasks,
            variant: AppButtonVariant.secondary,
            onPressed: () => context.go('/planner/tasks'),
          ),
        ),
        onRetry: () => ref.invalidate(todayTasksProvider),
        builder: (list) => Column(
          children: [
            for (final task in list.take(8))
              TaskRow(
                task: task,
                showDate: false,
                onToggle: () => toggleTaskCompletion(ref, task),
              ),
          ],
        ),
      ),
    );
  }
}

class _OverdueWidget extends ConsumerWidget {
  const _OverdueWidget();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final overdue = ref.watch(overdueTasksProvider);
    return AsyncRegion<List<PlannerTask>>(
      value: overdue,
      loading: const AppPanel(child: SkeletonRows(rows: 3)),
      isEmpty: (list) => list.isEmpty,
      empty: const SizedBox.shrink(),
      onRetry: () => ref.invalidate(overdueTasksProvider),
      builder: (list) => AppPanel(
        title: 'Overdue',
        flush: true,
        actions: [AppBadge(label: '${list.length}', tone: BadgeTone.error)],
        child: Column(
          children: [
            for (final task in list.take(5))
              TaskRow(task: task, showDate: true, onToggle: () => toggleTaskCompletion(ref, task)),
          ],
        ),
      ),
    );
  }
}

class _OverviewRoadmapPanel extends StatelessWidget {
  const _OverviewRoadmapPanel();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.colors;
    final t = context.type;
    return AppPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.hourglass_empty_rounded, size: 16, color: c.warning),
              const SizedBox(width: Space.sm),
              Expanded(child: Text('More widgets on the way', style: t.heading)),
            ],
          ),
          const SizedBox(height: Space.sm),
          Text(
            'Today’s schedule, time allocation, active projects, goal and habit progress, '
            'finance snapshot and AI insights will land here as their modules are built. '
            'They need the dashboard aggregate endpoint (BR-07) or their module endpoints.',
            style: t.bodySecondary,
          ),
          const SizedBox(height: Space.sm),
          Text(l10n.overviewBackendNotice, style: t.caption),
        ],
      ),
    );
  }
}

/// Shared task row used by Overview, My Day and Tasks.
class TaskRow extends StatelessWidget {
  const TaskRow({
    super.key,
    required this.task,
    required this.onToggle,
    this.showDate = true,
    this.onTap,
    this.trailing,
  });

  final PlannerTask task;
  final VoidCallback onToggle;
  final bool showDate;
  final VoidCallback? onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.type;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final due = task.dueDate;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        hoverColor: c.surfaceSunken.withValues(alpha: 0.6),
        child: Container(
          constraints: const BoxConstraints(minHeight: Space.rowHeight),
          padding: const EdgeInsets.symmetric(horizontal: Space.md, vertical: Space.xs),
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: c.divider)),
          ),
          child: Row(
            children: [
              _CheckControl(done: task.isDone, onTap: onToggle),
              const SizedBox(width: Space.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      task.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: t.body.copyWith(
                        color: task.isDone ? c.textTertiary : c.textPrimary,
                        decoration: task.isDone ? TextDecoration.lineThrough : null,
                      ),
                    ),
                    if (showDate && due != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 1),
                        child: Text(
                          DateFormat.MMMd(locale).add_Hm().format(due),
                          style: t.caption.copyWith(color: task.isOverdue ? c.error : c.textTertiary),
                        ),
                      ),
                  ],
                ),
              ),
              if (task.priority == TaskPriority.high || task.priority == TaskPriority.urgent) ...[
                const SizedBox(width: Space.sm),
                AppBadge(
                  label: task.priority.wire,
                  tone: task.priority == TaskPriority.urgent ? BadgeTone.error : BadgeTone.warning,
                ),
              ],
              if (trailing != null) ...[const SizedBox(width: Space.xs), trailing!],
            ],
          ),
        ),
      ),
    );
  }
}

class _CheckControl extends StatelessWidget {
  const _CheckControl({required this.done, required this.onTap});
  final bool done;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      button: true,
      checked: done,
      label: done ? 'Mark as not done' : 'Mark as done',
      child: InkWell(
        onTap: onTap,
        borderRadius: const BorderRadius.all(Radius.circular(4)),
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: AnimatedContainer(
            duration: Motion.fast,
            width: 16,
            height: 16,
            decoration: BoxDecoration(
              color: done ? c.accent : Colors.transparent,
              borderRadius: const BorderRadius.all(Radius.circular(4)),
              border: Border.all(color: done ? c.accent : c.borderStrong, width: 1.4),
            ),
            child: done ? const Icon(Icons.check_rounded, size: 11, color: Colors.white) : null,
          ),
        ),
      ),
    );
  }
}
