/// Phase-2 pages: cross-module week board (17), dashboard home with
/// KPI cards + linked views (25), weekly review with orphan report
/// (14). Desktop-first: seven Jalali day columns at 1600×900.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/localization/generated/app_localizations.dart';
import '../../../core/api/api_result.dart';
import '../../../core/design_system/components/async_region.dart';
import '../../../core/design_system/components/buttons.dart';
import '../../../core/design_system/components/surfaces.dart';
import '../../../core/design_system/tokens.dart';
import '../../../core/design_system/typography.dart';
import '../../../core/utils/jalali.dart';
import '../../../core/utils/parsing.dart';
import '../../analytics/domain/analytics.dart';
import '../../analytics/presentation/analytics_controller.dart';
import '../data/boards_repository.dart';
import '../../phase3/domain/phase3.dart' show rolloverCountOf;
import '../../phase3/presentation/phase3_widgets.dart' show RolledBadge;
import '../domain/boards.dart';
import 'board_widgets.dart';
import 'module_boards.dart';

// ---------------------------------------------------------------------------
// Week board (17)
// ---------------------------------------------------------------------------

class WeekBoardPage extends ConsumerStatefulWidget {
  const WeekBoardPage({super.key, this.initialAnchor});

  final DateTime? initialAnchor;

  @override
  ConsumerState<WeekBoardPage> createState() => _WeekBoardPageState();
}

class _WeekBoardPageState extends ConsumerState<WeekBoardPage> {
  late DateTime _anchor;
  WeekBoard? _optimistic;

  @override
  void initState() {
    super.initState();
    final now = widget.initialAnchor ?? DateTime.now();
    _anchor = DateTime(now.year, now.month, now.day);
  }

  Future<void> _moveCard(
      WeekCard card, DateTime toDay, WeekBoard current) async {
    final previous = _optimistic ?? current;
    setState(() => _optimistic = current.moveCard(card, toDay));
    final repo = ref.read(boardsRepositoryProvider);
    final ApiResult<void> res;
    if (card.kind == WeekCardKind.promise) {
      // Promise follow-up reschedule: due date on the linked task when
      // present, else the contact's next_due.
      final taskId = card.raw['task_id']?.toString();
      res = taskId != null && taskId.isNotEmpty
          ? await repo.moveTaskDue(taskId, toDay)
          : await repo.patchEntity(
              '/people/contacts/',
              card.id,
              {'next_due': formatApiDate(toDay)},
            );
    } else {
      res = await repo.moveTaskDue(card.id, toDay);
    }
    if (!mounted) return;
    if (res.isSuccess) {
      ref.invalidate(weekBoardProvider(_anchor));
    } else {
      setState(() => _optimistic = previous);
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).p2MoveFailed)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final saturday = startOfAppWeek(_anchor, locale);
    final friday = saturday.add(const Duration(days: 6));
    final board = ref.watch(weekBoardProvider(_anchor));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PageHeader(
          title: l10n.p2WeekBoardTitle,
          subtitle:
              '${formatAppDate(saturday, locale)} – ${formatAppDate(friday, locale)} · ${l10n.p2WeekBoardSub}',
          actions: [
            AppButton(
              label: l10n.p2PrevWeek,
              variant: AppButtonVariant.secondary,
              icon: Icons.chevron_left_rounded,
              onPressed: () => setState(() {
                _anchor = _anchor.subtract(const Duration(days: 7));
                _optimistic = null;
              }),
            ),
            AppButton(
              label: l10n.p2Today,
              variant: AppButtonVariant.ghost,
              onPressed: () => setState(() {
                final now = DateTime.now();
                _anchor = DateTime(now.year, now.month, now.day);
                _optimistic = null;
              }),
            ),
            AppButton(
              label: l10n.p2NextWeek,
              variant: AppButtonVariant.secondary,
              trailingIcon: Icons.chevron_right_rounded,
              onPressed: () => setState(() {
                _anchor = _anchor.add(const Duration(days: 7));
                _optimistic = null;
              }),
            ),
          ],
        ),
        const SizedBox(height: Space.md),
        Expanded(
          child: AsyncRegion<WeekBoard>(
            value: board,
            loading: const SkeletonRows(rows: 8),
            onRetry: () => ref.invalidate(weekBoardProvider(_anchor)),
            builder: (data) {
              final effective = _optimistic ?? data;
              return WeekBoardView(
                board: effective,
                onMoveCard: (card, day) => _moveCard(card, day, effective),
              );
            },
          ),
        ),
      ],
    );
  }
}

/// The seven-column board itself; separated for widget tests.
class WeekBoardView extends StatelessWidget {
  const WeekBoardView({
    super.key,
    required this.board,
    required this.onMoveCard,
  });

  final WeekBoard board;
  final void Function(WeekCard card, DateTime toDay) onMoveCard;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.colors;
    final t = context.type;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final today = DateTime.now();
    final todayDay = DateTime(today.year, today.month, today.day);
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < board.days.length; i++) ...[
            SizedBox(
              width: 260,
              child: DragTarget<WeekCard>(
                onWillAcceptWithDetails: (d) => d.data.draggable,
                onAcceptWithDetails: (d) =>
                    onMoveCard(d.data, board.days[i].date),
                builder: (context, candidate, rejected) {
                  final day = board.days[i];
                  final isToday = day.date == todayDay;
                  return Container(
                    decoration: BoxDecoration(
                      color: candidate.isNotEmpty
                          ? c.accentSubtle
                          : isToday
                              ? c.threadSubtle.withValues(alpha: 0.45)
                              : c.canvas,
                      borderRadius: Radii.allMd,
                      border: Border.all(
                        color: candidate.isNotEmpty
                            ? c.accent
                            : isToday
                                ? c.threadBright
                                : c.border,
                        width: isToday ? 1.6 : 1,
                      ),
                    ),
                    padding: const EdgeInsets.all(Space.sm),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(children: [
                          if (isToday) ...[
                            Container(width: 8, height: 8, decoration: BoxDecoration(color: c.threadBright, shape: BoxShape.circle)),
                            const SizedBox(width: Space.xs),
                          ],
                          Expanded(child: Text(
                            jalaliWeekdayNamesFa[i % 7],
                            style: t.heading,
                            maxLines: 1,
                          )),
                          Text(formatAppCount(day.cards.length, locale), style: t.numeric.copyWith(fontSize: 12, color: c.textTertiary)),
                        ]),
                        Text(
                          day.jalaliLabel ??
                              formatAppMonthDay(day.date, locale),
                          style: t.caption,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: Space.sm),
                        Expanded(
                          child: day.cards.isEmpty
                              ? Center(
                                  child: Text(
                                    l10n.p2EmptyDay,
                                    style: t.caption,
                                    textAlign: TextAlign.center,
                                  ),
                                )
                              : ListView.separated(
                                  itemCount: day.cards.length,
                                  separatorBuilder: (_, __) =>
                                      const SizedBox(height: Space.sm),
                                  itemBuilder: (context, j) {
                                    final card = day.cards[j];
                                    final widget = _WeekCardView(card: card);
                                    if (!card.draggable) return widget;
                                    return LongPressDraggable<WeekCard>(
                                      data: card,
                                      delay: const Duration(milliseconds: 120),
                                      feedback: Material(
                                        color: Colors.transparent,
                                        child:
                                            SizedBox(width: 200, child: widget),
                                      ),
                                      childWhenDragging:
                                          Opacity(opacity: 0.35, child: widget),
                                      child: widget,
                                    );
                                  },
                                ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            const SizedBox(width: Space.sm),
          ],
        ],
      ),
    );
  }
}

class _WeekCardView extends StatelessWidget {
  const _WeekCardView({required this.card});

  final WeekCard card;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final (icon, label, tone) = switch (card.kind) {
      WeekCardKind.task => (
          Icons.check_circle_outline_rounded,
          l10n.p2CardTask,
          BadgeTone.accent
        ),
      WeekCardKind.habit => (
          Icons.repeat_rounded,
          l10n.p2CardHabit,
          BadgeTone.success
        ),
      WeekCardKind.event => (
          Icons.event_outlined,
          l10n.p2CardEvent,
          BadgeTone.info
        ),
      WeekCardKind.promise => (
          Icons.handshake_outlined,
          l10n.p2CardPromise,
          BadgeTone.warning
        ),
      WeekCardKind.alert => (
          Icons.warning_amber_rounded,
          l10n.p2CardAlert,
          BadgeTone.error
        ),
      WeekCardKind.other => (
          Icons.circle_outlined,
          l10n.p2CardTask,
          BadgeTone.neutral
        ),
    };
    return BoardCard(
      title: card.title,
      subtitle: card.subtitle,
      badges: [
        AppBadge(label: label, tone: tone, icon: icon),
        RolledBadge(count: rolloverCountOf(card.raw)),
        if (card.done)
          AppBadge(label: l10n.p2HealthDone, tone: BadgeTone.success),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Dashboard home (25)
// ---------------------------------------------------------------------------

/// KPI grid (max 9, sparkline + delta) and linked views. Embedded at
/// the top of Overview; also usable standalone.
class DashboardHomeSection extends ConsumerWidget {
  const DashboardHomeSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    // One request: KPI/linked views ride the existing dashboard payload.
    final dashboard = ref.watch(dashboardProvider);
    return AsyncRegion<DashboardData>(
      value: dashboard,
      loading: const SkeletonRows(rows: 4),
      onRetry: () => ref.invalidate(dashboardProvider),
      builder: (dashboardData) {
        final data = dashboardData.home;
        final empty = data.kpis.isEmpty &&
            data.today.isEmpty &&
            data.goalsAtRisk.isEmpty &&
            data.overduePeople.isEmpty &&
            data.budgetAlerts.isEmpty &&
            data.projectsNoNextAction.isEmpty;
        if (empty) {
          return AppPanel(
            title: l10n.p2Dashboard,
            child: Text(l10n.overviewNoData, style: context.type.bodySecondary),
          );
        }
        return DashboardHomeView(data: data, title: l10n.p2Dashboard);
      },
    );
  }
}

class DashboardHomeView extends StatelessWidget {
  const DashboardHomeView({super.key, required this.data, this.title});

  final DashboardHome data;
  final String? title;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final t = context.type;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (title != null) ...[
          Text(title!, style: t.sectionTitle),
          const SizedBox(height: Space.md),
        ],
        if (data.kpis.isNotEmpty)
          LayoutBuilder(
            builder: (context, constraints) {
              final columns = constraints.maxWidth >= 1200
                  ? 5
                  : constraints.maxWidth >= 800
                      ? 3
                      : 2;
              final width =
                  (constraints.maxWidth - Space.md * (columns - 1)) / columns;
              return Wrap(
                spacing: Space.md,
                runSpacing: Space.md,
                children: [
                  for (final kpi in capKpis(data.kpis))
                    SizedBox(
                      width: width,
                      child: KpiCard(
                        kpi: kpi,
                        onTap: kpi.route == null
                            ? null
                            : () => context.go(kpi.route!),
                      ),
                    ),
                ],
              );
            },
          ),
        if (data.today.isNotEmpty ||
            data.goalsAtRisk.isNotEmpty ||
            data.overduePeople.isNotEmpty ||
            data.budgetAlerts.isNotEmpty ||
            data.projectsNoNextAction.isNotEmpty) ...[
          const SizedBox(height: Space.lg),
          LayoutBuilder(
            builder: (context, constraints) {
              final panels = <Widget>[
                if (data.today.isNotEmpty)
                  _LinkedPanel(
                    title: l10n.p2LinkedToday,
                    items: data.today,
                    route: '/planner/my-day',
                  ),
                if (data.goalsAtRisk.isNotEmpty)
                  _LinkedPanel(
                    title: l10n.p2GoalsAtRisk,
                    items: data.goalsAtRisk,
                    route: '/goals',
                  ),
                if (data.overduePeople.isNotEmpty)
                  _LinkedPanel(
                    title: l10n.p2OverduePeople,
                    items: data.overduePeople,
                    route: '/people',
                  ),
                if (data.budgetAlerts.isNotEmpty)
                  _LinkedPanel(
                    title: l10n.p2BudgetAlerts,
                    items: data.budgetAlerts,
                    route: '/finance',
                  ),
                if (data.projectsNoNextAction.isNotEmpty)
                  _LinkedPanel(
                    title: l10n.p2ProjectsNoNext,
                    items: data.projectsNoNextAction,
                    route: '/projects',
                  ),
              ];
              if (constraints.maxWidth < 900) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final panel in panels) ...[
                      panel,
                      const SizedBox(height: Space.md),
                    ],
                  ],
                );
              }
              return Wrap(
                spacing: Space.md,
                runSpacing: Space.md,
                children: [
                  for (final panel in panels)
                    SizedBox(
                      width: (constraints.maxWidth - Space.md * 2) / 3,
                      child: panel,
                    ),
                ],
              );
            },
          ),
        ],
      ],
    );
  }
}

class _LinkedPanel extends StatelessWidget {
  const _LinkedPanel({
    required this.title,
    required this.items,
    required this.route,
  });

  final String title;
  final List<LinkedViewItem> items;
  final String route;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final t = context.type;
    final locale = Localizations.localeOf(context).toLanguageTag();
    return AppPanel(
      title: '$title (${formatAppCount(items.length, locale)})',
      actions: [
        AppButton(
          label: l10n.p2Open,
          variant: AppButtonVariant.ghost,
          onPressed: () => context.go(route),
        ),
      ],
      child: items.isEmpty
          ? Text('—', style: t.caption)
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final item in items.take(5))
                  Material(
                      color: Colors.transparent,
                      child: ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          item.title,
                          style: t.body,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: item.subtitle.isEmpty
                            ? null
                            : Text(
                                item.subtitle,
                                style: t.caption,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                        onTap: () => context.go(item.route ?? route),
                      )),
              ],
            ),
    );
  }
}

// ---------------------------------------------------------------------------
// Weekly review + orphans (14)
// ---------------------------------------------------------------------------

class WeeklyReviewPage extends ConsumerWidget {
  const WeeklyReviewPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PageHeader(
            title: l10n.navWeeklyReview,
            subtitle: l10n.p2Orphans,
            actions: [
              AppButton(
                label: l10n.navWeekBoard,
                variant: AppButtonVariant.secondary,
                onPressed: () => context.go('/planner/week'),
              ),
            ],
          ),
          const SizedBox(height: Space.lg),
          const OrphanReportSection(),
          const SizedBox(height: Space.lg),
          const ReachOutTodayCard(),
          const SizedBox(height: Space.xl),
        ],
      ),
    );
  }
}

class OrphanReportSection extends ConsumerWidget {
  const OrphanReportSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final report = ref.watch(orphansProvider);
    return AppPanel(
      title: l10n.p2Orphans,
      child: AsyncRegion<OrphanReport>(
        value: report,
        loading: const SkeletonRows(rows: 4),
        onRetry: () => ref.invalidate(orphansProvider),
        builder: (data) => OrphanReportView(data: data),
      ),
    );
  }
}

class OrphanReportView extends StatelessWidget {
  const OrphanReportView({super.key, required this.data});

  final OrphanReport data;

  String _title(AppLocalizations l10n, String key) => switch (key) {
        'projects_without_next_action' => l10n.p2OrphanProjectsNoNext,
        'goals_without_project_or_habit' => l10n.p2OrphanGoalsNoProject,
        'habits_without_goal' => l10n.p2OrphanHabitsNoGoal,
        'people_without_recent_contact' => l10n.p2OrphanPeopleStale,
        _ => key,
      };

  String _route(String key, LinkedViewItem item) =>
      item.route ??
      switch (key) {
        'projects_without_next_action' => '/projects/${item.id}',
        'goals_without_project_or_habit' => '/goals/${item.id}',
        'habits_without_goal' => '/habits',
        'people_without_recent_contact' => '/people/${item.id}',
        _ => '/overview',
      };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final t = context.type;
    final locale = Localizations.localeOf(context).toLanguageTag();
    if (data.isClean) {
      return Row(
        children: [
          Icon(Icons.check_circle_outline_rounded,
              size: 18, color: context.colors.success),
          const SizedBox(width: Space.sm),
          Text(l10n.p2OrphanNone, style: t.body),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final group in data.groups)
          if (group.items.isNotEmpty) ...[
            Text(
              '${_title(l10n, group.key)} (${formatAppCount(group.items.length, locale)})',
              style: t.heading,
            ),
            const SizedBox(height: Space.xs),
            for (final item in group.items)
              Material(
                  color: Colors.transparent,
                  child: ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(Icons.link_off_rounded,
                        size: 16, color: context.colors.warning),
                    title: Text(item.title, style: t.body),
                    subtitle: item.subtitle.isEmpty
                        ? null
                        : Text(item.subtitle, style: t.caption),
                    trailing: const Icon(Icons.arrow_forward_rounded, size: 16),
                    onTap: () => context.go(_route(group.key, item)),
                  )),
            const SizedBox(height: Space.md),
          ],
      ],
    );
  }
}
