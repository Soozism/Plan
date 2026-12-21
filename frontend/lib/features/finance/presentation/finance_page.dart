import 'package:intl/intl.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/localization/generated/app_localizations.dart';
import '../../../core/design_system/components/async_region.dart';
import '../../../core/design_system/components/buttons.dart';
import '../../../core/design_system/components/surfaces.dart';
import '../../../core/design_system/tokens.dart';
import '../../../core/design_system/typography.dart';
import '../domain/finance.dart';
import 'accounts_section.dart';
import 'budgets_section.dart';
import 'finance_controller.dart';
import 'finance_widgets.dart';
import 'reports_section.dart';
import 'transactions_section.dart';

class FinancePage extends ConsumerStatefulWidget {
  const FinancePage({super.key});

  @override
  ConsumerState<FinancePage> createState() => _FinancePageState();
}

class _FinancePageState extends ConsumerState<FinancePage> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tabs = [
      l10n.financeTabOverview,
      l10n.financeTabAccounts,
      l10n.financeTabTransactions,
      l10n.financeTabBudgets,
      l10n.financeTabReports,
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PageHeader(
          title: l10n.navFinance,
          subtitle: l10n.financeSubtitle,
          actions: [
            AppButton(
              label: l10n.financeAddTransaction,
              icon: Icons.add_rounded,
              onPressed: () => showTransactionEditor(context, ref),
            ),
          ],
        ),
        const SizedBox(height: Space.md),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (var i = 0; i < tabs.length; i++) ...[
                if (i > 0) const SizedBox(width: Space.xs),
                _SectionTab(
                  label: tabs[i],
                  selected: _tab == i,
                  onTap: () => setState(() => _tab = i),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: Space.md),
        Expanded(
          child: switch (_tab) {
            0 => _OverviewSection(onViewTransactions: () => setState(() => _tab = 2)),
            1 => const FinanceAccountsSection(),
            2 => const FinanceTransactionsSection(),
            3 => const FinanceBudgetsSection(),
            _ => const FinanceReportsSection(),
          },
        ),
      ],
    );
  }
}

class _SectionTab extends StatelessWidget {
  const _SectionTab({required this.label, required this.selected, required this.onTap});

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

class _OverviewSection extends ConsumerWidget {
  const _OverviewSection({required this.onViewTransactions});

  final VoidCallback onViewTransactions;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final c = context.colors;
    final t = context.type;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final netWorth = ref.watch(financeNetWorthProvider);
    final cashFlow = ref.watch(financeCashFlowProvider);
    final spending = ref.watch(financeSpendingProvider);
    final recent = ref.watch(transactionsControllerProvider);

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppPanel(
            title: l10n.financeNetWorthTitle,
            child: AsyncRegion<NetWorthReport>(
              value: netWorth,
              loading: const SkeletonRows(rows: 2),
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
                      l10n.financeAsOf(DateFormat.yMMMd(locale).format(report.asOf!)),
                      style: t.caption,
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: Space.md),
          AppPanel(
            title: l10n.financeCashFlowSummary,
            child: AsyncRegion<CashFlowReport>(
              value: cashFlow,
              loading: const SkeletonRows(rows: 2),
              onRetry: () => ref.invalidate(financeCashFlowProvider),
              builder: (report) => Wrap(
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
            ),
          ),
          const SizedBox(height: Space.md),
          AppPanel(
            title: l10n.financeSpendingByCategory,
            child: AsyncRegion<SpendingByCategoryReport>(
              value: spending,
              loading: const SkeletonRows(rows: 3),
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
                  for (var i = 0; i < report.items.length && i < 6; i++)
                    FinanceSpendingRow(
                      item: report.items[i],
                      color: AppColors.chartSeries[i % AppColors.chartSeries.length],
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: Space.md),
          AppPanel(
            title: l10n.financeRecentTransactions,
            flush: true,
            actions: [
              AppButton(
                label: l10n.financeViewAll,
                variant: AppButtonVariant.ghost,
                onPressed: onViewTransactions,
              ),
            ],
            child: AsyncRegion<List<FinanceTransaction>>(
              value: recent,
              loading: const Padding(padding: EdgeInsets.all(Space.lg), child: SkeletonRows(rows: 4)),
              isEmpty: (items) => items.isEmpty,
              empty: EmptyState(
                compact: true,
                title: l10n.financeNoTransactions,
                body: l10n.financeNoTransactionsBody,
                icon: Icons.receipt_long_outlined,
              ),
              onRetry: () => ref.read(transactionsControllerProvider.notifier).refresh(),
              builder: (items) => Column(
                children: [
                  for (var i = 0; i < items.length && i < 5; i++) ...[
                    if (i > 0) Divider(height: 1, color: c.divider),
                    FinanceTransactionTile(transaction: items[i]),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: Space.xxl),
        ],
      ),
    );
  }
}
