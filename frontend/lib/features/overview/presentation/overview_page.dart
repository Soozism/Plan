import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/localization/generated/app_localizations.dart';
import '../../../core/design_system/components/async_region.dart';
import '../../../core/design_system/components/buttons.dart';
import '../../../core/design_system/components/motif.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/design_system/components/surfaces.dart';
import '../../../core/design_system/tokens.dart';
import '../../../core/design_system/typography.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../planner/domain/planner_task.dart';
import '../../planner/presentation/tasks_controller.dart';
import '../../../core/utils/jalali.dart';
import '../../../core/utils/money.dart';
import '../../analytics/domain/analytics.dart';
import '../../analytics/presentation/analytics_controller.dart';
import '../../boards/presentation/board_pages.dart';
import '../../boards/presentation/module_boards.dart';
import '../../relations/presentation/related_panel.dart';
import '../../relations/presentation/relations_providers.dart';
import '../../../app/widgets/orbit_composer.dart';
import '../../planner/presentation/inbox_page.dart' show inboxTasksProvider;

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
          child: _TodayHero(greeting: _greeting(l10n, userName)),
        ),
        const SliverToBoxAdapter(child: _NextActionStrip()),
        const SliverToBoxAdapter(child: SizedBox(height: Space.lg)),
        const SliverToBoxAdapter(child: _AreaConstellation()),
        const SliverToBoxAdapter(child: SizedBox(height: Space.lg)),
        const SliverToBoxAdapter(child: _OnboardingCard()),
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
        const SliverToBoxAdapter(child: SizedBox(height: Space.lg)),
        const SliverToBoxAdapter(child: DashboardHomeSection()),
        const SliverToBoxAdapter(child: SizedBox(height: Space.lg)),
        const SliverToBoxAdapter(child: ReachOutTodayCard()),
        const SliverToBoxAdapter(child: SizedBox(height: Space.lg)),
        const SliverToBoxAdapter(child: _DashboardWidgets()),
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
        ActivityTimeline(limit: 8),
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
        loading: const Padding(
          padding: EdgeInsets.all(Space.lg),
          child: SkeletonRows(rows: 4),
        ),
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
        builder: (list) => _ThreadTimeline(tasks: list.take(8).toList(), ref: ref),
      ),
    );
  }
}

class _OverdueWidget extends ConsumerWidget {
  const _OverdueWidget();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final overdue = ref.watch(overdueTasksProvider);
    return AsyncRegion<List<PlannerTask>>(
      value: overdue,
      loading: const AppPanel(child: SkeletonRows(rows: 3)),
      isEmpty: (list) => list.isEmpty,
      empty: const SizedBox.shrink(),
      onRetry: () => ref.invalidate(overdueTasksProvider),
      builder: (list) => AppPanel(
        title: l10n.overviewOverdue,
        flush: true,
        actions: [AppBadge(label: '${list.length}', tone: BadgeTone.error)],
        child: Column(
          children: [
            for (final task in list.take(5))
              TaskRow(
                task: task,
                showDate: true,
                onToggle: () => toggleTaskCompletion(ref, task),
              ),
          ],
        ),
      ),
    );
  }
}

/// BR-07 dashboard aggregate widgets: today's schedule, time allocation,
/// project/goal/habit summaries and the finance snapshot, in one
/// `GET /analytics/dashboard/?date=` round trip.
class _DashboardWidgets extends ConsumerWidget {
  const _DashboardWidgets();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final dashboard = ref.watch(dashboardProvider);
    return AsyncRegion<DashboardData>(
      value: dashboard,
      loading: const AppPanel(child: SkeletonRows(rows: 4)),
      isEmpty: (d) => d.isEmpty,
      empty: AppPanel(
        child: EmptyState(
          compact: true,
          icon: Icons.insights_outlined,
          title: l10n.overviewNoData,
        ),
      ),
      onRetry: () => ref.invalidate(dashboardProvider),
      builder: (data) => LayoutBuilder(
        builder: (context, constraints) {
          const gap = Space.lg;
          final columns = constraints.maxWidth >= 900
              ? 3
              : constraints.maxWidth >= 600
                  ? 2
                  : 1;
          final width = (constraints.maxWidth - gap * (columns - 1)) / columns;
          final panels = <Widget>[
            if (!data.todayEvents.isEmpty)
              _DashboardSectionPanel(
                title: l10n.overviewSchedule,
                section: data.todayEvents,
                route: '/planner/calendar',
              ),
            if (data.timeAllocation.isNotEmpty)
              _TimeAllocationPanel(slices: data.timeAllocation),
            if (!data.projects.isEmpty)
              _DashboardSectionPanel(
                title: l10n.overviewProjects,
                section: data.projects,
                route: '/projects',
              ),
            if (!data.goals.isEmpty)
              _DashboardSectionPanel(
                title: l10n.overviewGoals,
                section: data.goals,
                route: '/goals',
              ),
            if (!data.habits.isEmpty)
              _DashboardSectionPanel(
                title: l10n.overviewHabits,
                section: data.habits,
                route: '/habits',
              ),
            if (!data.finance.isEmpty)
              _FinanceSnapshotPanel(
                section: data.finance,
                currency: data.financeCurrency,
              ),
          ];
          if (panels.isEmpty) {
            return AppPanel(
              child: EmptyState(
                compact: true,
                icon: Icons.insights_outlined,
                title: l10n.overviewNoData,
              ),
            );
          }
          return Wrap(
            spacing: gap,
            runSpacing: gap,
            children: [
              for (final panel in panels) SizedBox(width: width, child: panel),
            ],
          );
        },
      ),
    );
  }
}

class _DashboardSectionPanel extends StatelessWidget {
  const _DashboardSectionPanel({
    required this.title,
    required this.section,
    this.route,
  });

  final String title;
  final DashboardSection section;
  final String? route;

  @override
  Widget build(BuildContext context) {
    final t = context.type;
    final locale = Localizations.localeOf(context).toLanguageTag();
    return AppPanel(
      title: title,
      actions: [
        if (section.total != null)
          AppBadge(
            label: section.done == null
                ? '${section.total}'
                : '${section.done}/${section.total}',
            tone: BadgeTone.accent,
          ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (section.items.isEmpty && section.metrics.isEmpty)
            Text(
              AppLocalizations.of(context).overviewNoData,
              style: t.bodySecondary,
            ),
          for (final item in section.items.take(5))
            Padding(
              padding: const EdgeInsets.symmetric(vertical: Space.xs),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.title,
                          style: t.body.copyWith(
                            decoration:
                                item.done ? TextDecoration.lineThrough : null,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (item.at != null || item.subtitle.isNotEmpty)
                          Text(
                            [
                              if (item.at != null)
                                formatAppMonthDayTime(item.at!, locale),
                              if (item.subtitle.isNotEmpty) item.subtitle,
                            ].join(' · '),
                            style: t.caption,
                          ),
                      ],
                    ),
                  ),
                  if (item.progress != null)
                    Text(
                      '${item.progress! <= 1 ? (item.progress! * 100).round() : item.progress!.round()}%',
                      style: t.numeric,
                    ),
                ],
              ),
            ),
          for (final metric in section.metrics.entries)
            if (!const {
              'total',
              'done',
              'completed',
              'due_today_count',
              'overdue_count',
              'completed_today_count',
              'active_count',
            }.contains(metric.key))
              Padding(
                padding: const EdgeInsets.symmetric(vertical: Space.xs),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        _prettyKey(metric.key),
                        style: t.bodySecondary,
                      ),
                    ),
                    Text(metric.value, style: t.numeric),
                  ],
                ),
              ),
          if (route != null)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: AppButton(
                label: title,
                variant: AppButtonVariant.link,
                trailingIcon: Icons.arrow_forward_rounded,
                onPressed: () => context.go(route!),
              ),
            ),
        ],
      ),
    );
  }
}

class _TimeAllocationPanel extends StatelessWidget {
  const _TimeAllocationPanel({required this.slices});

  final List<TimeAllocationSlice> slices;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final t = context.type;
    return AppPanel(
      title: l10n.overviewTimeAllocation,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final slice in slices)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: Space.xs),
              child: Row(
                children: [
                  Expanded(child: Text(slice.label, style: t.body)),
                  if (slice.minutes != null)
                    Text(_formatMinutes(slice.minutes!), style: t.numeric),
                  if (slice.percentage != null) ...[
                    const SizedBox(width: Space.sm),
                    Text(
                      '${slice.percentage! <= 1 ? (slice.percentage! * 100).round() : slice.percentage!.round()}%',
                      style: t.caption,
                    ),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }

  String _formatMinutes(int minutes) {
    final h = minutes ~/ 60;
    final m = minutes % 60;
    return h > 0 ? '${h}h ${m.toString().padLeft(2, '0')}m' : '${m}m';
  }
}

class _FinanceSnapshotPanel extends StatelessWidget {
  const _FinanceSnapshotPanel({required this.section, this.currency});

  final DashboardSection section;
  final String? currency;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final t = context.type;
    final locale = Localizations.localeOf(context).toLanguageTag();
    return AppPanel(
      title: l10n.overviewFinance,
      actions: [
        AppButton(
          label: l10n.navFinance,
          variant: AppButtonVariant.link,
          trailingIcon: Icons.arrow_forward_rounded,
          onPressed: () => context.go('/finance'),
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (section.metrics.isEmpty && section.moneyMetrics.isEmpty)
            Text(l10n.overviewNoData, style: t.bodySecondary),
          for (final metric in section.moneyMetrics)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: Space.xs),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      _prettyKey(metric.label),
                      style: t.bodySecondary,
                    ),
                  ),
                  // Per-currency backend figures; never converted.
                  Text(
                    formatMoney(
                      metric.amount,
                      metric.currency ?? currency ?? defaultCurrencyCode,
                      locale,
                      unknown: metric.amount,
                    ),
                    style: t.numeric,
                  ),
                ],
              ),
            ),
          for (final metric in section.metrics.entries)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: Space.xs),
              child: Row(
                children: [
                  Expanded(
                    child: Text(_prettyKey(metric.key), style: t.bodySecondary),
                  ),
                  // IRR by default; never converted client-side.
                  Text(
                    formatMoney(
                      metric.value,
                      currency ?? defaultCurrencyCode,
                      locale,
                      unknown: metric.value,
                    ),
                    style: t.numeric,
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

String _prettyKey(String key) => key
    .replaceAll('_', ' ')
    .replaceFirstMapped(RegExp(r'^.'), (m) => m[0]!.toUpperCase());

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
        hoverColor: c.surfaceHover,
        child: Container(
          constraints: const BoxConstraints(minHeight: Space.rowHeight),
          padding: const EdgeInsets.symmetric(
            horizontal: Space.md,
            vertical: Space.xs,
          ),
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
                        decoration:
                            task.isDone ? TextDecoration.lineThrough : null,
                      ),
                    ),
                    if (showDate && due != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 1),
                        child: Text(
                          formatAppMonthDayTime(due, locale),
                          style: t.caption.copyWith(
                            color: task.isOverdue ? c.error : c.textTertiary,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              if (task.priority == TaskPriority.high ||
                  task.priority == TaskPriority.urgent) ...[
                const SizedBox(width: Space.sm),
                AppBadge(
                  label: task.priority.wire,
                  tone: task.priority == TaskPriority.urgent
                      ? BadgeTone.error
                      : BadgeTone.warning,
                ),
              ],
              if (trailing != null) ...[
                const SizedBox(width: Space.xs),
                trailing!,
              ],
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
    final l10n = AppLocalizations.of(context);
    return Semantics(
      button: true,
      checked: done,
      label: done ? l10n.taskMarkNotDone : l10n.taskMarkDone,
      child: InkWell(
        onTap: onTap,
        borderRadius: Radii.allMd,
        focusColor: c.accentSubtle,
        child: SizedBox(
          width: Space.controlHeight,
          height: Space.controlHeight,
          child: Center(
            child: AnimatedContainer(
              duration: Motion.fast,
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                color: done ? c.accent : Colors.transparent,
                shape: BoxShape.circle,
                border: Border.all(
                  color: done ? c.accent : c.borderStrong,
                  width: 1.4,
                ),
              ),
              child: done
                  ? Icon(Icons.check_rounded,
                      size: 13, color: c.onAccent)
                  : null,
            ),
          ),
        ),
      ),
    );
  }
}

/// First-run guidance: shown only when the account has no areas yet
/// (seed areas were removed; nothing is prefilled). Three ordered
/// next actions — area, then project, then task.
class _OnboardingCard extends ConsumerWidget {
  const _OnboardingCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final areas = ref.watch(areasProvider);
    final known = areas.value;
    if (known == null || known.isNotEmpty) return const SizedBox.shrink();
    final t = context.type;
    return Padding(
      padding: const EdgeInsets.only(bottom: Space.lg),
      child: AppPanel(
        title: l10n.overviewOnboardingTitle,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.overviewOnboardingBody, style: t.bodySecondary),
            const SizedBox(height: Space.md),
            Wrap(
              spacing: Space.sm,
              runSpacing: Space.sm,
              children: [
                AppButton(
                  label: l10n.overviewOnboardingArea,
                  icon: Icons.dashboard_customize_outlined,
                  onPressed: () => context.go('/areas'),
                ),
                AppButton(
                  label: l10n.overviewOnboardingProject,
                  icon: Icons.account_tree_outlined,
                  variant: AppButtonVariant.secondary,
                  onPressed: () => context.go('/projects'),
                ),
                AppButton(
                  label: l10n.overviewOnboardingTask,
                  icon: Icons.add_task_rounded,
                  variant: AppButtonVariant.secondary,
                  onPressed: () => context.go('/planner/tasks'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}


/// Editorial Today hero: huge Jalali date, intention line, day ring,
/// girih watermark. Numbers serve the day — no KPI card row.
class _TodayHero extends ConsumerStatefulWidget {
  const _TodayHero({required this.greeting});
  final String greeting;
  @override
  ConsumerState<_TodayHero> createState() => _TodayHeroState();
}

class _TodayHeroState extends ConsumerState<_TodayHero> {
  final _intention = TextEditingController();
  String get _key {
    final j = JalaliDate.fromDateTime(DateTime.now());
    return 'personal_os.intention.${j.year}-${j.month}-${j.day}';
  }

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) {
      final v = p.getString(_key);
      if (v != null && mounted) _intention.text = v;
    }).catchError((_) {});
  }

  @override
  void dispose() {
    _intention.dispose();
    super.dispose();
  }

  Future<void> _save(String v) async {
    try {
      final p = await SharedPreferences.getInstance();
      await p.setString(_key, v.trim());
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.colors;
    final t = context.type;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final fa = locale.startsWith('fa');
    final tasks = ref.watch(todayTasksProvider).value ?? const [];
    final done = tasks.where((e) => e.isDone).length;
    final total = tasks.length;
    final fraction = total == 0 ? 0.0 : done / total;
    final narrow = MediaQuery.sizeOf(context).width < 700;
    final heroText = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          fa ? '${l10n.navMyDay} · ${widget.greeting}' : '${l10n.navMyDay} · ${widget.greeting}'.toUpperCase(),
          style: t.label.copyWith(color: c.thread),
        ),
        const SizedBox(height: Space.sm),
        Semantics(
          header: true,
          child: Text(formatAppFullDate(DateTime.now(), locale),
              style: t.display.copyWith(fontSize: narrow ? 32 : 40)),
        ),
        const SizedBox(height: Space.sm),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: TextField(
            controller: _intention,
            onSubmitted: _save,
            onChanged: _save,
            style: t.heading.copyWith(color: c.textSecondary, fontWeight: FontWeight.w500),
            decoration: InputDecoration(
              isDense: true,
              filled: false,
              hintText: l10n.todayIntentionHint,
              hintStyle: t.heading.copyWith(color: c.textTertiary, fontWeight: FontWeight.w500),
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: UnderlineInputBorder(
                  borderSide: BorderSide(color: c.threadBright, width: 2)),
              contentPadding: EdgeInsets.zero,
            ),
          ),
        ),
        const SizedBox(height: Space.lg),
        Wrap(
          spacing: Space.sm,
          runSpacing: Space.sm,
          children: [
            AppButton(
              label: l10n.todayPlanDay,
              icon: Icons.wb_sunny_outlined,
              onPressed: () => context.go('/planner/my-day'),
            ),
            AppButton(
              label: l10n.navTasks,
              icon: Icons.add_rounded,
              variant: AppButtonVariant.secondary,
              onPressed: () => context.go('/planner/tasks'),
            ),
          ],
        ),
      ],
    );
    final ring = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ProgressRing(
          fraction: fraction,
          size: narrow ? 84 : 104,
          stroke: 7,
          semanticsLabel: l10n.todayDoneOf(
              formatAppCount(done, locale), formatAppCount(total, locale)),
          child: Text(
            total == 0 ? '—' : '${formatAppCount(done, locale)}/${formatAppCount(total, locale)}',
            style: t.numeric.copyWith(fontSize: 18),
          ),
        ),
        const SizedBox(height: Space.sm),
        Text(
          l10n.todayDoneOf(formatAppCount(done, locale), formatAppCount(total, locale)),
          style: t.caption,
          textAlign: TextAlign.center,
        ),
      ],
    );
    return ClipRect(
      child: Stack(
      children: [
        PositionedDirectional(
          end: -30,
          top: -40,
          child: GirihStar(size: 300, color: c.accent.withValues(alpha: 0.055), stroke: 1),
        ),
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(Space.xs, Space.md, Space.xs, Space.xl),
          child: narrow
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [heroText, const SizedBox(height: Space.lg), ring],
                )
              : Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(child: heroText),
                    const SizedBox(width: Space.xxl),
                    ring,
                  ],
                ),
        ),
      ],
      ),
    );
  }
}

/// Saffron-thread timeline of today's tasks: done = teal node,
/// first open = saffron now-node, later = hollow nodes.
class _ThreadTimeline extends StatelessWidget {
  const _ThreadTimeline({required this.tasks, required this.ref});
  final List<PlannerTask> tasks;
  final WidgetRef ref;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final firstOpen = tasks.indexWhere((e) => !e.isDone);
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(Space.lg, Space.sm, Space.sm, Space.md),
      child: Stack(
        children: [
          PositionedDirectional(
            start: 9,
            top: 14,
            bottom: 14,
            child: Container(width: 2, color: c.threadBright.withValues(alpha: 0.55)),
          ),
          Column(
            children: [
              for (var i = 0; i < tasks.length; i++)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Container(
                      width: 20,
                      height: 20,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: tasks[i].isDone
                            ? c.accent
                            : i == firstOpen
                                ? c.threadBright
                                : c.surface,
                        border: Border.all(
                          color: tasks[i].isDone
                              ? c.accent
                              : i == firstOpen
                                  ? c.thread
                                  : c.borderStrong,
                          width: i == firstOpen ? 3 : 1.5,
                        ),
                      ),
                      child: tasks[i].isDone
                          ? Icon(Icons.check_rounded, size: 12, color: c.onAccent)
                          : null,
                    ),
                    const SizedBox(width: Space.sm),
                    Expanded(
                      child: TaskRow(
                        task: tasks[i],
                        showDate: false,
                        onToggle: () => toggleTaskCompletion(ref, tasks[i]),
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ],
      ),
    );
  }
}


bool _orbitFa(BuildContext context) =>
    Localizations.localeOf(context).languageCode == 'fa';
String _orbitS(BuildContext context, String fa, String en) =>
    _orbitFa(context) ? fa : en;

/// Today Room, first question answered: what is the ONE next action?
/// Plus inbox triage count. One tap completes, one tap captures.
class _NextActionStrip extends ConsumerWidget {
  const _NextActionStrip();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final t = context.type;
    final today = ref.watch(todayTasksProvider).value ?? const [];
    final overdue = ref.watch(overdueTasksProvider).value ?? const [];
    final inbox = ref.watch(inboxTasksProvider).value ?? const [];
    final next = overdue.where((e) => !e.isDone).firstOrNull ??
        today.where((e) => !e.isDone).firstOrNull;

    return Container(
      padding: const EdgeInsets.all(Space.lg),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: Radii.allLg,
        border: Border.all(color: c.border),
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: c.threadSubtle,
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.bolt_rounded, color: c.thread, size: 24),
          ),
          const SizedBox(width: Space.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _orbitS(context, 'قدم بعدی', 'Next action'),
                  style: t.label.copyWith(color: c.thread),
                ),
                const SizedBox(height: 2),
                Text(
                  next?.title ??
                      _orbitS(context, 'امروز خالی است؛ یک کار بساز',
                          'Today is clear; create one task'),
                  style: t.heading,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                if (inbox.isNotEmpty)
                  Text(
                    _orbitS(
                        context,
                        '${inbox.length} مورد در اینباکس منتظر تریاژ است',
                        '${inbox.length} inbox items await triage'),
                    style: t.caption,
                  ),
              ],
            ),
          ),
          const SizedBox(width: Space.md),
          if (next != null)
            AppButton(
              label: _orbitS(context, 'انجام شد', 'Done'),
              icon: Icons.check_rounded,
              onPressed: () => toggleTaskCompletion(ref, next),
            )
          else
            AppButton(
              label: _orbitS(context, 'بساز', 'Create'),
              icon: Icons.add_rounded,
              onPressed: () => showOrbitComposer(context, ref),
            ),
          if (inbox.isNotEmpty) ...[
            const SizedBox(width: Space.sm),
            AppButton(
              label: _orbitS(context, 'تریاژ', 'Triage'),
              variant: AppButtonVariant.secondary,
              onPressed: () => context.go('/planner/inbox'),
            ),
          ],
        ],
      ),
    );
  }
}

/// Area constellation: your rooms as orbiting bodies, sized by how
/// much lives in them. Click a body to enter the room. No sidebar
/// list, no card grid — a map of your life.
class _AreaConstellation extends ConsumerWidget {
  const _AreaConstellation();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final t = context.type;
    final areas = ref.watch(areasProvider).value ?? const [];
    if (areas.isEmpty) return const SizedBox.shrink();
    final maxCount =
        areas.map((a) => a.totalCount).fold(1, (a, b) => a > b ? a : b);

    return Container(
      padding: const EdgeInsets.all(Space.lg),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: Radii.allLg,
        border: Border.all(color: c.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text(_orbitS(context, 'منظومه حوزه‌ها', 'Area constellation'),
                  style: t.sectionTitle),
              const Spacer(),
              TextButton.icon(
                onPressed: () => showOrbitComposer(
                  context,
                  ref,
                  initialKind: OrbitKind.area,
                ),
                icon: const Icon(Icons.add_rounded, size: 16),
                label: Text(_orbitS(context, 'حوزه تازه', 'New area')),
              ),
            ],
          ),
          const SizedBox(height: Space.md),
          LayoutBuilder(
            builder: (context, constraints) {
              final w = constraints.maxWidth;
              final layout = AreaConstellationLayout.compute(
                width: w,
                fractions: [
                  for (final a in areas) a.totalCount / maxCount,
                ],
              );
              return SizedBox(
                height: layout.height,
                child: Stack(
                  clipBehavior: Clip.hardEdge,
                  children: [
                    Positioned.fill(
                      child: CustomPaint(
                        painter: _OrbitRingsPainter(
                          color: c.border,
                          thread: c.threadBright.withValues(alpha: 0.35),
                        ),
                      ),
                    ),
                    for (var i = 0; i < areas.length; i++)
                      _constellationBody(context, areas[i], layout.orbs[i]),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _constellationBody(
    BuildContext context,
    dynamic area,
    Rect orb,
  ) {
    final c = context.colors;
    final t = context.type;
    final size = orb.width;
    final color = c.jewelFor(
        (area.color as String).isEmpty ? area.name as String : area.color as String);
    return Positioned(
      left: orb.left,
      top: orb.top,
      child: Semantics(
        button: true,
        label: area.name as String,
        child: Tooltip(
          message: area.name as String,
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: () => context.go('/areas/${area.id}'),
            child: Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: color.withValues(alpha: 0.16),
                border: Border.all(color: color, width: 2),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  JewelDot(color: color, size: 10),
                  const SizedBox(height: 3),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Text(
                      area.name as String,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: t.caption.copyWith(
                        color: c.textPrimary,
                        fontWeight: FontWeight.w700,
                        fontSize: 11.5,
                      ),
                    ),
                  ),
                  Text(
                    '${area.totalCount}',
                    style: t.caption.copyWith(color: c.textTertiary),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _OrbitRingsPainter extends CustomPainter {
  const _OrbitRingsPainter({required this.color, required this.thread});
  final Color color;
  final Color thread;

  @override
  void paint(Canvas canvas, Size size) {
    // Rings are inscribed ellipses: fully inside the panel at any
    // size, never escaping into neighbouring sections.
    final center = Offset(size.width / 2, size.height / 2);
    for (final (scale, paintColor, width) in [
      (0.52, color, 1.0),
      (0.76, thread, 1.4),
      (0.97, color, 1.0),
    ]) {
      final rect = Rect.fromCenter(
        center: center,
        width: (size.width - 8) * scale,
        height: (size.height - 8) * scale,
      );
      canvas.drawOval(
        rect,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = width
          ..color = paintColor,
      );
    }
  }

  @override
  bool shouldRepaint(_OrbitRingsPainter old) =>
      old.color != color || old.thread != thread;
}


/// Pure geometry for the Area constellation. Orbs are laid out in
/// rows of slots; every orb rect (including its label, which lives
/// inside the circle) is guaranteed inside [width] x [height] with
/// padding, for any area count. Height grows with rows instead of
/// orbs escaping or overlapping.
class AreaConstellationLayout {
  const AreaConstellationLayout({required this.height, required this.orbs});
  final double height;
  final List<Rect> orbs;

  static const double _pad = 10;
  static const double _gap = 12;

  static AreaConstellationLayout compute({
    required double width,
    required List<double> fractions,
  }) {
    final n = fractions.length;
    if (n == 0 || width <= 0) {
      return const AreaConstellationLayout(height: 0, orbs: []);
    }
    final narrow = width < 520;
    final minSlot = narrow ? 92.0 : 128.0;
    final usable = width - _pad * 2;
    var perRow = (usable / minSlot).floor().clamp(1, n);
    // Prefer balanced rows (7 areas -> 4+3, not 6+1).
    final rows = (n / perRow).ceil();
    perRow = (n / rows).ceil();
    final slotW = usable / perRow;
    final maxOrb = (slotW - _gap).clamp(44.0, narrow ? 92.0 : 118.0);
    final rowH = maxOrb + _gap * 2;
    final height = rows * rowH + _pad * 2;
    final orbs = <Rect>[];
    for (var i = 0; i < n; i++) {
      final row = i ~/ perRow;
      final col = i % perRow;
      final inRow = row == rows - 1 ? n - row * perRow : perRow;
      final rowWidth = inRow * slotW;
      final rowStart = _pad + (usable - rowWidth) / 2;
      final f = fractions[i].clamp(0.0, 1.0);
      final size = (maxOrb * (0.62 + 0.38 * f)).clamp(44.0, maxOrb);
      // Gentle arc lift within the row, bounded by the gap padding.
      final t = inRow == 1 ? 0.5 : col / (inRow - 1);
      final lift = _gap * 0.7 * (1 - (2 * t - 1) * (2 * t - 1));
      final cx = rowStart + slotW * (col + 0.5);
      final cy = _pad + rowH * (row + 0.5) - lift;
      orbs.add(Rect.fromCenter(
        center: Offset(
          cx.clamp(_pad + size / 2, width - _pad - size / 2),
          cy.clamp(_pad + size / 2, height - _pad - size / 2),
        ),
        width: size,
        height: size,
      ));
    }
    return AreaConstellationLayout(height: height, orbs: orbs);
  }
}
