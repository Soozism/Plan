import 'package:material_ui/material_ui.dart';

import '../../../app/localization/generated/app_localizations.dart';
import '../../../core/design_system/components/surfaces.dart';
import '../../../core/design_system/tokens.dart';
import '../../../core/design_system/typography.dart';
import '../domain/finance.dart';
import 'finance_labels.dart';
import '../../../core/utils/jalali.dart';
import '../../../core/utils/money.dart';

/// One backend-returned amount with its currency code beside it.
class FinanceMetric extends StatelessWidget {
  const FinanceMetric({
    super.key,
    required this.label,
    required this.value,
    required this.currency,
    this.emphasis = false,
  });

  final String label;
  final String? value;
  final String currency;
  final bool emphasis;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.colors;
    final t = context.type;
    final locale = Localizations.localeOf(context).toLanguageTag();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, style: t.caption),
        const SizedBox(height: 2),
        Text(
          formatMoneyAmount(value, currency, locale) ?? l10n.financeUnknown,
          style: (emphasis ? t.numericLarge : t.heading)
              .copyWith(color: c.textPrimary),
        ),
        Text(currencyLabel(currency, locale),
            style: t.caption.copyWith(color: c.textSecondary)),
      ],
    );
  }
}

/// Horizontal bar driven only by a backend-provided percentage.
class FinancePercentBar extends StatelessWidget {
  const FinancePercentBar({super.key, required this.percentage, this.tone});

  final String? percentage;
  final Color? tone;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final factor = percentageBarFactor(percentage);
    return Container(
      height: 6,
      decoration:
          BoxDecoration(color: c.surfaceSunken, borderRadius: Radii.allFull),
      clipBehavior: Clip.antiAlias,
      child: factor == null || factor <= 0
          ? null
          : FractionallySizedBox(
              widthFactor: factor,
              alignment: AlignmentDirectional.centerStart,
              child: Container(color: tone ?? c.accent),
            ),
    );
  }
}

class FinanceSpendingRow extends StatelessWidget {
  const FinanceSpendingRow({super.key, required this.item, this.color});

  final SpendingByCategoryItem item;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.colors;
    final t = context.type;
    final locale = Localizations.localeOf(context).toLanguageTag();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Space.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(item.categoryName,
                    style: t.body,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis),
              ),
              const SizedBox(width: Space.sm),
              Text(
                formatMoney(item.amount, item.currencyCode, locale,
                    unknown: l10n.financeUnknown),
                style: t.body.copyWith(fontWeight: FontWeight.w600),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Row(
            children: [
              Text(
                l10n.financePercentValue(
                    item.percentage ?? l10n.financeUnknown),
                style: t.caption.copyWith(color: c.textSecondary),
              ),
              if (item.transactionCount > 0) ...[
                const Spacer(),
                Text(l10n.financeTransactionCount(item.transactionCount),
                    style: t.caption),
              ],
            ],
          ),
          const SizedBox(height: Space.xs),
          FinancePercentBar(percentage: item.percentage, tone: color),
        ],
      ),
    );
  }
}

/// Transaction row shared by Overview and Transactions.
class FinanceTransactionTile extends StatelessWidget {
  const FinanceTransactionTile({
    super.key,
    required this.transaction,
    this.onDelete,
    this.onToggleReconciled,
  });

  final FinanceTransaction transaction;
  final VoidCallback? onDelete;
  final VoidCallback? onToggleReconciled;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.colors;
    final t = context.type;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final tx = transaction;
    final title = tx.description.isNotEmpty
        ? tx.description
        : (tx.categoryName ??
            financeTransactionTypeLabel(l10n, tx.transactionType));
    final hasMenu = onDelete != null || onToggleReconciled != null;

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
                Text(title,
                    style: t.heading,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis),
                const SizedBox(height: Space.xs),
                Wrap(
                  spacing: Space.xs,
                  runSpacing: Space.xs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    AppBadge(
                      label:
                          financeTransactionTypeLabel(l10n, tx.transactionType),
                      tone: financeTransactionTone(tx.transactionType),
                    ),
                    AppBadge(
                      label: tx.isReconciled
                          ? l10n.financeReconciled
                          : l10n.financeUnreconciled,
                      tone: tx.isReconciled
                          ? BadgeTone.success
                          : BadgeTone.neutral,
                      dot: tx.isReconciled,
                    ),
                    if (tx.date != null)
                      Text(formatAppDate(tx.date!, locale), style: t.caption),
                    if (tx.accountName != null)
                      Text(tx.accountName!, style: t.caption),
                    if (tx.categoryName != null && tx.description.isNotEmpty)
                      Text(tx.categoryName!, style: t.caption),
                    if (tx.payeeName != null)
                      Text(tx.payeeName!, style: t.caption),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: Space.sm),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                formatMoney(tx.amount, tx.currencyCode, locale,
                    unknown: l10n.financeUnknown),
                style: t.heading.copyWith(color: c.textPrimary),
              ),
              if (hasMenu)
                PopupMenuButton<String>(
                  tooltip: l10n.financeActions,
                  color: c.surfaceRaised,
                  surfaceTintColor: Colors.transparent,
                  position: PopupMenuPosition.under,
                  padding: EdgeInsets.zero,
                  icon: Icon(Icons.more_horiz_rounded,
                      size: 18, color: c.textTertiary),
                  onSelected: (v) {
                    if (v == 'reconcile') onToggleReconciled?.call();
                    if (v == 'delete') onDelete?.call();
                  },
                  itemBuilder: (ctx) => [
                    if (onToggleReconciled != null)
                      _menuItem(
                        ctx,
                        'reconcile',
                        tx.isReconciled
                            ? Icons.undo_rounded
                            : Icons.check_circle_outline_rounded,
                        tx.isReconciled
                            ? l10n.financeUnreconcileAction
                            : l10n.financeReconcileAction,
                      ),
                    if (onDelete != null)
                      _menuItem(ctx, 'delete', Icons.delete_outline_rounded,
                          l10n.delete,
                          danger: true),
                  ],
                ),
            ],
          ),
        ],
      ),
    );
  }
}

PopupMenuItem<String> _menuItem(
  BuildContext context,
  String value,
  IconData icon,
  String label, {
  bool danger = false,
}) {
  final c = context.colors;
  return PopupMenuItem(
    value: value,
    height: 36,
    child: Row(
      children: [
        Icon(icon, size: 15, color: danger ? c.error : c.textSecondary),
        const SizedBox(width: Space.sm),
        Text(label,
            style: context.type.body.copyWith(color: danger ? c.error : null)),
      ],
    ),
  );
}
