import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/localization/generated/app_localizations.dart';
import '../../../core/design_system/components/async_region.dart';
import '../../../core/design_system/components/buttons.dart';
import '../../../core/design_system/components/surfaces.dart';
import '../../../core/design_system/tokens.dart';
import '../../../core/design_system/typography.dart';
import '../../boards/presentation/finance_phase2.dart';
import '../../phase3/presentation/phase3_sections.dart';
import '../domain/finance.dart';
import 'accounts_section.dart';
import 'budgets_section.dart';
import 'finance_controller.dart';
import 'finance_widgets.dart';
import 'reports_section.dart';
import 'transactions_section.dart';
import '../../../core/utils/jalali.dart';
import '../../../core/utils/money.dart';
import '../../relations/presentation/area_widgets.dart';
import '../../relations/presentation/relations_providers.dart';
import '../../../app/widgets/orbit_composer.dart';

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
      l10n.p2Envelopes,
      l10n.financeTabReports,
      l10n.p2Cashflow,
      l10n.p2Recurring,
      l10n.p3Envelopes,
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
              onPressed: () => showOrbitComposer(context, ref, initialKind: OrbitKind.expense),
            ),
          ],
        ),
        const SizedBox(height: Space.md),
        AreaFilterChips(
          selectedAreaId: ref.watch(financeAreaFilterProvider),
          onChanged: (areaId) =>
              ref.read(financeAreaFilterProvider.notifier).set(areaId),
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
            0 => _OverviewSection(
                onViewTransactions: () => setState(() => _tab = 2)),
            1 => const FinanceAccountsSection(),
            2 => const FinanceTransactionsSection(),
            3 => const FinanceBudgetsSection(),
            4 => const FinanceEnvelopesSection(),
            5 => const FinanceReportsSection(),
            6 => const SingleChildScrollView(child: FinanceChartsSection()),
            7 => const SingleChildScrollView(child: FinanceGapsSection()),
            _ => const EnvelopesPhase3Section(),
          },
        ),
      ],
    );
  }
}

class _SectionTab extends StatelessWidget {
  const _SectionTab(
      {required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.type;
    return Material(
      color: selected ? c.surfaceSelected : Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: Radii.allSm,
        side: BorderSide(color: selected ? c.accent : c.border),
      ),
      child: InkWell(
        borderRadius: Radii.allSm,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
              horizontal: Space.md, vertical: Space.sm),
          child: Text(label,
              style: t.bodySecondary.copyWith(color: selected ? c.textPrimary : c.textSecondary, fontWeight: selected ? FontWeight.w700 : FontWeight.w500)),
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
          const _MoneyRiver(),
          const SizedBox(height: Space.md),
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
                      l10n.financeAsOf(formatAppDate(report.asOf!, locale)),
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
            threadColor: c.thread,
            child: AsyncRegion<CashFlowReport>(
              value: cashFlow,
              loading: const SkeletonRows(rows: 2),
              onRetry: () => ref.invalidate(financeCashFlowProvider),
              builder: (report) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _IncomeExpenseBar(report: report),
                  const SizedBox(height: Space.lg),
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
                      color: AppColors
                          .chartSeries[i % AppColors.chartSeries.length],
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
              loading: const Padding(
                  padding: EdgeInsets.all(Space.lg),
                  child: SkeletonRows(rows: 4)),
              isEmpty: (items) => items.isEmpty,
              empty: EmptyState(
                compact: true,
                title: l10n.financeNoTransactions,
                body: l10n.financeNoTransactionsBody,
                icon: Icons.receipt_long_outlined,
              ),
              onRetry: () =>
                  ref.read(transactionsControllerProvider.notifier).refresh(),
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


/// Income (teal) vs expense (pomegranate) split bar with direct labels.
class _IncomeExpenseBar extends StatelessWidget {
  const _IncomeExpenseBar({required this.report});
  final CashFlowReport report;
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.colors;
    final t = context.type;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final income = double.tryParse(report.totalIncome ?? '') ?? 0;
    final expense = double.tryParse(report.totalExpenses ?? '') ?? 0;
    final total = income + expense;
    if (total <= 0) return const SizedBox.shrink();
    final pomegranate = c.jewelFor('#A63A50');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          borderRadius: Radii.allFull,
          child: SizedBox(
            height: 10,
            child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Expanded(flex: (income / total * 1000).round().clamp(1, 999), child: ColoredBox(color: c.accent)),
              Expanded(flex: (expense / total * 1000).round().clamp(1, 999), child: ColoredBox(color: pomegranate)),
            ]),
          ),
        ),
        const SizedBox(height: Space.sm),
        Wrap(spacing: Space.lg, children: [
          Text('${l10n.financeTotalIncome} · ${formatMoney(report.totalIncome, report.currencyCode, locale, unknown: l10n.financeUnknown)}',
              style: t.caption.copyWith(color: c.accentText, fontWeight: FontWeight.w700)),
          Text('${l10n.financeTotalExpenses} · ${formatMoney(report.totalExpenses, report.currencyCode, locale, unknown: l10n.financeUnknown)}',
              style: t.caption.copyWith(color: pomegranate, fontWeight: FontWeight.w700)),
        ]),
      ],
    );
  }
}


/// Money river: income flows in, expenses flow out, what remains is
/// the lake. One glance, direct labels, quick-add at both banks.
class _MoneyRiver extends ConsumerWidget {
  const _MoneyRiver();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final t = context.type;
    final fa = Localizations.localeOf(context).languageCode == 'fa';
    final locale = Localizations.localeOf(context).toLanguageTag();
    final report = ref.watch(financeCashFlowProvider).value;
    final income = double.tryParse(report?.totalIncome ?? '') ?? 0;
    final expense = double.tryParse(report?.totalExpenses ?? '') ?? 0;
    final net = income - expense;
    final pomegranate = c.jewelFor('#A63A50');
    String money(double v) =>
        formatMoney(v.toStringAsFixed(0), report?.currencyCode ?? 'IRR', locale, unknown: '—');

    Widget node(String label, String value, Color color, IconData icon,
        VoidCallback? onTap) {
      return Expanded(
        child: InkWell(
          borderRadius: Radii.allMd,
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(Space.md),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.10),
              borderRadius: Radii.allMd,
              border: Border.all(color: color.withValues(alpha: 0.45)),
            ),
            child: Column(
              children: [
                Icon(icon, color: color, size: 20),
                const SizedBox(height: 4),
                Text(label, style: t.caption.copyWith(color: color, fontWeight: FontWeight.w700)),
                Text(value,
                    style: t.numeric.copyWith(fontSize: 15),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis),
                if (onTap != null)
                  Text(fa ? '+ ثبت' : '+ add',
                      style: t.caption.copyWith(color: color)),
              ],
            ),
          ),
        ),
      );
    }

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
          Text(fa ? 'رود پول این ماه' : 'This month\'s money river',
              style: t.sectionTitle),
          const SizedBox(height: Space.md),
          Row(
            children: [
              node(fa ? 'ورودی' : 'In', money(income), c.accent,
                  Icons.arrow_downward_rounded,
                  () => showOrbitComposer(context, ref,
                      initialKind: OrbitKind.income)),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Icon(
                    fa ? Icons.arrow_back_rounded : Icons.arrow_forward_rounded,
                    color: c.thread),
              ),
              node(fa ? 'مانده' : 'Kept', money(net), c.thread,
                  Icons.waves_rounded, null),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Icon(
                    fa ? Icons.arrow_back_rounded : Icons.arrow_forward_rounded,
                    color: c.thread),
              ),
              node(fa ? 'خروجی' : 'Out', money(expense), pomegranate,
                  Icons.arrow_upward_rounded,
                  () => showOrbitComposer(context, ref,
                      initialKind: OrbitKind.expense)),
            ],
          ),
        ],
      ),
    );
  }
}
