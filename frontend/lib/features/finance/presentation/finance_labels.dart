import '../../../app/localization/generated/app_localizations.dart';
import '../../../core/design_system/components/surfaces.dart';
import '../domain/finance.dart';

String financeAccountTypeLabel(
        AppLocalizations l10n, FinanceAccountType type) =>
    switch (type) {
      FinanceAccountType.checking => l10n.financeAccountTypeChecking,
      FinanceAccountType.savings => l10n.financeAccountTypeSavings,
      FinanceAccountType.creditCard => l10n.financeAccountTypeCreditCard,
      FinanceAccountType.investment => l10n.financeAccountTypeInvestment,
      FinanceAccountType.loan => l10n.financeAccountTypeLoan,
      FinanceAccountType.cash => l10n.financeAccountTypeCash,
      FinanceAccountType.crypto => l10n.financeAccountTypeCrypto,
      FinanceAccountType.other => l10n.financeAccountTypeOther,
    };

String financeTransactionTypeLabel(
        AppLocalizations l10n, FinanceTransactionType type) =>
    switch (type) {
      FinanceTransactionType.income => l10n.financeTypeIncome,
      FinanceTransactionType.expense => l10n.financeTypeExpense,
      FinanceTransactionType.transfer => l10n.financeTypeTransfer,
      FinanceTransactionType.unknown => l10n.financeTypeOther,
    };

BadgeTone financeTransactionTone(FinanceTransactionType type) => switch (type) {
      FinanceTransactionType.income => BadgeTone.success,
      FinanceTransactionType.expense => BadgeTone.warning,
      FinanceTransactionType.transfer => BadgeTone.info,
      FinanceTransactionType.unknown => BadgeTone.neutral,
    };

String financeBudgetPeriodLabel(
        AppLocalizations l10n, FinanceBudgetPeriod period) =>
    switch (period) {
      FinanceBudgetPeriod.weekly => l10n.financeBudgetPeriodWeekly,
      FinanceBudgetPeriod.monthly => l10n.financeBudgetPeriodMonthly,
      FinanceBudgetPeriod.quarterly => l10n.financeBudgetPeriodQuarterly,
      FinanceBudgetPeriod.yearly => l10n.financeBudgetPeriodYearly,
      FinanceBudgetPeriod.custom => l10n.financeBudgetPeriodCustom,
      FinanceBudgetPeriod.unknown => l10n.financeUnknown,
    };
