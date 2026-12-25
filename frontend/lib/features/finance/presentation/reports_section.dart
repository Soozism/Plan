import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/localization/generated/app_localizations.dart';
import '../../../core/design_system/components/async_region.dart';
import '../../../core/design_system/components/surfaces.dart';
import '../../../core/design_system/tokens.dart';
import '../../../core/design_system/typography.dart';
import '../../phase4/presentation/phase4_pages.dart';
import '../domain/finance.dart';
import 'finance_controller.dart';
import 'finance_sheet.dart';
import 'finance_widgets.dart';
import '../../../core/utils/jalali.dart';
import '../../../core/utils/money.dart';

class FinanceReportsSection extends ConsumerWidget {
  const FinanceReportsSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final range = ref.watch(financeReportRangeProvider);
    final cashFlow = ref.watch(financeCashFlowProvider);
    final spending = ref.watch(financeSpendingProvider);

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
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
          AppPanel(
            title: l10n.financeCashFlowTitle,
            child: AsyncRegion<CashFlowReport>(
              value: cashFlow,
              loading: const SkeletonRows(rows: 3),
              isEmpty: (report) => report.points.isEmpty,
              empty: EmptyState(
                compact: true,
                title: l10n.financeNoCashFlow,
                icon: Icons.show_chart_rounded,
              ),
              onRetry: () => ref.invalidate(financeCashFlowProvider),
              builder: (report) => _CashFlowBody(report: report),
            ),
          ),
          const SizedBox(height: Space.md),
          AppPanel(
            title: l10n.financeSpendingByCategoryTitle,
            child: AsyncRegion<SpendingByCategoryReport>(
              value: spending,
              loading: const SkeletonRows(rows: 4),
              isEmpty: (report) => report.items.isEmpty,
              empty: EmptyState(
                compact: true,
                title: l10n.financeNoSpending,
                body: l10n.financeNoSpendingBody,
                icon: Icons.pie_chart_outline_rounded,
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
                      color: AppColors
                          .chartSeries[i % AppColors.chartSeries.length],
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: Space.md),
          const FinanceFlowSection(),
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

class _CashFlowBody extends StatelessWidget {
  const _CashFlowBody({required this.report});

  final CashFlowReport report;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.colors;
    final t = context.type;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final rangeLabel = report.startDate != null && report.endDate != null
        ? l10n.financeDateRange(
            formatAppDate(report.startDate!, locale),
            formatAppDate(report.endDate!, locale),
          )
        : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: Space.xl,
          runSpacing: Space.md,
          children: [
            FinanceMetric(
                label: l10n.financeTotalIncome,
                value: report.totalIncome,
                currency: report.currencyCode),
            FinanceMetric(
                label: l10n.financeTotalExpenses,
                value: report.totalExpenses,
                currency: report.currencyCode),
            FinanceMetric(
              label: l10n.financeNetCashFlow,
              value: report.netCashFlow,
              currency: report.currencyCode,
              emphasis: true,
            ),
          ],
        ),
        if (rangeLabel != null) ...[
          const SizedBox(height: Space.xs),
          Text(rangeLabel, style: t.caption),
        ],
        const SizedBox(height: Space.md),
        for (var i = 0; i < report.points.length; i++) ...[
          if (i > 0) Divider(height: 1, color: c.divider),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: Space.sm),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(report.points[i].period, style: t.heading),
                const SizedBox(height: Space.xs),
                Wrap(
                  spacing: Space.lg,
                  runSpacing: Space.xs,
                  children: [
                    _StatLine(
                      label: l10n.financeIncome,
                      value: formatMoney(report.points[i].income,
                          report.points[i].currencyCode, locale,
                          unknown: l10n.financeUnknown),
                    ),
                    _StatLine(
                      label: l10n.financeExpenses,
                      value: formatMoney(report.points[i].expenses,
                          report.points[i].currencyCode, locale,
                          unknown: l10n.financeUnknown),
                    ),
                    _StatLine(
                      label: l10n.financeNet,
                      value: formatMoney(report.points[i].net,
                          report.points[i].currencyCode, locale,
                          unknown: l10n.financeUnknown),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _StatLine extends StatelessWidget {
  const _StatLine({required this.label, required this.value});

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
