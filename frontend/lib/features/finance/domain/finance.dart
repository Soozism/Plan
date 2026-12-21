import '../../../core/utils/parsing.dart';

/// Amounts arrive from DRF as decimal strings. They stay strings: the UI never
/// parses money into `double` for arithmetic, conversion or comparison.
String? parseAmountString(dynamic value) {
  if (value == null) return null;
  if (value is String) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
  final raw = value.toString().trim();
  return raw.isEmpty ? null : raw;
}

/// Bar width from a backend-provided percentage. Layout only — never money.
double? percentageBarFactor(dynamic percentage) {
  final parsed = double.tryParse(percentage?.toString() ?? '');
  if (parsed == null) return null;
  return (parsed / 100).clamp(0.0, 1.0).toDouble();
}

enum FinanceAccountType {
  checking('checking'),
  savings('savings'),
  creditCard('credit_card'),
  investment('investment'),
  loan('loan'),
  cash('cash'),
  crypto('crypto'),
  other('other');

  const FinanceAccountType(this.wire);
  final String wire;

  static FinanceAccountType fromWire(String? value) =>
      FinanceAccountType.values.firstWhere((e) => e.wire == value, orElse: () => FinanceAccountType.other);
}

enum FinanceTransactionType {
  income('income'),
  expense('expense'),
  transfer('transfer'),
  unknown('');

  const FinanceTransactionType(this.wire);
  final String wire;

  static FinanceTransactionType fromWire(String? value) =>
      FinanceTransactionType.values.firstWhere((e) => e.wire == value, orElse: () => FinanceTransactionType.unknown);

  bool get isKnown => this != FinanceTransactionType.unknown;
}

enum FinanceBudgetPeriod {
  weekly('weekly'),
  monthly('monthly'),
  quarterly('quarterly'),
  yearly('yearly'),
  custom('custom'),
  unknown('');

  const FinanceBudgetPeriod(this.wire);
  final String wire;

  static FinanceBudgetPeriod fromWire(String? value) =>
      FinanceBudgetPeriod.values.firstWhere((e) => e.wire == value, orElse: () => FinanceBudgetPeriod.unknown);
}

class FinanceAccount {
  const FinanceAccount({
    required this.id,
    this.ownerId,
    this.name = '',
    this.accountType = FinanceAccountType.other,
    this.currencyCode = 'USD',
    this.currentBalance,
    this.functionalCurrencyCode = 'USD',
    this.functionalBalance,
    this.institution = '',
    this.accountNumber = '',
    this.description = '',
    this.isActive = true,
    this.isHidden = false,
    this.sortOrder = 0,
    this.lastSynced,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String? ownerId;
  final String name;
  final FinanceAccountType accountType;
  final String currencyCode;
  final String? currentBalance;
  final String functionalCurrencyCode;
  final String? functionalBalance;
  final String institution;
  final String accountNumber;
  final String description;
  final bool isActive;
  final bool isHidden;
  final int sortOrder;
  final DateTime? lastSynced;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  factory FinanceAccount.fromJson(Map<String, dynamic> json) => FinanceAccount(
        id: (json['id'] ?? '').toString(),
        ownerId: stringOrNull(json['owner_id']) ?? stringOrNull(json['owner']),
        name: (json['name'] ?? '').toString(),
        accountType: FinanceAccountType.fromWire(json['account_type'] as String?),
        currencyCode: (json['currency_code'] ?? 'USD').toString(),
        currentBalance: parseAmountString(json['current_balance']),
        functionalCurrencyCode: (json['functional_currency_code'] ?? 'USD').toString(),
        functionalBalance: parseAmountString(json['functional_balance']),
        institution: (json['institution'] ?? '').toString(),
        accountNumber: (json['account_number'] ?? '').toString(),
        description: (json['description'] ?? '').toString(),
        isActive: boolOr(json['is_active'], fallback: true),
        isHidden: boolOr(json['is_hidden']),
        sortOrder: intOrNull(json['sort_order']) ?? 0,
        lastSynced: parseApiDateTime(json['last_synced']),
        createdAt: parseApiDateTime(json['created_at']),
        updatedAt: parseApiDateTime(json['updated_at']),
      );
}

class FinanceTransaction {
  const FinanceTransaction({
    required this.id,
    this.ownerId,
    this.accountId,
    this.accountName,
    this.categoryId,
    this.categoryName,
    this.payeeId,
    this.payeeName,
    this.amount,
    this.currencyCode = 'USD',
    this.transactionType = FinanceTransactionType.unknown,
    this.date,
    this.description = '',
    this.notes = '',
    this.journalEntryId,
    this.isReconciled = false,
    this.reconciledAt,
    this.pairedTransactionId,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String? ownerId;
  final String? accountId;
  final String? accountName;
  final String? categoryId;
  final String? categoryName;
  final String? payeeId;
  final String? payeeName;
  final String? amount;
  final String currencyCode;
  final FinanceTransactionType transactionType;
  final DateTime? date;
  final String description;
  final String notes;
  final String? journalEntryId;
  final bool isReconciled;
  final DateTime? reconciledAt;
  final String? pairedTransactionId;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  factory FinanceTransaction.fromJson(Map<String, dynamic> json) => FinanceTransaction(
        id: (json['id'] ?? '').toString(),
        ownerId: stringOrNull(json['owner_id']) ?? stringOrNull(json['owner']),
        accountId: stringOrNull(json['account_id']) ?? stringOrNull(json['account']),
        accountName: stringOrNull(json['account_name']),
        categoryId: stringOrNull(json['category_id']),
        categoryName: stringOrNull(json['category_name']),
        payeeId: stringOrNull(json['payee_id']),
        payeeName: stringOrNull(json['payee_name']),
        amount: parseAmountString(json['amount']),
        currencyCode: (json['currency_code'] ?? 'USD').toString(),
        transactionType: FinanceTransactionType.fromWire(json['transaction_type'] as String?),
        date: parseApiDateTime(json['date']),
        description: (json['description'] ?? '').toString(),
        notes: (json['notes'] ?? '').toString(),
        journalEntryId: stringOrNull(json['journal_entry_id']),
        isReconciled: boolOr(json['is_reconciled']),
        reconciledAt: parseApiDateTime(json['reconciled_at']),
        pairedTransactionId: stringOrNull(json['paired_transaction_id']),
        createdAt: parseApiDateTime(json['created_at']),
        updatedAt: parseApiDateTime(json['updated_at']),
      );
}

class FinanceCategory {
  const FinanceCategory({
    required this.id,
    this.name = '',
    this.categoryType = FinanceTransactionType.unknown,
    this.color = '',
    this.icon = '',
    this.isActive = true,
  });

  final String id;
  final String name;
  final FinanceTransactionType categoryType;
  final String color;
  final String icon;
  final bool isActive;

  factory FinanceCategory.fromJson(Map<String, dynamic> json) => FinanceCategory(
        id: (json['id'] ?? '').toString(),
        name: (json['name'] ?? '').toString(),
        categoryType: FinanceTransactionType.fromWire(json['category_type'] as String?),
        color: (json['color'] ?? '').toString(),
        icon: (json['icon'] ?? '').toString(),
        isActive: boolOr(json['is_active'], fallback: true),
      );
}

class FinancePayee {
  const FinancePayee({required this.id, this.name = ''});

  final String id;
  final String name;

  factory FinancePayee.fromJson(Map<String, dynamic> json) => FinancePayee(
        id: (json['id'] ?? '').toString(),
        name: (json['name'] ?? '').toString(),
      );
}

class FinanceBudget {
  const FinanceBudget({
    required this.id,
    this.ownerId,
    this.name = '',
    this.categoryId,
    this.categoryName,
    this.amount,
    this.currencyCode = 'USD',
    this.period = FinanceBudgetPeriod.unknown,
    this.periodStart,
    this.periodEnd,
    this.isActive = true,
    this.rollover = false,
    this.alertThreshold,
    this.description = '',
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String? ownerId;
  final String name;
  final String? categoryId;
  final String? categoryName;
  final String? amount;
  final String currencyCode;
  final FinanceBudgetPeriod period;
  final DateTime? periodStart;
  final DateTime? periodEnd;
  final bool isActive;
  final bool rollover;
  final String? alertThreshold;
  final String description;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  factory FinanceBudget.fromJson(Map<String, dynamic> json) => FinanceBudget(
        id: (json['id'] ?? '').toString(),
        ownerId: stringOrNull(json['owner_id']) ?? stringOrNull(json['owner']),
        name: (json['name'] ?? '').toString(),
        categoryId: stringOrNull(json['category_id']),
        categoryName: stringOrNull(json['category_name']),
        amount: parseAmountString(json['amount']),
        currencyCode: (json['currency_code'] ?? 'USD').toString(),
        period: FinanceBudgetPeriod.fromWire(json['period'] as String?),
        periodStart: parseApiDateTime(json['period_start']),
        periodEnd: parseApiDateTime(json['period_end']),
        isActive: boolOr(json['is_active'], fallback: true),
        rollover: boolOr(json['rollover']),
        alertThreshold: parseAmountString(json['alert_threshold']),
        description: (json['description'] ?? '').toString(),
        createdAt: parseApiDateTime(json['created_at']),
        updatedAt: parseApiDateTime(json['updated_at']),
      );
}

/// Server-computed budget progress. Every value is shown as returned.
class BudgetPerformance {
  const BudgetPerformance({
    this.spent,
    this.remaining,
    this.percentageUsed,
    this.isOverBudget = false,
    this.isNearLimit = false,
  });

  final String? spent;
  final String? remaining;
  final String? percentageUsed;
  final bool isOverBudget;
  final bool isNearLimit;

  factory BudgetPerformance.fromJson(Map<String, dynamic> json) => BudgetPerformance(
        spent: parseAmountString(json['spent']),
        remaining: parseAmountString(json['remaining']),
        percentageUsed: parseAmountString(json['percentage_used']),
        isOverBudget: boolOr(json['is_over_budget']),
        isNearLimit: boolOr(json['is_near_limit']),
      );
}

/// `GET transactions/summary/`.
class TransactionSummary {
  const TransactionSummary({
    this.totalIncome,
    this.totalExpenses,
    this.netAmount,
    this.transactionCount = 0,
    this.periodStart,
    this.periodEnd,
    this.currencyCode = 'USD',
    this.isSurplus = false,
  });

  final String? totalIncome;
  final String? totalExpenses;
  final String? netAmount;
  final int transactionCount;
  final DateTime? periodStart;
  final DateTime? periodEnd;
  final String currencyCode;
  final bool isSurplus;

  factory TransactionSummary.fromJson(Map<String, dynamic> json) => TransactionSummary(
        totalIncome: parseAmountString(json['total_income']),
        totalExpenses: parseAmountString(json['total_expenses']),
        netAmount: parseAmountString(json['net_amount']),
        transactionCount: intOrNull(json['transaction_count']) ?? 0,
        periodStart: parseApiDateTime(json['period_start']),
        periodEnd: parseApiDateTime(json['period_end']),
        currencyCode: (json['currency_code'] ?? 'USD').toString(),
        isSurplus: boolOr(json['is_surplus']),
      );
}

class NetWorthReport {
  const NetWorthReport({
    this.totalAssets,
    this.totalLiabilities,
    this.netWorth,
    this.functionalCurrency = 'USD',
    this.asOf,
  });

  final String? totalAssets;
  final String? totalLiabilities;
  final String? netWorth;
  final String functionalCurrency;
  final DateTime? asOf;

  factory NetWorthReport.fromJson(Map<String, dynamic> json) => NetWorthReport(
        totalAssets: parseAmountString(json['total_assets']),
        totalLiabilities: parseAmountString(json['total_liabilities']),
        netWorth: parseAmountString(json['net_worth']),
        functionalCurrency: (json['functional_currency'] ?? 'USD').toString(),
        asOf: parseApiDateTime(json['as_of']),
      );
}

class CashFlowPoint {
  const CashFlowPoint({
    this.period = '',
    this.income,
    this.expenses,
    this.net,
    this.currencyCode = 'USD',
  });

  final String period;
  final String? income;
  final String? expenses;
  final String? net;
  final String currencyCode;

  factory CashFlowPoint.fromJson(Map<String, dynamic> json) => CashFlowPoint(
        period: (json['period'] ?? '').toString(),
        income: parseAmountString(json['income']),
        expenses: parseAmountString(json['expenses']),
        net: parseAmountString(json['net']),
        currencyCode: (json['currency_code'] ?? 'USD').toString(),
      );
}

class CashFlowReport {
  const CashFlowReport({
    this.startDate,
    this.endDate,
    this.groupBy = 'month',
    this.points = const [],
    this.totalIncome,
    this.totalExpenses,
    this.netCashFlow,
    this.currencyCode = 'USD',
  });

  final DateTime? startDate;
  final DateTime? endDate;
  final String groupBy;
  final List<CashFlowPoint> points;
  final String? totalIncome;
  final String? totalExpenses;
  final String? netCashFlow;
  final String currencyCode;

  factory CashFlowReport.fromJson(Map<String, dynamic> json) => CashFlowReport(
        startDate: parseApiDateTime(json['start_date']),
        endDate: parseApiDateTime(json['end_date']),
        groupBy: (json['group_by'] ?? 'month').toString(),
        points: (json['points'] as List<dynamic>? ?? const [])
            .whereType<Map>()
            .map((e) => CashFlowPoint.fromJson(Map<String, dynamic>.from(e)))
            .toList(growable: false),
        totalIncome: parseAmountString(json['total_income']),
        totalExpenses: parseAmountString(json['total_expenses']),
        netCashFlow: parseAmountString(json['net_cash_flow']),
        currencyCode: (json['currency_code'] ?? 'USD').toString(),
      );
}

class SpendingByCategoryItem {
  const SpendingByCategoryItem({
    required this.categoryId,
    this.categoryName = '',
    this.categoryType = FinanceTransactionType.unknown,
    this.amount,
    this.currencyCode = 'USD',
    this.transactionCount = 0,
    this.percentage,
  });

  final String categoryId;
  final String categoryName;
  final FinanceTransactionType categoryType;
  final String? amount;
  final String currencyCode;
  final int transactionCount;
  final String? percentage;

  factory SpendingByCategoryItem.fromJson(Map<String, dynamic> json) => SpendingByCategoryItem(
        categoryId: (json['category_id'] ?? '').toString(),
        categoryName: (json['category_name'] ?? '').toString(),
        categoryType: FinanceTransactionType.fromWire(json['category_type'] as String?),
        amount: parseAmountString(json['amount']),
        currencyCode: (json['currency_code'] ?? 'USD').toString(),
        transactionCount: intOrNull(json['transaction_count']) ?? 0,
        percentage: parseAmountString(json['percentage']),
      );
}

class SpendingByCategoryReport {
  const SpendingByCategoryReport({
    this.startDate,
    this.endDate,
    this.items = const [],
    this.total,
    this.currencyCode = 'USD',
  });

  final DateTime? startDate;
  final DateTime? endDate;
  final List<SpendingByCategoryItem> items;
  final String? total;
  final String currencyCode;

  factory SpendingByCategoryReport.fromJson(Map<String, dynamic> json) => SpendingByCategoryReport(
        startDate: parseApiDateTime(json['start_date']),
        endDate: parseApiDateTime(json['end_date']),
        items: (json['items'] as List<dynamic>? ?? const [])
            .whereType<Map>()
            .map((e) => SpendingByCategoryItem.fromJson(Map<String, dynamic>.from(e)))
            .toList(growable: false),
        total: parseAmountString(json['total']),
        currencyCode: (json['currency_code'] ?? 'USD').toString(),
      );
}

/// Writable account fields (`CreateAccountSerializer` / `UpdateAccountSerializer`).
class AccountDraft {
  const AccountDraft({
    required this.name,
    required this.accountType,
    this.currencyCode = 'USD',
    this.initialBalance = '0',
    this.institution = '',
    this.accountNumber = '',
    this.description = '',
    this.functionalCurrencyCode = '',
  });

  final String name;
  final FinanceAccountType accountType;
  final String currencyCode;
  final String initialBalance;
  final String institution;
  final String accountNumber;
  final String description;
  final String functionalCurrencyCode;

  Map<String, dynamic> toCreateJson() {
    final currency = currencyCode.trim().toUpperCase();
    return {
      'name': name.trim(),
      'account_type': accountType.wire,
      'currency_code': currency,
      'initial_balance': initialBalance.trim().isEmpty ? '0' : initialBalance.trim(),
      'functional_currency_code': functionalCurrencyCode.trim().isEmpty
          ? currency
          : functionalCurrencyCode.trim().toUpperCase(),
      if (institution.trim().isNotEmpty) 'institution': institution.trim(),
      if (accountNumber.trim().isNotEmpty) 'account_number': accountNumber.trim(),
      if (description.trim().isNotEmpty) 'description': description.trim(),
    };
  }

  /// Update accepts no currency or initial balance; blanks are sent so they clear.
  Map<String, dynamic> toUpdateJson() => {
        'name': name.trim(),
        'account_type': accountType.wire,
        'institution': institution.trim(),
        'account_number': accountNumber.trim(),
        'description': description.trim(),
      };
}

/// Writable transaction fields for the income/expense/transfer actions.
class TransactionDraft {
  const TransactionDraft({
    required this.type,
    required this.accountId,
    required this.amount,
    required this.date,
    this.currencyCode = 'USD',
    this.toAccountId,
    this.categoryId,
    this.payeeId,
    this.description = '',
    this.fee = '',
  });

  final FinanceTransactionType type;
  final String accountId;
  final String? toAccountId;
  final String amount;
  final String currencyCode;
  final DateTime date;
  final String? categoryId;
  final String? payeeId;
  final String description;
  final String fee;

  String get action => switch (type) {
        FinanceTransactionType.income => 'income',
        FinanceTransactionType.expense => 'expense',
        FinanceTransactionType.transfer => 'transfer',
        FinanceTransactionType.unknown => 'expense',
      };

  Map<String, dynamic> toJson() {
    final base = <String, dynamic>{
      'amount': amount.trim(),
      'currency_code': currencyCode.trim().toUpperCase(),
      'date': formatApiDate(date),
      if (description.trim().isNotEmpty) 'description': description.trim(),
    };
    if (type == FinanceTransactionType.transfer) {
      return {
        'from_account_id': accountId,
        'to_account_id': toAccountId ?? '',
        ...base,
        if (fee.trim().isNotEmpty) 'fee': fee.trim(),
      };
    }
    return {
      'account_id': accountId,
      ...base,
      if (categoryId != null) 'category_id': categoryId,
      if (payeeId != null) 'payee_id': payeeId,
    };
  }
}

/// Writable budget fields (`CreateBudgetSerializer`, reused for PATCH).
class BudgetDraft {
  const BudgetDraft({
    required this.name,
    required this.amount,
    required this.period,
    required this.periodStart,
    required this.periodEnd,
    this.currencyCode = 'USD',
    this.categoryId,
    this.isActive = true,
    this.rollover = false,
    this.alertThreshold = '0.80',
    this.description = '',
  });

  final String name;
  final String amount;
  final String currencyCode;
  final FinanceBudgetPeriod period;
  final DateTime periodStart;
  final DateTime periodEnd;
  final String? categoryId;
  final bool isActive;
  final bool rollover;
  final String alertThreshold;
  final String description;

  Map<String, dynamic> toJson() => {
        'name': name.trim(),
        'amount': amount.trim(),
        'currency_code': currencyCode.trim().toUpperCase(),
        'period': period.wire,
        'period_start': formatApiDate(periodStart),
        'period_end': formatApiDate(periodEnd),
        if (categoryId != null) 'category_id': categoryId,
        'is_active': isActive,
        'rollover': rollover,
        'alert_threshold': alertThreshold.trim().isEmpty ? '0.80' : alertThreshold.trim(),
        if (description.trim().isNotEmpty) 'description': description.trim(),
      };
}
