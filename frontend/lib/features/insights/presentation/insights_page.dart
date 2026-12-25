import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/localization/generated/app_localizations.dart';
import '../../../core/api/api_result.dart';
import '../../../core/design_system/components/async_region.dart';
import '../../../core/design_system/components/surfaces.dart';
import '../../../core/design_system/tokens.dart';
import '../../../core/design_system/typography.dart';
import '../../analytics/domain/analytics.dart';
import '../../boards/domain/boards.dart';
import '../../boards/presentation/board_widgets.dart';
import '../../phase4/presentation/phase4_pages.dart';
import '../../analytics/presentation/analytics_controller.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../finance/domain/finance.dart';
import '../../finance/presentation/finance_controller.dart';
import '../../finance/presentation/finance_sheet.dart';
import '../../finance/presentation/finance_widgets.dart';
import '../../goals/data/goals_repository.dart';
import '../../goals/domain/goal.dart';
import '../../goals/presentation/goals_forms.dart';
import '../../goals/presentation/goals_labels.dart';
import '../../habits/data/habits_repository.dart';
import '../../habits/domain/habit.dart';
import '../../planner/data/planner_repository.dart';
import '../../planner/domain/planner_task.dart';
import '../../planner/presentation/tasks_controller.dart';
import '../../../core/utils/jalali.dart';
import '../../../core/utils/money.dart';

T _unwrap<T>(ApiResult<T> result) => switch (result) {
      ApiSuccess(:final data) => data,
      ApiFailure(:final error) => throw error,
    };

class InsightsPlannerSummary {
  const InsightsPlannerSummary(
      {required this.total, required this.done, required this.overdue});

  final int total;
  final int done;
  final int overdue;
}

/// Planner totals come from the backend pagination `total`, not client sums.
final insightsPlannerSummaryProvider =
    FutureProvider.autoDispose<InsightsPlannerSummary>((ref) async {
  ref.watch(sessionEpochProvider);
  final repo = ref.watch(plannerRepositoryProvider);
  final total =
      _unwrap(await repo.listTasks(const TaskQuery(pageSize: 1))).total;
  final done = _unwrap(
    await repo
        .listTasks(const TaskQuery(statuses: [TaskStatus.done], pageSize: 1)),
  ).total;
  // Same filter as `tasks/overdue/`: due before now, excluding done and cancelled.
  final overdue = _unwrap(
    await repo.listTasks(
      TaskQuery(
        statuses: const [
          TaskStatus.inbox,
          TaskStatus.todo,
          TaskStatus.inProgress
        ],
        dueBefore: DateTime.now(),
        pageSize: 1,
      ),
    ),
  ).total;
  return InsightsPlannerSummary(total: total, done: done, overdue: overdue);
});

final insightsHabitStreaksProvider =
    FutureProvider.autoDispose<List<HabitStreak>>((ref) async {
  ref.watch(sessionEpochProvider);
  return _unwrap(await ref.read(habitsRepositoryProvider).streaks());
});

class InsightsGoalProgress {
  const InsightsGoalProgress({required this.goal, this.progress});

  final Goal goal;
  final GoalProgress? progress;
}

/// Goal progress is only present on `goals/{id}/summary/`; show it verbatim.
final insightsGoalProgressProvider =
    FutureProvider.autoDispose<List<InsightsGoalProgress>>((ref) async {
  ref.watch(sessionEpochProvider);
  final repo = ref.read(goalsRepositoryProvider);
  final goals = _unwrap(await repo.listGoals(const GoalsQuery())).items;
  if (goals.isEmpty) return const [];
  final summaries =
      await Future.wait(goals.map((goal) => repo.goalSummary(goal.id)));
  final result = <InsightsGoalProgress>[];
  for (var i = 0; i < goals.length; i++) {
    final detail = _unwrap(summaries[i]);
    result.add(InsightsGoalProgress(
      goal: goals[i],
      progress: detail.progress ?? detail.goal.progress,
    ));
  }
  return result;
});

class InsightsPage extends ConsumerWidget {
  const InsightsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final range = ref.watch(financeReportRangeProvider);
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PageHeader(title: l10n.navInsights, subtitle: l10n.insightsSubtitle),
          const SizedBox(height: Space.lg),
          AppPanel(
            title: l10n.financeReportRange,
            child: Wrap(
              spacing: Space.lg,
              runSpacing: Space.md,
              children: [
                SizedBox(
                  width: 180,
                  child: FinanceDateField(
                    label: l10n.financeFromDate,
                    value: range.start,
                    onPick: () => _pick(context, ref, range, start: true),
                  ),
                ),
                SizedBox(
                  width: 180,
                  child: FinanceDateField(
                    label: l10n.financeToDate,
                    value: range.end,
                    onPick: () => _pick(context, ref, range, start: false),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: Space.md),
          const _DailySeriesChart(),
          const SizedBox(height: Space.md),
          const _InsightsGrid(),
          const SizedBox(height: Space.md),
          const InsightsPhase4Section(),
          const SizedBox(height: Space.xxl),
        ],
      ),
    );
  }

  Future<void> _pick(BuildContext context, WidgetRef ref, ReportRange range,
      {required bool start}) async {
    final picked =
        await pickFinanceDate(context, start ? range.start : range.end);
    if (picked == null) return;
    final notifier = ref.read(financeReportRangeProvider.notifier);
    if (start) {
      notifier.update(start: picked);
    } else {
      notifier.update(end: picked);
    }
  }
}

class _InsightsGrid extends StatelessWidget {
  const _InsightsGrid();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = Space.lg;
        final wide = constraints.maxWidth >= 700;
        final itemWidth =
            wide ? (constraints.maxWidth - gap) / 2 : constraints.maxWidth;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            SizedBox(width: itemWidth, child: const _AnalyticsPanel()),
            SizedBox(width: itemWidth, child: const _PlannerPanel()),
            SizedBox(width: itemWidth, child: const _NetWorthPanel()),
            SizedBox(width: itemWidth, child: const _CashFlowPanel()),
            SizedBox(width: itemWidth, child: const _SpendingPanel()),
            SizedBox(width: itemWidth, child: const _HabitStreaksPanel()),
            SizedBox(width: itemWidth, child: const _GoalProgressPanel()),
          ],
        );
      },
    );
  }
}

/// BR-10 `GET /analytics/insights/?from=&to=`: productivity / time /
/// habit / finance series in one shape, rendered generically so new
/// series from the backend appear without a client change. Money-like
/// values are formatted as IRR (or the section currency), never converted.
class _AnalyticsPanel extends ConsumerWidget {
  const _AnalyticsPanel();

  bool _isMoneyKey(String key) => const [
        'amount',
        'income',
        'expense',
        'net_worth',
        'balance',
        'spending',
        'revenue',
        'total_income',
        'total_expenses',
        'net_cash_flow',
        'net',
        'total_balance',
      ].any(key.contains);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final t = context.type;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final insights = ref.watch(analyticsInsightsProvider);
    return AppPanel(
      title: l10n.insightsAnalyticsTitle,
      child: AsyncRegion<InsightsData>(
        value: insights,
        loading: const SkeletonRows(rows: 4),
        isEmpty: (d) => d.isEmpty,
        empty: EmptyState(
          compact: true,
          icon: Icons.insights_outlined,
          title: l10n.insightsSeriesEmpty,
        ),
        onRetry: () => ref.invalidate(analyticsInsightsProvider),
        builder: (data) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final section in data.sections) ...[
              Text(
                section.title.isNotEmpty
                    ? section.title
                    : _prettyInsightKey(section.key),
                style: t.heading,
              ),
              const SizedBox(height: Space.xs),
              for (final metric in section.metrics.entries)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Row(
                    children: [
                      Expanded(
                          child: Text(_prettyInsightKey(metric.key),
                              style: t.bodySecondary)),
                      Text(
                        _isMoneyKey(metric.key)
                            ? formatMoney(
                                metric.value,
                                section.currency ?? defaultCurrencyCode,
                                locale,
                                unknown: metric.value,
                              )
                            : metric.value,
                        style: t.numeric,
                      ),
                    ],
                  ),
                ),
              for (final metric in section.moneyMetrics)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Row(
                    children: [
                      Expanded(
                          child: Text(_prettyInsightKey(metric.label),
                              style: t.bodySecondary)),
                      Text(
                        formatMoney(
                          metric.amount,
                          metric.currency ??
                              section.currency ??
                              defaultCurrencyCode,
                          locale,
                          unknown: metric.amount,
                        ),
                        style: t.numeric,
                      ),
                    ],
                  ),
                ),
              for (final point in section.points.take(12))
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          point.date != null
                              ? formatAppDate(point.date!, locale)
                              : point.label,
                          style: t.bodySecondary,
                        ),
                      ),
                      if (point.value != null)
                        Text(
                          _isMoneyKey(section.key)
                              ? formatMoney(
                                  point.value,
                                  section.currency ?? defaultCurrencyCode,
                                  locale,
                                  unknown: point.value!,
                                )
                              : point.value!,
                          style: t.numeric,
                        ),
                    ],
                  ),
                ),
              const SizedBox(height: Space.md),
            ],
          ],
        ),
      ),
    );
  }
}

String _prettyInsightKey(String key) => key
    .replaceAll('_', ' ')
    .replaceFirstMapped(RegExp(r'^.'), (m) => m[0]!.toUpperCase());

class _PlannerPanel extends ConsumerWidget {
  const _PlannerPanel();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final summary = ref.watch(insightsPlannerSummaryProvider);
    return AppPanel(
      title: l10n.insightsPlannerTitle,
      child: AsyncRegion<InsightsPlannerSummary>(
        value: summary,
        loading: const SkeletonRows(rows: 2),
        isEmpty: (s) => s.total == 0 && s.done == 0 && s.overdue == 0,
        empty: EmptyState(
          compact: true,
          icon: Icons.checklist_rounded,
          title: l10n.insightsNoTasksTitle,
          body: l10n.insightsNoTasksBody,
        ),
        onRetry: () => ref.invalidate(insightsPlannerSummaryProvider),
        builder: (s) => Wrap(
          spacing: Space.xl,
          runSpacing: Space.md,
          children: [
            _CountMetric(label: l10n.insightsTotalTasks, value: s.total),
            _CountMetric(label: l10n.insightsDoneTasks, value: s.done),
            _CountMetric(
              label: l10n.insightsOverdueTasks,
              value: s.overdue,
              tone: s.overdue > 0 ? context.colors.error : null,
            ),
          ],
        ),
      ),
    );
  }
}

class _CountMetric extends StatelessWidget {
  const _CountMetric({required this.label, required this.value, this.tone});

  final String label;
  final int value;
  final Color? tone;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.type;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, style: t.caption),
        const SizedBox(height: 2),
        Text('$value',
            style: t.pageTitle.copyWith(color: tone ?? c.textPrimary)),
      ],
    );
  }
}

class _NetWorthPanel extends ConsumerWidget {
  const _NetWorthPanel();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final c = context.colors;
    final t = context.type;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final netWorth = ref.watch(financeNetWorthProvider);
    return AppPanel(
      title: l10n.financeNetWorthTitle,
      child: AsyncRegion<NetWorthReport>(
        value: netWorth,
        loading: const SkeletonRows(rows: 2),
        isEmpty: (r) =>
            r.netWorth == null &&
            r.totalAssets == null &&
            r.totalLiabilities == null,
        empty: EmptyState(
          compact: true,
          icon: Icons.account_balance_wallet_outlined,
          title: l10n.insightsNoFinanceTitle,
          body: l10n.insightsNoFinanceBody,
        ),
        onRetry: () => ref.invalidate(financeNetWorthProvider),
        builder: (report) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: Space.xl,
              runSpacing: Space.md,
              children: [
                FinanceMetric(
                  label: l10n.financeTotalAssets,
                  value: report.totalAssets,
                  currency: report.functionalCurrency,
                ),
                FinanceMetric(
                  label: l10n.financeTotalLiabilities,
                  value: report.totalLiabilities,
                  currency: report.functionalCurrency,
                ),
                FinanceMetric(
                  label: l10n.financeNetWorth,
                  value: report.netWorth,
                  currency: report.functionalCurrency,
                  emphasis: true,
                ),
              ],
            ),
            if (report.asOf != null) ...[
              const SizedBox(height: Space.sm),
              Text(
                l10n.financeAsOf(formatAppDate(report.asOf!, locale)),
                style: t.caption.copyWith(color: c.textSecondary),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _CashFlowPanel extends ConsumerWidget {
  const _CashFlowPanel();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final cashFlow = ref.watch(financeCashFlowProvider);
    return AppPanel(
      title: l10n.financeCashFlowTitle,
      child: AsyncRegion<CashFlowReport>(
        value: cashFlow,
        loading: const SkeletonRows(rows: 3),
        isEmpty: (r) =>
            r.points.isEmpty &&
            r.totalIncome == null &&
            r.totalExpenses == null &&
            r.netCashFlow == null,
        empty: EmptyState(
          compact: true,
          icon: Icons.show_chart_rounded,
          title: l10n.financeNoCashFlow,
        ),
        onRetry: () => ref.invalidate(financeCashFlowProvider),
        builder: (report) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              spacing: Space.xl,
              runSpacing: Space.md,
              children: [
                FinanceMetric(
                  label: l10n.financeTotalIncome,
                  value: report.totalIncome,
                  currency: report.currencyCode,
                ),
                FinanceMetric(
                  label: l10n.financeTotalExpenses,
                  value: report.totalExpenses,
                  currency: report.currencyCode,
                ),
                FinanceMetric(
                  label: l10n.financeNetCashFlow,
                  value: report.netCashFlow,
                  currency: report.currencyCode,
                  emphasis: true,
                ),
              ],
            ),
            for (var i = 0; i < report.points.length; i++)
              _CashFlowPointRow(point: report.points[i]),
          ],
        ),
      ),
    );
  }
}

class _CashFlowPointRow extends StatelessWidget {
  const _CashFlowPointRow({required this.point});

  final CashFlowPoint point;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.colors;
    final t = context.type;
    final locale = Localizations.localeOf(context).toLanguageTag();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Divider(height: 1, color: c.divider),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: Space.sm),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(point.period, style: t.heading),
              const SizedBox(height: Space.xs),
              Wrap(
                spacing: Space.lg,
                runSpacing: Space.xs,
                children: [
                  _InlineStat(
                    label: l10n.financeIncome,
                    value: formatMoney(point.income, point.currencyCode, locale,
                        unknown: l10n.financeUnknown),
                  ),
                  _InlineStat(
                    label: l10n.financeExpenses,
                    value: formatMoney(
                        point.expenses, point.currencyCode, locale,
                        unknown: l10n.financeUnknown),
                  ),
                  _InlineStat(
                    label: l10n.financeNet,
                    value: formatMoney(point.net, point.currencyCode, locale,
                        unknown: l10n.financeUnknown),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _InlineStat extends StatelessWidget {
  const _InlineStat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final t = context.type;
    return Wrap(
      spacing: Space.xs,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text('$label:', style: t.caption),
        Text(value, style: t.body.copyWith(fontWeight: FontWeight.w600)),
      ],
    );
  }
}

class _SpendingPanel extends ConsumerWidget {
  const _SpendingPanel();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final spending = ref.watch(financeSpendingProvider);
    return AppPanel(
      title: l10n.financeSpendingByCategoryTitle,
      child: AsyncRegion<SpendingByCategoryReport>(
        value: spending,
        loading: const SkeletonRows(rows: 4),
        isEmpty: (r) => r.items.isEmpty,
        empty: EmptyState(
          compact: true,
          icon: Icons.pie_chart_outline_rounded,
          title: l10n.financeNoSpending,
          body: l10n.financeNoSpendingBody,
        ),
        onRetry: () => ref.invalidate(financeSpendingProvider),
        builder: (report) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              spacing: Space.xl,
              runSpacing: Space.md,
              children: [
                FinanceMetric(
                  label: l10n.financeTotal,
                  value: report.total,
                  currency: report.currencyCode,
                  emphasis: true,
                ),
              ],
            ),
            const SizedBox(height: Space.sm),
            for (var i = 0; i < report.items.length; i++)
              FinanceSpendingRow(
                item: report.items[i],
                color: AppColors.chartSeries[i % AppColors.chartSeries.length],
              ),
          ],
        ),
      ),
    );
  }
}

class _HabitStreaksPanel extends ConsumerWidget {
  const _HabitStreaksPanel();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final c = context.colors;
    final streaks = ref.watch(insightsHabitStreaksProvider);
    return AppPanel(
      title: l10n.insightsHabitsStreaksTitle,
      flush: true,
      child: AsyncRegion<List<HabitStreak>>(
        value: streaks,
        loading: const Padding(
            padding: EdgeInsets.all(Space.lg), child: SkeletonRows(rows: 3)),
        isEmpty: (list) => list.isEmpty,
        empty: EmptyState(
          compact: true,
          icon: Icons.local_fire_department_outlined,
          title: l10n.insightsNoStreaksTitle,
          body: l10n.insightsNoStreaksBody,
        ),
        onRetry: () => ref.invalidate(insightsHabitStreaksProvider),
        builder: (list) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < list.length; i++) ...[
              if (i > 0) Divider(height: 1, color: c.divider),
              _HabitStreakRow(streak: list[i]),
            ],
          ],
        ),
      ),
    );
  }
}

class _HabitStreakRow extends StatelessWidget {
  const _HabitStreakRow({required this.streak});

  final HabitStreak streak;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final t = context.type;
    return Padding(
      padding:
          const EdgeInsets.symmetric(horizontal: Space.lg, vertical: Space.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(streak.habitTitle,
                    style: t.heading,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis),
                const SizedBox(height: Space.xs),
                Wrap(
                  spacing: Space.md,
                  runSpacing: Space.xs,
                  children: [
                    Text('${l10n.habitsCurrentStreak}: ${streak.currentStreak}',
                        style: t.bodySecondary),
                    Text(
                        '${l10n.habitsLongestStreakLabel}: ${streak.longestStreak}',
                        style: t.bodySecondary),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: Space.sm),
          AppBadge(
            label: l10n.habitsStreakBadge(streak.currentStreak),
            tone: BadgeTone.accent,
            icon: Icons.local_fire_department_rounded,
          ),
        ],
      ),
    );
  }
}

class _GoalProgressPanel extends ConsumerWidget {
  const _GoalProgressPanel();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final c = context.colors;
    final goals = ref.watch(insightsGoalProgressProvider);
    return AppPanel(
      title: l10n.insightsGoalsProgressTitle,
      flush: true,
      child: AsyncRegion<List<InsightsGoalProgress>>(
        value: goals,
        loading: const Padding(
            padding: EdgeInsets.all(Space.lg), child: SkeletonRows(rows: 3)),
        isEmpty: (list) => list.isEmpty,
        empty: EmptyState(
          compact: true,
          icon: Icons.flag_outlined,
          title: l10n.insightsNoGoalsTitle,
          body: l10n.insightsNoGoalsBody,
        ),
        onRetry: () => ref.invalidate(insightsGoalProgressProvider),
        builder: (list) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < list.length; i++) ...[
              if (i > 0) Divider(height: 1, color: c.divider),
              _GoalProgressRow(item: list[i]),
            ],
          ],
        ),
      ),
    );
  }
}

class _GoalProgressRow extends StatelessWidget {
  const _GoalProgressRow({required this.item});

  final InsightsGoalProgress item;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final t = context.type;
    final progress = item.progress;
    return Padding(
      padding:
          const EdgeInsets.symmetric(horizontal: Space.lg, vertical: Space.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(item.goal.title,
                    style: t.heading,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis),
              ),
              const SizedBox(width: Space.sm),
              AppBadge(
                  label: goalStatusLabel(l10n, item.goal.status),
                  tone: goalStatusTone(item.goal.status)),
            ],
          ),
          const SizedBox(height: Space.sm),
          if (progress != null) ...[
            GoalProgressBar(progress: progress),
            const SizedBox(height: Space.xs),
            Wrap(
              spacing: Space.sm,
              runSpacing: Space.xs,
              children: [
                Text('${formatMetric(progress.percentage)}%', style: t.numeric),
                Text(
                    l10n.goalsProgressSummary(
                        progress.completed, progress.total),
                    style: t.caption),
              ],
            ),
          ] else
            Text(l10n.insightsGoalNoProgress, style: t.caption),
        ],
      ),
    );
  }
}

/// Daily series as a real chart (feature 22) instead of text rows:
/// first dated section from the insights payload, Jalali x labels.
class _DailySeriesChart extends ConsumerWidget {
  const _DailySeriesChart();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final insights = ref.watch(analyticsInsightsProvider);
    return AppPanel(
      title: l10n.p2DailySeries,
      child: AsyncRegion<InsightsData>(
        value: insights,
        loading: const SkeletonRows(rows: 4),
        onRetry: () => ref.invalidate(analyticsInsightsProvider),
        builder: (data) {
          final section = data.sections.firstWhere(
            (s) => s.points.any((p) => p.date != null),
            orElse: () => const InsightSection(key: ''),
          );
          return SeriesLineChart(
            points: [
              for (final point in section.points)
                SeriesPoint(
                  date: point.date,
                  label: point.label,
                  value: double.tryParse(point.value ?? '') ?? 0,
                ),
            ],
          );
        },
      ),
    );
  }
}
