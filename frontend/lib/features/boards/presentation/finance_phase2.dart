/// Finance phase 2: real fl_chart charts (22) with legacy-report
/// fallback, envelope board entry, and the recurring / payee /
/// journal / reconciliation UI gaps (55).
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/localization/generated/app_localizations.dart';
import '../../../core/design_system/components/async_region.dart';
import '../../../core/design_system/components/buttons.dart';
import '../../../core/design_system/components/fields.dart';
import '../../../core/design_system/components/surfaces.dart';
import '../../../core/design_system/tokens.dart';
import '../../../core/design_system/typography.dart';
import '../../../core/utils/jalali.dart';
import '../../../core/utils/money.dart';
import '../../finance/domain/finance.dart';
import '../../finance/presentation/finance_controller.dart';
import '../data/boards_repository.dart';
import '../domain/boards.dart';
import 'board_widgets.dart';
import 'module_boards.dart';

/// Cashflow / spend-by-category / spend-by-project / net-worth charts.
/// Series endpoints are primary; cashflow + category fall back to the
/// existing reports so charts render before the backend ships them.
class FinanceChartsSection extends ConsumerWidget {
  const FinanceChartsSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        AppPanel(
          title: l10n.p2Cashflow,
          child: _SeriesChart(
            kind: 'cashflow',
            fallback: () {
              final legacy = ref.watch(financeCashFlowProvider);
              return legacy.when(
                data: (report) => SeriesLineChart(
                  showIncomeExpenses: true,
                  points: [
                    for (final p in report.points)
                      SeriesPoint(
                        label: p.period,
                        date: DateTime.tryParse(p.period),
                        income: double.tryParse(p.income ?? ''),
                        expenses: double.tryParse(p.expenses ?? ''),
                        net: double.tryParse(p.net ?? ''),
                        value: double.tryParse(p.net ?? '') ?? 0,
                      ),
                  ],
                ),
                loading: () => const SkeletonRows(rows: 4),
                error: (_, __) =>
                    Text(l10n.p2NoChartData, style: context.type.caption),
              );
            },
            builder: (points) =>
                SeriesLineChart(points: points, showIncomeExpenses: true),
          ),
        ),
        const SizedBox(height: Space.md),
        LayoutBuilder(
          builder: (context, constraints) {
            final panels = [
              AppPanel(
                title: l10n.p2SpendCategory,
                child: _SeriesChart(
                  kind: 'spend_category',
                  fallback: () {
                    final legacy = ref.watch(financeSpendingProvider);
                    return legacy.when(
                      data: (report) => CategoryBarChart(
                        points: [
                          for (final item in report.items)
                            SeriesPoint(
                              label: item.categoryName,
                              value: double.tryParse(item.amount ?? '') ?? 0,
                            ),
                        ],
                      ),
                      loading: () => const SkeletonRows(rows: 4),
                      error: (_, __) =>
                          Text(l10n.p2NoChartData, style: context.type.caption),
                    );
                  },
                  builder: (points) => CategoryBarChart(points: points),
                ),
              ),
              AppPanel(
                title: l10n.p2SpendProject,
                child: _SeriesChart(
                  kind: 'spend_project',
                  builder: (points) => CategoryBarChart(points: points),
                ),
              ),
            ];
            if (constraints.maxWidth < 900) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  panels[0],
                  const SizedBox(height: Space.md),
                  panels[1],
                ],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: panels[0]),
                const SizedBox(width: Space.md),
                Expanded(child: panels[1]),
              ],
            );
          },
        ),
        const SizedBox(height: Space.md),
        AppPanel(
          title: l10n.p2NetWorthTrend,
          child: _SeriesChart(
            kind: 'net_worth',
            builder: (points) => SeriesLineChart(points: points),
          ),
        ),
      ],
    );
  }
}

class _SeriesChart extends ConsumerWidget {
  const _SeriesChart({
    required this.kind,
    required this.builder,
    this.fallback,
  });

  final String kind;
  final Widget Function(List<SeriesPoint> points) builder;
  final Widget Function()? fallback;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final series = ref.watch(financeSeriesProvider(kind));
    return series.when(
      data: (points) =>
          points.isEmpty && fallback != null ? fallback!() : builder(points),
      loading: () => const SkeletonRows(rows: 4),
      error: (_, __) => fallback != null ? fallback!() : builder(const []),
    );
  }
}

/// Envelopes board + charts, for the finance Budgets/Reports tabs.
class FinanceEnvelopesSection extends StatelessWidget {
  const FinanceEnvelopesSection({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.p2Envelopes, style: context.type.sectionTitle),
        const SizedBox(height: Space.md),
        const Expanded(child: FinanceEnvelopesBoard()),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Recurring / payees / journal / reconciliation (55)
// ---------------------------------------------------------------------------

class FinanceGapsSection extends ConsumerStatefulWidget {
  const FinanceGapsSection({super.key});

  @override
  ConsumerState<FinanceGapsSection> createState() => _FinanceGapsSectionState();
}

class _FinanceGapsSectionState extends ConsumerState<FinanceGapsSection> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tabs = [
      l10n.p2Recurring,
      l10n.p2Payees,
      l10n.p2Journal,
      l10n.p2Reconciliation,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Wrap(
          spacing: Space.xs,
          children: [
            for (var i = 0; i < tabs.length; i++)
              ChoiceChip(
                label: Text(tabs[i]),
                selected: _tab == i,
                onSelected: (_) => setState(() => _tab = i),
                              ),
          ],
        ),
        const SizedBox(height: Space.md),
        switch (_tab) {
          0 => const _RecurringList(),
          1 => const _PayeeList(),
          2 => const _JournalList(),
          _ => const _ReconciliationList(),
        },
      ],
    );
  }
}

String _money(BuildContext context, String? amount, String? currency) {
  final locale = Localizations.localeOf(context).toLanguageTag();
  return formatMoney(amount, currency, locale, unknown: '—');
}

class _RecurringList extends ConsumerWidget {
  const _RecurringList();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final t = context.type;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final recurring = ref.watch(recurringProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Align(
          alignment: AlignmentDirectional.centerEnd,
          child: AppButton(
            label: l10n.p2AddRecurring,
            variant: AppButtonVariant.secondary,
            icon: Icons.add_rounded,
            onPressed: () => _addDialog(context, ref),
          ),
        ),
        const SizedBox(height: Space.sm),
        AsyncRegion<List<RecurringTransaction>>(
          value: recurring,
          loading: const SkeletonRows(rows: 3),
          isEmpty: (items) => items.isEmpty,
          empty: EmptyState(
            compact: true,
            title: l10n.p2Recurring,
            body: l10n.p2NoChartData,
            icon: Icons.repeat_rounded,
          ),
          onRetry: () => ref.invalidate(recurringProvider),
          builder: (items) => Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final item in items)
                Material(
                    color: Colors.transparent,
                    child: ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.repeat_rounded, size: 18),
                      title: Text(item.name, style: t.body),
                      subtitle: Text(
                        [
                          item.frequency,
                          if (item.nextDue != null)
                            '${l10n.p2NextDue}: ${formatAppDate(item.nextDue!, locale)}',
                          if (item.missedPeriods > 0)
                            '${formatAppCount(item.missedPeriods, locale)} ${l10n.p2MissedPeriods}',
                        ].join(' · '),
                        style: t.caption,
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(_money(context, item.amount, item.currencyCode),
                              style: t.numeric),
                          if (item.missedPeriods > 0)
                            AppButton(
                              label: l10n.p2CatchUp,
                              variant: AppButtonVariant.ghost,
                              onPressed: () async {
                                final res = await ref
                                    .read(boardsRepositoryProvider)
                                    .catchUpRecurring(item.id);
                                if (res.isSuccess) {
                                  ref.invalidate(recurringProvider);
                                  ref.invalidate(
                                      transactionsControllerProvider);
                                }
                              },
                            ),
                          IconButton(
                            icon: const Icon(Icons.delete_outline_rounded,
                                size: 17),
                            tooltip: l10n.p2DeleteView,
                            onPressed: () async {
                              await ref
                                  .read(boardsRepositoryProvider)
                                  .deleteRecurring(item.id);
                              ref.invalidate(recurringProvider);
                            },
                          ),
                        ],
                      ),
                    )),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _addDialog(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final name = TextEditingController();
    final amount = TextEditingController();
    var frequency = 'monthly';
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          backgroundColor: ctx.colors.surface,
          surfaceTintColor: Colors.transparent,
          shape: const RoundedRectangleBorder(borderRadius: Radii.allLg),
          title: Text(l10n.p2AddRecurring, style: ctx.type.sectionTitle),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppTextField(label: l10n.p2ViewName, controller: name),
              const SizedBox(height: Space.md),
              AppTextField(
                label: '${l10n.p2MoneyBudget} (IRR)',
                controller: amount,
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: Space.md),
              Wrap(
                spacing: Space.xs,
                children: [
                  for (final f in ['weekly', 'monthly', 'yearly'])
                    ChoiceChip(
                      label: Text(f),
                      selected: frequency == f,
                      onSelected: (_) => setLocal(() => frequency = f),
                    ),
                ],
              ),
            ],
          ),
          actions: [
            AppButton(
              label: l10n.cancel,
              variant: AppButtonVariant.ghost,
              onPressed: () => Navigator.of(ctx).pop(false),
            ),
            AppButton(
              label: l10n.save,
              onPressed: () => Navigator.of(ctx).pop(true),
            ),
          ],
        ),
      ),
    );
    if (ok != true || name.text.trim().isEmpty) return;
    final res = await ref.read(boardsRepositoryProvider).createRecurring({
      'name': name.text.trim(),
      'amount': amount.text.trim(),
      'currency_code': defaultCurrencyCode,
      'frequency': frequency,
    });
    if (res.isSuccess) ref.invalidate(recurringProvider);
  }
}

class _PayeeList extends ConsumerWidget {
  const _PayeeList();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final t = context.type;
    final payees = ref.watch(financePayeesProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Align(
          alignment: AlignmentDirectional.centerEnd,
          child: AppButton(
            label: l10n.p2AddPayee,
            variant: AppButtonVariant.secondary,
            icon: Icons.add_rounded,
            onPressed: () async {
              final controller = TextEditingController();
              final name = await showDialog<String>(
                context: context,
                builder: (ctx) => AlertDialog(
                  backgroundColor: ctx.colors.surface,
                  surfaceTintColor: Colors.transparent,
                  shape:
                      const RoundedRectangleBorder(borderRadius: Radii.allLg),
                  title: Text(l10n.p2AddPayee, style: ctx.type.sectionTitle),
                  content: AppTextField(
                      label: l10n.p2ViewName, controller: controller),
                  actions: [
                    AppButton(
                      label: l10n.cancel,
                      variant: AppButtonVariant.ghost,
                      onPressed: () => Navigator.of(ctx).pop(),
                    ),
                    AppButton(
                      label: l10n.save,
                      onPressed: () =>
                          Navigator.of(ctx).pop(controller.text.trim()),
                    ),
                  ],
                ),
              );
              if (name == null || name.isEmpty) return;
              final res =
                  await ref.read(boardsRepositoryProvider).createPayee(name);
              if (res.isSuccess) ref.invalidate(financePayeesProvider);
            },
          ),
        ),
        const SizedBox(height: Space.sm),
        AsyncRegion<List<FinancePayee>>(
          value: payees,
          loading: const SkeletonRows(rows: 3),
          isEmpty: (items) => items.isEmpty,
          empty: EmptyState(
            compact: true,
            title: l10n.p2Payees,
            body: l10n.p2NoChartData,
            icon: Icons.person_outline_rounded,
          ),
          onRetry: () => ref.invalidate(financePayeesProvider),
          builder: (items) => Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final payee in items)
                Material(
                    color: Colors.transparent,
                    child: ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading:
                          AppAvatar(name: payee.name, id: payee.id, size: 28),
                      title: Text(payee.name, style: t.body),
                      subtitle: payee.contactId == null
                          ? null
                          : Text(l10n.navPeople, style: t.caption),
                      trailing: IconButton(
                        icon:
                            const Icon(Icons.delete_outline_rounded, size: 17),
                        tooltip: l10n.p2DeleteView,
                        onPressed: () async {
                          await ref
                              .read(boardsRepositoryProvider)
                              .deletePayee(payee.id);
                          ref.invalidate(financePayeesProvider);
                        },
                      ),
                    )),
            ],
          ),
        ),
      ],
    );
  }
}

class _JournalList extends ConsumerWidget {
  const _JournalList();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final t = context.type;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final journal = ref.watch(journalProvider);
    return AsyncRegion<List<JournalEntry>>(
      value: journal,
      loading: const SkeletonRows(rows: 3),
      isEmpty: (items) => items.isEmpty,
      empty: EmptyState(
        compact: true,
        title: l10n.p2Journal,
        body: l10n.p2NoChartData,
        icon: Icons.book_outlined,
      ),
      onRetry: () => ref.invalidate(journalProvider),
      builder: (items) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final entry in items)
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              title: Text(
                entry.description.isEmpty ? l10n.p2Journal : entry.description,
                style: t.body,
              ),
              subtitle: entry.date == null
                  ? null
                  : Text(formatAppDate(entry.date!, locale), style: t.caption),
              trailing: AppBadge(
                label: entry.isBalanced ? '✓' : '≠',
                tone: entry.isBalanced ? BadgeTone.success : BadgeTone.error,
              ),
              children: [
                for (final line in entry.lines)
                  Material(
                      color: Colors.transparent,
                      child: ListTile(
                        dense: true,
                        contentPadding:
                            const EdgeInsetsDirectional.only(start: 24),
                        title: Text(line.accountName, style: t.bodySecondary),
                        trailing: Text(
                          line.debit != null
                              ? _money(context, line.debit, line.currencyCode)
                              : '(${_money(context, line.credit, line.currencyCode)})',
                          style: t.numeric,
                        ),
                      )),
              ],
            ),
        ],
      ),
    );
  }
}

class _ReconciliationList extends ConsumerWidget {
  const _ReconciliationList();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final t = context.type;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final items = ref.watch(reconciliationsProvider);
    final accounts = ref.watch(financeAccountsProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Align(
          alignment: AlignmentDirectional.centerEnd,
          child: AppButton(
            label: l10n.p2StartReconciliation,
            variant: AppButtonVariant.secondary,
            icon: Icons.fact_check_outlined,
            onPressed: () => _startDialog(context, ref, accounts.value ?? []),
          ),
        ),
        const SizedBox(height: Space.sm),
        AsyncRegion<List<Reconciliation>>(
          value: items,
          loading: const SkeletonRows(rows: 3),
          isEmpty: (list) => list.isEmpty,
          empty: EmptyState(
            compact: true,
            title: l10n.p2Reconciliation,
            body: l10n.p2NoChartData,
            icon: Icons.fact_check_outlined,
          ),
          onRetry: () => ref.invalidate(reconciliationsProvider),
          builder: (list) => Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final rec in list)
                Material(
                    color: Colors.transparent,
                    child: ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.fact_check_outlined, size: 18),
                      title: Text(
                        rec.accountName.isEmpty
                            ? l10n.p2Reconciliation
                            : rec.accountName,
                        style: t.body,
                      ),
                      subtitle: Text(
                        [
                          if (rec.statementDate != null)
                            formatAppDate(rec.statementDate!, locale),
                          '${l10n.p2StatementBalance}: ${_money(context, rec.statementBalance, rec.currencyCode)}',
                          '${l10n.p2Difference}: ${_money(context, rec.difference, rec.currencyCode)}',
                        ].join(' · '),
                        style: t.caption,
                      ),
                      trailing: AppBadge(
                        label: rec.status,
                        tone: rec.status == 'completed'
                            ? BadgeTone.success
                            : BadgeTone.warning,
                      ),
                    )),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _startDialog(
    BuildContext context,
    WidgetRef ref,
    List<FinanceAccount> accounts,
  ) async {
    final l10n = AppLocalizations.of(context);
    final balance = TextEditingController();
    String? accountId = accounts.isEmpty ? null : accounts.first.id;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          backgroundColor: ctx.colors.surface,
          surfaceTintColor: Colors.transparent,
          shape: const RoundedRectangleBorder(borderRadius: Radii.allLg),
          title: Text(l10n.p2StartReconciliation, style: ctx.type.sectionTitle),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (accounts.isNotEmpty)
                DropdownButtonFormField<String>(
                  initialValue: accountId,
                  decoration: const InputDecoration(labelText: 'Account'),
                  items: [
                    for (final account in accounts)
                      DropdownMenuItem(
                          value: account.id, child: Text(account.name)),
                  ],
                  onChanged: (v) => setLocal(() => accountId = v),
                ),
              const SizedBox(height: Space.md),
              AppTextField(
                label: '${l10n.p2StatementBalance} (IRR)',
                controller: balance,
                keyboardType: TextInputType.number,
              ),
            ],
          ),
          actions: [
            AppButton(
              label: l10n.cancel,
              variant: AppButtonVariant.ghost,
              onPressed: () => Navigator.of(ctx).pop(false),
            ),
            AppButton(
              label: l10n.save,
              onPressed: () => Navigator.of(ctx).pop(true),
            ),
          ],
        ),
      ),
    );
    if (ok != true) return;
    final res = await ref.read(boardsRepositoryProvider).createReconciliation({
      if (accountId != null) 'account_id': accountId,
      'statement_balance': balance.text.trim(),
      'currency_code': defaultCurrencyCode,
    });
    if (res.isSuccess) ref.invalidate(reconciliationsProvider);
  }
}
