import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/api/api_result.dart';
import '../../../core/api/decode_helpers.dart';
import '../../../core/config/env.dart';
import '../../../core/di/providers.dart';
import '../../../core/utils/parsing.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../relations/domain/relations.dart';
import '../domain/phase4.dart';

final phase4RepositoryProvider = Provider<Phase4Repository>(
  (ref) => Phase4Repository(ref.watch(apiClientProvider)),
);

T _unwrap<T>(ApiResult<T> res) => switch (res) {
      ApiSuccess(:final data) => data,
      ApiFailure(:final error) => throw error,
    };

/// Phase-4 API. Paths live in [ApiPaths]; parsing is tolerant and
/// every read has a client-side fallback from existing endpoints so a
/// missing parallel-backend route degrades to real data, not an error
/// page. Nullable client only so widget tests can subclass with a fake.
class Phase4Repository {
  Phase4Repository(this._api);

  final ApiClient? _api;
  ApiClient get _client => _api!;

  // -- helpers ---------------------------------------------------------------

  Future<List<Map<String, dynamic>>> _listOrEmpty(String path,
      {Map<String, dynamic>? query}) async {
    final res = await _client.get<List<Map<String, dynamic>>>(
      path,
      query: {'page_size': 200, ...?query},
      decode: mapListFromData,
    );
    return switch (res) {
      ApiSuccess(:final data) => data,
      ApiFailure() => const [],
    };
  }

  Future<ApiResult<void>> _post(String path, [Map<String, dynamic>? body]) =>
      _client.post<void>(path, body: body, decode: (_) {});

  Future<ApiResult<void>> _patch(String path, Map<String, dynamic> body) =>
      _client.patch<void>(path, body: body, decode: (_) {});

  Future<Map<String, String>> _names(String path) async {
    final rows = await _listOrEmpty(path);
    return {
      for (final r in rows)
        if ((r['id'] ?? '').toString().isNotEmpty)
          r['id'].toString(): (r['title'] ?? r['name'] ?? r['id']).toString(),
    };
  }

  // -- 24 · Canvas boards -----------------------------------------------------

  Future<ApiResult<List<CanvasBoard>>> boards() => _client.get(
        ApiPaths.relationsBoards,
        query: {'page_size': 100},
        decode: CanvasBoard.listFromData,
      );

  Future<ApiResult<CanvasBoard>> board(String id) async {
    final res = await _client.get<CanvasBoard>(
      ApiPaths.relationsBoard(id),
      decode: (data) => CanvasBoard.fromJson(mapFromData(data)),
    );
    if (res case ApiSuccess(:final data)) {
      if (data.cards.isNotEmpty || data.edges.isNotEmpty) return res;
      // Board shell without embedded cards/edges: fetch sub-resources.
      final cards = await _listOrEmpty(ApiPaths.relationsBoardCards(id));
      final edges = await _listOrEmpty(ApiPaths.relationsBoardEdges(id));
      return ApiSuccess(data.copyWith(
        cards: cards.map(BoardCard.fromJson).toList(growable: false),
        edges: edges.map(BoardEdge.fromJson).toList(growable: false),
      ));
    }
    return res;
  }

  Future<ApiResult<CanvasBoard>> createBoard({
    required String title,
    BoardKind kind = BoardKind.freeform,
  }) =>
      _client.post<CanvasBoard>(
        ApiPaths.relationsBoards,
        body: {'title': title, 'kind': kind.wire},
        decode: (data) => CanvasBoard.fromJson(mapFromData(data)),
      );

  /// Create a board from a template: board first, then its cards and
  /// edges through the sub-resource endpoints.
  Future<ApiResult<CanvasBoard>> createBoardFromTemplate(
      CanvasBoard template) async {
    final created =
        await createBoard(title: template.title, kind: template.kind);
    if (created case ApiFailure()) return created;
    final board = (created as ApiSuccess<CanvasBoard>).data;
    final idMap = <String, String>{};
    for (final card in template.cards) {
      final res = await addCard(board.id, card);
      if (res case ApiSuccess(:final data)) idMap[card.id] = data.id;
    }
    for (final edge in template.edges) {
      final from = idMap[edge.fromCardId];
      final to = idMap[edge.toCardId];
      if (from != null && to != null) {
        await addEdge(
            board.id,
            BoardEdge(
                id: '', fromCardId: from, toCardId: to, label: edge.label));
      }
    }
    return this.board(board.id);
  }

  Future<ApiResult<void>> deleteBoard(String id) => _client.delete<void>(
        ApiPaths.relationsBoard(id),
        decode: (_) {},
      );

  Future<ApiResult<BoardCard>> addCard(String boardId, BoardCard card) =>
      _client.post<BoardCard>(
        ApiPaths.relationsBoardCards(boardId),
        body: card.toJson(),
        decode: (data) => BoardCard.fromJson(mapFromData(data)),
      );

  Future<ApiResult<void>> moveCard(
          String boardId, String cardId, double x, double y) =>
      _patch(ApiPaths.relationsBoardCard(boardId, cardId), {'x': x, 'y': y});

  Future<ApiResult<void>> removeCard(String boardId, String cardId) =>
      _client.delete<void>(
        ApiPaths.relationsBoardCard(boardId, cardId),
        decode: (_) {},
      );

  Future<ApiResult<BoardEdge>> addEdge(String boardId, BoardEdge edge) =>
      _client.post<BoardEdge>(
        ApiPaths.relationsBoardEdges(boardId),
        body: edge.toJson(),
        decode: (data) => BoardEdge.fromJson(mapFromData(data)),
      );

  /// Convert a board edge to a real typed relation. Prefers the
  /// dedicated convert endpoint; falls back to creating the link
  /// directly through the phase-1 relations API.
  Future<ApiResult<void>> convertEdge({
    required String boardId,
    required BoardEdge edge,
    required BoardCard from,
    required BoardCard to,
  }) async {
    final res = await _post(
      ApiPaths.relationsBoardConvertEdge(boardId, edge.id),
      {'relation_type': edge.label},
    );
    if (res.isSuccess) return res;
    return _post(ApiPaths.relationsLinks, {
      'source_type': from.entityType,
      'source_id': from.entityId,
      'target_type': to.entityType,
      'target_id': to.entityId,
      'relation_type': RelationType.fromWire(edge.label).wire,
    });
  }

  // -- 33 · Estimate bias -------------------------------------------------------

  Future<ApiResult<EstimateBias>> estimateBias() async {
    final res = await _client.get<EstimateBias>(
      ApiPaths.plannerEstimateBias,
      decode: EstimateBias.fromData,
    );
    if (res case ApiSuccess(:final data) when !data.isEmpty) return res;
    final tasks = await _listOrEmpty(ApiPaths.tasks);
    final fallback = EstimateBias.fromTasks(
      tasks,
      projectNames: await _names(ApiPaths.projects),
      tagNames: await _names(ApiPaths.tags),
    );
    // Embedded in ritual/schedule: a missing endpoint is an empty
    // state, never an error that blocks planning.
    return ApiSuccess(fallback);
  }

  // -- 45 · Habit shrink suggestions -------------------------------------------

  Future<ApiResult<List<HabitSuggestion>>> habitSuggestions() async {
    final res = await _client.get<List<HabitSuggestion>>(
      ApiPaths.habitSuggestions,
      query: {'page_size': 50},
      decode: HabitSuggestion.listFromData,
    );
    if (res case ApiSuccess(:final data) when data.isNotEmpty) return res;
    final habits = await _listOrEmpty(ApiPaths.habits);
    final fallback = HabitSuggestion.fromHabits(habits);
    return ApiSuccess(fallback);
  }

  Future<ApiResult<void>> acceptHabitSuggestion(
      HabitSuggestion suggestion) async {
    final res = await _post(
      ApiPaths.habitSuggestionAccept(suggestion.habitId),
      {'suggested_target_value': suggestion.suggestedTarget},
    );
    if (res.isSuccess) return res;
    // Fallback: patch the habit target directly.
    return _patch('${ApiPaths.habits}${suggestion.habitId}/', {
      'target_value': suggestion.suggestedTarget,
    });
  }

  Future<ApiResult<void>> dismissHabitSuggestion(HabitSuggestion suggestion) =>
      _post(ApiPaths.habitSuggestionDismiss(suggestion.habitId));

  // -- 54 · Age of Money / Sankey / treemap -------------------------------------

  Future<List<Map<String, dynamic>>> _transactions() =>
      _listOrEmpty(ApiPaths.financeTransactions);

  Future<ApiResult<AgeOfMoney>> ageOfMoney() async {
    final res = await _client.get<AgeOfMoney>(
      ApiPaths.financeAgeOfMoney,
      decode: AgeOfMoney.fromData,
    );
    if (res case ApiSuccess(:final data) when !data.isEmpty) return res;
    final fallback = AgeOfMoney.fromTransactions(await _transactions());
    return ApiSuccess(fallback);
  }

  Future<ApiResult<SankeyData>> sankey(
      {required String unassignedLabel}) async {
    final res = await _client.get<SankeyData>(
      ApiPaths.financeSankey,
      decode: SankeyData.fromData,
    );
    if (res case ApiSuccess(:final data) when !data.isEmpty) return res;
    final fallback = SankeyData.fromTransactions(
      await _transactions(),
      unassignedLabel: unassignedLabel,
    );
    return ApiSuccess(fallback);
  }

  Future<ApiResult<TreemapData>> treemap({required String otherLabel}) async {
    final res = await _client.get<TreemapData>(
      ApiPaths.financeTreemap,
      decode: TreemapData.fromData,
    );
    if (res case ApiSuccess(:final data) when !data.isEmpty) return res;
    final fallback = TreemapData.fromTransactions(
      await _transactions(),
      projectNames: await _names(ApiPaths.projects),
      areaNames: await _names(ApiPaths.areas),
      otherLabel: otherLabel,
    );
    return ApiSuccess(fallback);
  }

  // -- 59 · Automation rules -----------------------------------------------------

  Future<ApiResult<List<AutomationRule>>> rules() async {
    final res = await _client.get<List<AutomationRule>>(
      ApiPaths.coreRules,
      query: {'page_size': 100},
      decode: AutomationRule.listFromData,
    );
    if (res case ApiSuccess(:final data) when data.isNotEmpty) return res;
    if (res.isSuccess) return const ApiSuccess(AutomationRule.defaults);
    return res;
  }

  Future<ApiResult<void>> toggleRule(AutomationRule rule, bool enabled) async {
    final res =
        await _post(ApiPaths.coreRuleToggle(rule.id), {'enabled': enabled});
    if (res.isSuccess) return res;
    return _patch('${ApiPaths.coreRules}${rule.id}/', {'enabled': enabled});
  }

  Future<ApiResult<void>> runRule(AutomationRule rule) =>
      _post(ApiPaths.coreRuleRun(rule.id));

  Future<ApiResult<List<RuleRun>>> ruleRunLog(String ruleId) => _client.get(
        ApiPaths.coreRuleRunLog(ruleId),
        query: {'rule_key': ruleId, 'limit': 50},
        decode: RuleRun.listFromData,
      );

  // -- 61 · Notification digest + quiet window -----------------------------------

  Future<ApiResult<NotificationDigest>> notificationDigest() async {
    final res = await _client.get<NotificationDigest>(
      ApiPaths.notificationsDigest,
      decode: NotificationDigest.fromData,
    );
    if (res case ApiSuccess(:final data) when !data.isEmpty) return res;
    final rows = await _listOrEmpty(ApiPaths.notifications);
    final fallback = NotificationDigest.fromItems(
        rows.map(DigestItem.fromJson).toList(growable: false));
    if (!fallback.isEmpty) return ApiSuccess(fallback);
    return res;
  }

  Future<ApiResult<QuietWindow>> quietWindow() async {
    final res = await _client.get<QuietWindow>(
      ApiPaths.notificationsSettings,
      decode: QuietWindow.fromData,
    );
    if (res.isSuccess) return res;
    // Fallback: general settings may carry the quiet window fields.
    final settings = await _client.get<QuietWindow>(
      ApiPaths.settings,
      decode: QuietWindow.fromData,
    );
    if (settings.isSuccess) return settings;
    return const ApiSuccess(QuietWindow());
  }

  Future<ApiResult<void>> saveQuietWindow(QuietWindow window) async {
    final res = await _client.put<void>(
      ApiPaths.notificationsSettings,
      body: window.toJson(),
      decode: (_) {},
    );
    if (res.isSuccess) return res;
    return _patch(ApiPaths.notificationsSettings, window.toJson());
  }

  Future<ApiResult<void>> markNotificationRead(String id) =>
      _post('${ApiPaths.notifications}$id/read/');

  // -- 66/67 · Correlation, year heatmap, adherence ------------------------------

  Future<List<Map<String, dynamic>>> _dailySummaries() async {
    // DailySummary rows ride the analytics insights payload when the
    // dedicated endpoints are absent.
    final res = await _client.get<List<Map<String, dynamic>>>(
      ApiPaths.analyticsInsights,
      decode: (data) {
        final j = mapFromData(data);
        for (final key in ['daily_summaries', 'daily', 'days', 'series']) {
          final v = j[key];
          if (v is List) {
            return v
                .whereType<Map>()
                .map((e) => Map<String, dynamic>.from(e))
                .toList(growable: false);
          }
        }
        return mapListFromData(data);
      },
    );
    return switch (res) {
      ApiSuccess(:final data) => data,
      ApiFailure() => const [],
    };
  }

  Future<ApiResult<List<CorrelationPair>>> correlations() async {
    final res = await _client.get<List<CorrelationPair>>(
      ApiPaths.analyticsCorrelation,
      decode: CorrelationPair.listFromData,
    );
    if (res case ApiSuccess(:final data) when data.isNotEmpty) return res;
    final fallback =
        CorrelationPair.fromDailySummaries(await _dailySummaries());
    return ApiSuccess(fallback);
  }

  Future<ApiResult<List<HeatmapDay>>> yearHeatmap() async {
    final res = await _client.get<List<HeatmapDay>>(
      ApiPaths.analyticsYearHeatmap,
      decode: HeatmapDay.listFromData,
    );
    if (res case ApiSuccess(:final data) when data.isNotEmpty) return res;
    final fallback = HeatmapDay.fromDailySummaries(await _dailySummaries());
    return ApiSuccess(fallback);
  }

  Future<ApiResult<List<AdherenceWeek>>> adherence() async {
    final res = await _client.get<List<AdherenceWeek>>(
      ApiPaths.analyticsAdherence,
      decode: AdherenceWeek.listFromData,
    );
    if (res case ApiSuccess(:final data) when data.isNotEmpty) return res;
    final blocks = await _listOrEmpty(ApiPaths.timeBlocks);
    final fallback = AdherenceWeek.fromTimeBlocks(blocks);
    return ApiSuccess(fallback);
  }
}

// ---------------------------------------------------------------------------
// Providers
// ---------------------------------------------------------------------------

final boardsProvider =
    FutureProvider.autoDispose<List<CanvasBoard>>((ref) async {
  ref.watch(sessionEpochProvider);
  return _unwrap(await ref.read(phase4RepositoryProvider).boards());
});

final boardProvider =
    FutureProvider.autoDispose.family<CanvasBoard, String>((ref, id) async {
  ref.watch(sessionEpochProvider);
  return _unwrap(await ref.read(phase4RepositoryProvider).board(id));
});

final estimateBiasProvider =
    FutureProvider.autoDispose<EstimateBias>((ref) async {
  ref.watch(sessionEpochProvider);
  return _unwrap(await ref.read(phase4RepositoryProvider).estimateBias());
});

final habitSuggestionsProvider =
    FutureProvider.autoDispose<List<HabitSuggestion>>((ref) async {
  ref.watch(sessionEpochProvider);
  return _unwrap(await ref.read(phase4RepositoryProvider).habitSuggestions());
});

final ageOfMoneyProvider = FutureProvider.autoDispose<AgeOfMoney>((ref) async {
  ref.watch(sessionEpochProvider);
  return _unwrap(await ref.read(phase4RepositoryProvider).ageOfMoney());
});

final sankeyProvider =
    FutureProvider.autoDispose.family<SankeyData, String>((ref, label) async {
  ref.watch(sessionEpochProvider);
  return _unwrap(
      await ref.read(phase4RepositoryProvider).sankey(unassignedLabel: label));
});

final treemapProvider =
    FutureProvider.autoDispose.family<TreemapData, String>((ref, label) async {
  ref.watch(sessionEpochProvider);
  return _unwrap(
      await ref.read(phase4RepositoryProvider).treemap(otherLabel: label));
});

final automationRulesProvider =
    FutureProvider.autoDispose<List<AutomationRule>>((ref) async {
  ref.watch(sessionEpochProvider);
  return _unwrap(await ref.read(phase4RepositoryProvider).rules());
});

final ruleRunLogProvider =
    FutureProvider.autoDispose.family<List<RuleRun>, String>((ref, id) async {
  ref.watch(sessionEpochProvider);
  return _unwrap(await ref.read(phase4RepositoryProvider).ruleRunLog(id));
});

final notificationDigestProvider =
    FutureProvider.autoDispose<NotificationDigest>((ref) async {
  ref.watch(sessionEpochProvider);
  return _unwrap(await ref.read(phase4RepositoryProvider).notificationDigest());
});

final quietWindowProvider =
    FutureProvider.autoDispose<QuietWindow>((ref) async {
  ref.watch(sessionEpochProvider);
  return _unwrap(await ref.read(phase4RepositoryProvider).quietWindow());
});

final correlationsProvider =
    FutureProvider.autoDispose<List<CorrelationPair>>((ref) async {
  ref.watch(sessionEpochProvider);
  return _unwrap(await ref.read(phase4RepositoryProvider).correlations());
});

final yearHeatmapProvider =
    FutureProvider.autoDispose<List<HeatmapDay>>((ref) async {
  ref.watch(sessionEpochProvider);
  return _unwrap(await ref.read(phase4RepositoryProvider).yearHeatmap());
});

final adherenceProvider =
    FutureProvider.autoDispose<List<AdherenceWeek>>((ref) async {
  ref.watch(sessionEpochProvider);
  return _unwrap(await ref.read(phase4RepositoryProvider).adherence());
});

/// Adherence score visibility (feature 67: trend with an off switch).
/// Persisted client-side until a settings field exists server-side.
final adherenceVisibleProvider =
    NotifierProvider<AdherenceVisible, bool>(AdherenceVisible.new);

class AdherenceVisible extends Notifier<bool> {
  @override
  bool build() => true;
  void set(bool value) => state = value;
}

/// Format helper shared by phase-4 widgets: minutes with locale digits.
String phase4Minutes(int minutes, String locale) => locale.startsWith('fa')
    ? formatMinutes(minutes)
        .replaceAllMapped(RegExp(r'\d'), (m) => '۰۱۲۳۴۵۶۷۸۹'[int.parse(m[0]!)])
    : formatMinutes(minutes);
