import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/api/api_result.dart';
import '../../../core/config/env.dart';
import '../../../core/di/providers.dart';
import '../../../core/utils/parsing.dart';
import '../domain/finance.dart';

final financeRepositoryProvider = Provider<FinanceRepository>(
  (ref) => FinanceRepository(ref.watch(apiClientProvider)),
);

List<T> _items<T>(dynamic data, T Function(Map<String, dynamic>) parse) {
  if (data is! Map) return const [];
  return parseList<T>(data['items'], parse);
}

Map<String, dynamic> _map(dynamic data) => Map<String, dynamic>.from(data as Map);

class FinanceRepository {
  FinanceRepository(this._api);
  final ApiClient _api;

  // Accounts -----------------------------------------------------------------

  Future<ApiResult<List<FinanceAccount>>> listAccounts() => _api.get<List<FinanceAccount>>(
        ApiPaths.financeAccounts,
        decode: (data) => _items<FinanceAccount>(data, FinanceAccount.fromJson),
      );

  Future<ApiResult<FinanceAccount>> createAccount(AccountDraft draft) => _api.post<FinanceAccount>(
        ApiPaths.financeAccounts,
        body: draft.toCreateJson(),
        decode: (data) => FinanceAccount.fromJson(_map(data)),
      );

  Future<ApiResult<FinanceAccount>> updateAccount(String id, AccountDraft draft) => _api.patch<FinanceAccount>(
        '${ApiPaths.financeAccounts}$id/',
        body: draft.toUpdateJson(),
        decode: (data) => FinanceAccount.fromJson(_map(data)),
      );

  Future<ApiResult<void>> deleteAccount(String id) =>
      _api.delete<void>('${ApiPaths.financeAccounts}$id/', decode: (_) {});

  // Categories & payees ------------------------------------------------------

  Future<ApiResult<List<FinanceCategory>>> listCategories() => _api.get<List<FinanceCategory>>(
        ApiPaths.financeCategories,
        decode: (data) => _items<FinanceCategory>(data, FinanceCategory.fromJson),
      );

  Future<ApiResult<List<FinancePayee>>> listPayees() => _api.get<List<FinancePayee>>(
        ApiPaths.financePayees,
        decode: (data) => _items<FinancePayee>(data, FinancePayee.fromJson),
      );

  // Transactions -------------------------------------------------------------

  Future<ApiResult<List<FinanceTransaction>>> listTransactions({
    String? accountId,
    String? categoryId,
    FinanceTransactionType? type,
    DateTime? startDate,
    DateTime? endDate,
    bool? isReconciled,
  }) {
    return _api.get<List<FinanceTransaction>>(
      ApiPaths.financeTransactions,
      query: {
        'account_id': accountId,
        'category_id': categoryId,
        if (type != null && type.isKnown) 'transaction_type': type.wire,
        'start_date': startDate == null ? null : formatApiDate(startDate),
        'end_date': endDate == null ? null : formatApiDate(endDate),
        'is_reconciled': isReconciled == null ? null : (isReconciled ? 'true' : 'false'),
      },
      decode: (data) => _items<FinanceTransaction>(data, FinanceTransaction.fromJson),
    );
  }

  /// Dispatches to `transactions/income/`, `transactions/expense/` or
  /// `transactions/transfer/` from the draft's type.
  Future<ApiResult<void>> createTransaction(TransactionDraft draft) => _api.post<void>(
        '${ApiPaths.financeTransactions}${draft.action}/',
        body: draft.toJson(),
        decode: (_) {},
      );

  Future<ApiResult<void>> deleteTransaction(String id) =>
      _api.delete<void>('${ApiPaths.financeTransactions}$id/', decode: (_) {});

  Future<ApiResult<void>> setTransactionReconciled(String id, bool reconciled) => _api.post<void>(
        '${ApiPaths.financeTransactions}$id/${reconciled ? 'reconcile' : 'unreconcile'}/',
        decode: (_) {},
      );

  Future<ApiResult<TransactionSummary>> transactionSummary({
    required DateTime startDate,
    required DateTime endDate,
    String? accountId,
  }) {
    return _api.get<TransactionSummary>(
      '${ApiPaths.financeTransactions}summary/',
      query: {
        'start_date': formatApiDate(startDate),
        'end_date': formatApiDate(endDate),
        'account_id': accountId,
      },
      decode: (data) => TransactionSummary.fromJson(_map(data)),
    );
  }

  // Budgets ------------------------------------------------------------------

  Future<ApiResult<List<FinanceBudget>>> listBudgets() => _api.get<List<FinanceBudget>>(
        ApiPaths.financeBudgets,
        decode: (data) => _items<FinanceBudget>(data, FinanceBudget.fromJson),
      );

  Future<ApiResult<FinanceBudget>> createBudget(BudgetDraft draft) => _api.post<FinanceBudget>(
        ApiPaths.financeBudgets,
        body: draft.toJson(),
        decode: (data) => FinanceBudget.fromJson(_map(data)),
      );

  Future<ApiResult<FinanceBudget>> updateBudget(String id, BudgetDraft draft) => _api.patch<FinanceBudget>(
        '${ApiPaths.financeBudgets}$id/',
        body: draft.toJson(),
        decode: (data) => FinanceBudget.fromJson(_map(data)),
      );

  Future<ApiResult<void>> deleteBudget(String id) =>
      _api.delete<void>('${ApiPaths.financeBudgets}$id/', decode: (_) {});

  Future<ApiResult<BudgetPerformance>> budgetPerformance(String id) => _api.get<BudgetPerformance>(
        '${ApiPaths.financeBudgets}$id/performance/',
        decode: (data) => BudgetPerformance.fromJson(_map(data)),
      );

  // Reports ------------------------------------------------------------------

  Future<ApiResult<NetWorthReport>> netWorth({DateTime? asOf, String? functionalCurrency}) => _api.get<NetWorthReport>(
        '${ApiPaths.financeReports}net_worth/',
        query: {
          'as_of': asOf == null ? null : formatApiDate(asOf),
          'functional_currency': functionalCurrency,
        },
        decode: (data) => NetWorthReport.fromJson(_map(data)),
      );

  Future<ApiResult<CashFlowReport>> cashFlow({
    required DateTime startDate,
    required DateTime endDate,
    String? groupBy,
  }) {
    return _api.get<CashFlowReport>(
      '${ApiPaths.financeReports}cash_flow/',
      query: {
        'start_date': formatApiDate(startDate),
        'end_date': formatApiDate(endDate),
        'group_by': groupBy,
      },
      decode: (data) => CashFlowReport.fromJson(_map(data)),
    );
  }

  Future<ApiResult<SpendingByCategoryReport>> spendingByCategory({
    required DateTime startDate,
    required DateTime endDate,
    String? categoryType,
  }) {
    return _api.get<SpendingByCategoryReport>(
      '${ApiPaths.financeReports}spending_by_category/',
      query: {
        'start_date': formatApiDate(startDate),
        'end_date': formatApiDate(endDate),
        'category_type': categoryType,
      },
      decode: (data) => SpendingByCategoryReport.fromJson(_map(data)),
    );
  }
}
