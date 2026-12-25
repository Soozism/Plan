import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/api/api_result.dart';
import '../../../core/api/decode_helpers.dart';
import '../../../core/config/env.dart';
import '../../../core/di/providers.dart';
import '../../../core/utils/parsing.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../finance/domain/finance.dart';
import '../domain/boards.dart';

final boardsRepositoryProvider = Provider<BoardsRepository>(
  (ref) => BoardsRepository(ref.watch(apiClientProvider)),
);

/// Phase-2 API. Paths live in [ApiPaths]; parsing is tolerant so the
/// parallel backend can shift shapes without breaking boards.
/// Nullable client only so widget tests can subclass with a fake.
class BoardsRepository {
  BoardsRepository(this._api);

  final ApiClient? _api;
  ApiClient get _client => _api!;

  // SavedView CRUD (15) -----------------------------------------------------

  Future<ApiResult<List<SavedView>>> listSavedViews({String? module}) =>
      _client.get<List<SavedView>>(
        ApiPaths.savedViews,
        query: {if (module != null) 'module': module, 'page_size': 100},
        decode: (data) => mapListFromData(data)
            .map(SavedView.fromJson)
            .toList(growable: false),
      );

  Future<ApiResult<SavedView>> createSavedView(SavedView view) =>
      _client.post<SavedView>(
        ApiPaths.savedViews,
        body: view.toJson(),
        decode: (data) => SavedView.fromJson(mapFromData(data)),
      );

  Future<ApiResult<SavedView>> updateSavedView(SavedView view) =>
      _client.patch<SavedView>(
        '${ApiPaths.savedViews}${view.id}/',
        body: view.toJson(),
        decode: (data) => SavedView.fromJson(mapFromData(data)),
      );

  Future<ApiResult<void>> deleteSavedView(String id) =>
      _client.delete<void>('${ApiPaths.savedViews}$id/', decode: (_) {});

  // Week board (17) / dashboard (25) / heatmap (21) / orphans (14) ---------

  Future<ApiResult<WeekBoard>> weekBoard(DateTime anchor) =>
      _client.get<WeekBoard>(
        ApiPaths.weekBoard,
        query: {'date': formatApiDate(anchor)},
        decode: (data) => WeekBoard.fromData(data, anchor: anchor),
      );

  Future<ApiResult<DashboardHome>> dashboardHome() =>
      _client.get<DashboardHome>(
        ApiPaths.analyticsDashboard,
        query: {'date': formatApiDate(DateTime.now())},
        decode: DashboardHome.fromData,
      );

  Future<ApiResult<HabitHeatmap>> habitHeatmap(String habitId) =>
      _client.get<HabitHeatmap>(
        ApiPaths.habitHeatmap(habitId),
        decode: HabitHeatmap.fromData,
      );

  Future<ApiResult<OrphanReport>> orphans() => _client.get<OrphanReport>(
        ApiPaths.relationsOrphans,
        decode: OrphanReport.fromData,
      );

  // Finance series (22) ------------------------------------------------------

  Future<ApiResult<List<SeriesPoint>>> cashflowSeries() => _series(
        ApiPaths.financeCashflowSeries,
      );

  Future<ApiResult<List<SeriesPoint>>> spendByCategory() => _series(
        ApiPaths.financeSpendByCategory,
      );

  Future<ApiResult<List<SeriesPoint>>> spendByProject() => _series(
        ApiPaths.financeSpendByProject,
      );

  Future<ApiResult<List<SeriesPoint>>> netWorthSeries() => _series(
        ApiPaths.financeNetWorthSeries,
      );

  Future<ApiResult<List<SeriesPoint>>> _series(String path) =>
      _client.get<List<SeriesPoint>>(path, decode: seriesFromData);

  /// Insights daily series rides the existing analytics endpoint.
  Future<ApiResult<List<SeriesPoint>>> insightsDailySeries() =>
      _client.get<List<SeriesPoint>>(
        ApiPaths.analyticsInsights,
        decode: seriesFromData,
      );

  // Drag moves: existing PATCH endpoints, optimistic in the UI -------------

  Future<ApiResult<void>> patchEntity(
    String collectionPath,
    String id,
    Map<String, dynamic> patch,
  ) =>
      _client.patch<void>('$collectionPath$id/', body: patch, decode: (_) {});

  Future<ApiResult<void>> moveTaskStatus(String id, String status) =>
      patchEntity(ApiPaths.tasks, id, {'status': status});

  Future<ApiResult<void>> moveTaskDue(String id, DateTime day) =>
      patchEntity(ApiPaths.tasks, id, {
        'due_date':
            formatApiDateTime(DateTime(day.year, day.month, day.day, 23, 59)),
      });

  Future<ApiResult<void>> moveTaskHorizon(String id, String horizon) =>
      patchEntity(ApiPaths.tasks, id, {'horizon': horizon});

  Future<ApiResult<void>> moveProjectStage(String id, String stage) =>
      patchEntity(ApiPaths.projects, id, {
        'current_stage': stage,
        'workflow_stage': stage,
        'stage': stage,
      });

  Future<ApiResult<void>> moveProjectStatus(String id, String status) =>
      patchEntity(ApiPaths.projects, id, {'status': status});

  Future<ApiResult<void>> moveGoalHealth(String id, String health) =>
      patchEntity(ApiPaths.goals, id, {'health': health});

  Future<ApiResult<void>> moveContactCadence(String id, String status) =>
      patchEntity(ApiPaths.contacts, id, {'cadence_status': status});

  Future<ApiResult<void>> moveBudgetFunding(String id, String status) =>
      patchEntity(ApiPaths.financeBudgets, id, {'funding_status': status});

  // Finance gaps (55): recurring / payees / journal / reconciliation -------

  Future<ApiResult<List<RecurringTransaction>>> listRecurring() =>
      _client.get<List<RecurringTransaction>>(
        ApiPaths.financeRecurring,
        query: {'page_size': 100},
        decode: (data) => mapListFromData(data)
            .map(RecurringTransaction.fromJson)
            .toList(growable: false),
      );

  Future<ApiResult<RecurringTransaction>> createRecurring(
          Map<String, dynamic> body) =>
      _client.post<RecurringTransaction>(
        ApiPaths.financeRecurring,
        body: body,
        decode: (data) => RecurringTransaction.fromJson(mapFromData(data)),
      );

  /// Generate the missed periods for a recurring template (catch-up).
  Future<ApiResult<void>> catchUpRecurring(String id) => _client.post<void>(
        '${ApiPaths.financeRecurring}$id/catch-up/',
        decode: (_) {},
      );

  Future<ApiResult<void>> deleteRecurring(String id) => _client.delete<void>(
        '${ApiPaths.financeRecurring}$id/',
        decode: (_) {},
      );

  Future<ApiResult<FinancePayee>> createPayee(String name,
          {String? contactId}) =>
      _client.post<FinancePayee>(
        ApiPaths.financePayees,
        body: {
          'name': name.trim(),
          if (contactId != null) 'contact_id': contactId,
        },
        decode: (data) => FinancePayee.fromJson(mapFromData(data)),
      );

  Future<ApiResult<void>> deletePayee(String id) =>
      _client.delete<void>('${ApiPaths.financePayees}$id/', decode: (_) {});

  Future<ApiResult<List<JournalEntry>>> listJournal() =>
      _client.get<List<JournalEntry>>(
        ApiPaths.financeJournal,
        query: {'page_size': 100},
        decode: (data) => mapListFromData(data)
            .map(JournalEntry.fromJson)
            .toList(growable: false),
      );

  Future<ApiResult<List<Reconciliation>>> listReconciliations() =>
      _client.get<List<Reconciliation>>(
        ApiPaths.financeReconciliations,
        query: {'page_size': 100},
        decode: (data) => mapListFromData(data)
            .map(Reconciliation.fromJson)
            .toList(growable: false),
      );

  Future<ApiResult<Reconciliation>> createReconciliation(
          Map<String, dynamic> body) =>
      _client.post<Reconciliation>(
        ApiPaths.financeReconciliations,
        body: body,
        decode: (data) => Reconciliation.fromJson(mapFromData(data)),
      );
}

// Providers -------------------------------------------------------------------

T _unwrap<T>(ApiResult<T> result) => switch (result) {
      ApiSuccess(:final data) => data,
      ApiFailure(:final error) => throw error,
    };

final savedViewsProvider =
    FutureProvider.autoDispose.family<List<SavedView>, String>(
  (ref, module) async {
    ref.watch(sessionEpochProvider);
    return _unwrap(await ref
        .read(boardsRepositoryProvider)
        .listSavedViews(module: module));
  },
);

final weekBoardProvider =
    FutureProvider.autoDispose.family<WeekBoard, DateTime>(
  (ref, anchor) async {
    ref.watch(sessionEpochProvider);
    return _unwrap(await ref.read(boardsRepositoryProvider).weekBoard(anchor));
  },
);

final dashboardHomeProvider =
    FutureProvider.autoDispose<DashboardHome>((ref) async {
  ref.watch(sessionEpochProvider);
  return _unwrap(await ref.read(boardsRepositoryProvider).dashboardHome());
});

final habitHeatmapProvider =
    FutureProvider.autoDispose.family<HabitHeatmap, String>(
  (ref, habitId) async {
    ref.watch(sessionEpochProvider);
    return _unwrap(
        await ref.read(boardsRepositoryProvider).habitHeatmap(habitId));
  },
);

final orphansProvider = FutureProvider.autoDispose<OrphanReport>((ref) async {
  ref.watch(sessionEpochProvider);
  return _unwrap(await ref.read(boardsRepositoryProvider).orphans());
});

final financeSeriesProvider = FutureProvider.autoDispose
    .family<List<SeriesPoint>, String>((ref, kind) async {
  ref.watch(sessionEpochProvider);
  final repo = ref.read(boardsRepositoryProvider);
  return _unwrap(await switch (kind) {
    'cashflow' => repo.cashflowSeries(),
    'spend_category' => repo.spendByCategory(),
    'spend_project' => repo.spendByProject(),
    'net_worth' => repo.netWorthSeries(),
    _ => repo.insightsDailySeries(),
  });
});

final recurringProvider =
    FutureProvider.autoDispose<List<RecurringTransaction>>((ref) async {
  ref.watch(sessionEpochProvider);
  return _unwrap(await ref.read(boardsRepositoryProvider).listRecurring());
});

final journalProvider =
    FutureProvider.autoDispose<List<JournalEntry>>((ref) async {
  ref.watch(sessionEpochProvider);
  return _unwrap(await ref.read(boardsRepositoryProvider).listJournal());
});

final reconciliationsProvider =
    FutureProvider.autoDispose<List<Reconciliation>>((ref) async {
  ref.watch(sessionEpochProvider);
  return _unwrap(
      await ref.read(boardsRepositoryProvider).listReconciliations());
});
