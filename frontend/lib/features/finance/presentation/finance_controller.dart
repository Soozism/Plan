import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_result.dart';
import '../../../core/errors/app_error.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../relations/presentation/relations_providers.dart';
import '../data/finance_repository.dart';
import '../domain/finance.dart';

T _unwrap<T>(ApiResult<T> res) => switch (res) {
      ApiSuccess(:final data) => data,
      ApiFailure(:final error) => throw error,
    };

// Accounts, categories, payees ------------------------------------------------

final financeAccountsProvider =
    FutureProvider<List<FinanceAccount>>((ref) async {
  ref.watch(sessionEpochProvider);
  final areaId = ref.watch(financeAreaFilterProvider);
  return _unwrap(
      await ref.read(financeRepositoryProvider).listAccounts(areaId: areaId));
});

final financeCategoriesProvider =
    FutureProvider<List<FinanceCategory>>((ref) async {
  ref.watch(sessionEpochProvider);
  return _unwrap(await ref.read(financeRepositoryProvider).listCategories());
});

final financePayeesProvider = FutureProvider<List<FinancePayee>>((ref) async {
  ref.watch(sessionEpochProvider);
  return _unwrap(await ref.read(financeRepositoryProvider).listPayees());
});

// Transactions ----------------------------------------------------------------

class TransactionFilter {
  const TransactionFilter({this.accountId, this.transactionType});

  final String? accountId;
  final FinanceTransactionType? transactionType;

  @override
  bool operator ==(Object other) =>
      other is TransactionFilter &&
      other.accountId == accountId &&
      other.transactionType == transactionType;

  @override
  int get hashCode => Object.hash(accountId, transactionType);
}

class TransactionsController extends AsyncNotifier<List<FinanceTransaction>> {
  TransactionFilter _filter = const TransactionFilter();

  TransactionFilter get filter => _filter;

  @override
  Future<List<FinanceTransaction>> build() async {
    ref.watch(sessionEpochProvider);
    ref.watch(financeAreaFilterProvider);
    return _fetch(_filter);
  }

  Future<List<FinanceTransaction>> _fetch(TransactionFilter filter) async {
    final res = await ref.read(financeRepositoryProvider).listTransactions(
          accountId: filter.accountId,
          type: filter.transactionType,
          areaId: ref.read(financeAreaFilterProvider),
        );
    return _unwrap(res);
  }

  Future<void> applyFilter(TransactionFilter filter) async {
    _filter = filter;
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => _fetch(_filter));
  }

  Future<void> refresh() async {
    state = await AsyncValue.guard(() => _fetch(_filter));
  }
}

final transactionsControllerProvider =
    AsyncNotifierProvider<TransactionsController, List<FinanceTransaction>>(
        TransactionsController.new);

// Budgets with server performance ---------------------------------------------

class BudgetOverview {
  const BudgetOverview({required this.budget, this.performance});

  final FinanceBudget budget;
  final BudgetPerformance? performance;
}

final financeBudgetOverviewProvider =
    FutureProvider<List<BudgetOverview>>((ref) async {
  ref.watch(sessionEpochProvider);
  final areaId = ref.watch(financeAreaFilterProvider);
  final repo = ref.read(financeRepositoryProvider);
  final budgets = _unwrap(await repo.listBudgets(areaId: areaId));
  final results =
      await Future.wait(budgets.map((b) => repo.budgetPerformance(b.id)));
  return [
    for (var i = 0; i < budgets.length; i++)
      BudgetOverview(budget: budgets[i], performance: results[i].dataOrNull),
  ];
});

// Reports ---------------------------------------------------------------------

class ReportRange {
  const ReportRange({required this.start, required this.end});

  final DateTime start;
  final DateTime end;

  factory ReportRange.currentMonth() {
    final now = DateTime.now();
    return ReportRange(
      start: DateTime(now.year, now.month, 1),
      end: DateTime(now.year, now.month + 1, 0),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is ReportRange && other.start == start && other.end == end;

  @override
  int get hashCode => Object.hash(start, end);
}

class ReportRangeController extends Notifier<ReportRange> {
  @override
  ReportRange build() => ReportRange.currentMonth();

  void update({DateTime? start, DateTime? end}) {
    state = ReportRange(start: start ?? state.start, end: end ?? state.end);
  }
}

final financeReportRangeProvider =
    NotifierProvider<ReportRangeController, ReportRange>(
        ReportRangeController.new);

final financeNetWorthProvider = FutureProvider<NetWorthReport>((ref) async {
  ref.watch(sessionEpochProvider);
  return _unwrap(await ref.read(financeRepositoryProvider).netWorth());
});

final financeCashFlowProvider = FutureProvider<CashFlowReport>((ref) async {
  ref.watch(sessionEpochProvider);
  final range = ref.watch(financeReportRangeProvider);
  final res = await ref
      .read(financeRepositoryProvider)
      .cashFlow(startDate: range.start, endDate: range.end);
  return _unwrap(res);
});

final financeSpendingProvider =
    FutureProvider<SpendingByCategoryReport>((ref) async {
  ref.watch(sessionEpochProvider);
  final range = ref.watch(financeReportRangeProvider);
  final res = await ref
      .read(financeRepositoryProvider)
      .spendingByCategory(startDate: range.start, endDate: range.end);
  return _unwrap(res);
});

// Mutations -------------------------------------------------------------------

void _invalidateLedger(WidgetRef ref) {
  ref.invalidate(financeAccountsProvider);
  ref.invalidate(financeNetWorthProvider);
  ref.invalidate(financeCashFlowProvider);
  ref.invalidate(financeSpendingProvider);
  ref.invalidate(financeBudgetOverviewProvider);
}

Future<AppError?> saveAccount(WidgetRef ref,
    {FinanceAccount? existing, required AccountDraft draft}) async {
  final repo = ref.read(financeRepositoryProvider);
  final res = existing == null
      ? await repo.createAccount(draft)
      : await repo.updateAccount(existing.id, draft);
  if (res.errorOrNull != null) return res.errorOrNull;
  ref.invalidate(financeAccountsProvider);
  ref.invalidate(financeNetWorthProvider);
  return null;
}

Future<AppError?> deleteAccount(WidgetRef ref, String id) async {
  final res = await ref.read(financeRepositoryProvider).deleteAccount(id);
  if (res.errorOrNull != null) return res.errorOrNull;
  ref.invalidate(financeAccountsProvider);
  ref.invalidate(financeNetWorthProvider);
  return null;
}

Future<AppError?> saveTransaction(WidgetRef ref, TransactionDraft draft) async {
  final res =
      await ref.read(financeRepositoryProvider).createTransaction(draft);
  if (res.errorOrNull != null) return res.errorOrNull;
  _invalidateLedger(ref);
  await ref.read(transactionsControllerProvider.notifier).refresh();
  return null;
}

Future<AppError?> deleteTransaction(WidgetRef ref, String id) async {
  final res = await ref.read(financeRepositoryProvider).deleteTransaction(id);
  if (res.errorOrNull != null) return res.errorOrNull;
  _invalidateLedger(ref);
  await ref.read(transactionsControllerProvider.notifier).refresh();
  return null;
}

Future<AppError?> setTransactionReconciled(WidgetRef ref, String id,
    {required bool reconciled}) async {
  final res = await ref
      .read(financeRepositoryProvider)
      .setTransactionReconciled(id, reconciled);
  if (res.errorOrNull != null) return res.errorOrNull;
  await ref.read(transactionsControllerProvider.notifier).refresh();
  return null;
}

Future<AppError?> saveBudget(WidgetRef ref,
    {FinanceBudget? existing, required BudgetDraft draft}) async {
  final repo = ref.read(financeRepositoryProvider);
  final res = existing == null
      ? await repo.createBudget(draft)
      : await repo.updateBudget(existing.id, draft);
  if (res.errorOrNull != null) return res.errorOrNull;
  ref.invalidate(financeBudgetOverviewProvider);
  return null;
}

Future<AppError?> deleteBudget(WidgetRef ref, String id) async {
  final res = await ref.read(financeRepositoryProvider).deleteBudget(id);
  if (res.errorOrNull != null) return res.errorOrNull;
  ref.invalidate(financeBudgetOverviewProvider);
  return null;
}
