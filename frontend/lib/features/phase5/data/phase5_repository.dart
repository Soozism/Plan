import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/api/api_result.dart';
import '../../../core/api/decode_helpers.dart';
import '../../../core/config/env.dart';
import '../../../core/di/providers.dart';
import '../../../core/utils/parsing.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../phase3/domain/phase3.dart' show ScheduleProposal;
import '../domain/phase5.dart';

final phase5RepositoryProvider = Provider<Phase5Repository>(
  (ref) => Phase5Repository(ref.watch(apiClientProvider)),
);

T _unwrap<T>(ApiResult<T> res) => switch (res) {
      ApiSuccess(:final data) => data,
      ApiFailure(:final error) => throw error,
    };

/// Phase-5 API (62 AI agent, 64 voice). The agent is local/rule-based
/// server-side; when its endpoints are absent the day plan falls back
/// to the same deterministic local packing phase 3 uses and the weekly
/// narrative is composed from the week board — labelled local, never
/// presented as an LLM. Nullable client only so tests can fake it.
class Phase5Repository {
  Phase5Repository(this._api);

  final ApiClient? _api;
  ApiClient get _client => _api!;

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

  // -- 62 · Day plan -----------------------------------------------------------

  Future<ApiResult<DayPlanProposal>> generateDayPlan(DateTime date) async {
    final res = await _client.post<DayPlanProposal>(
      ApiPaths.aiDayPlan,
      body: {'date': formatApiDate(date)},
      decode: (data) => DayPlanProposal.fromData(data, date: date),
    );
    if (res case ApiSuccess(:final data) when data.blocks.isNotEmpty) {
      return res;
    }
    if (res case ApiSuccess()) return res; // honest empty proposal
    // Fallback: deterministic local packing of today's open tasks.
    final tasks = await _listOrEmpty(ApiPaths.tasks);
    final open =
        <({String id, String title, int estimateMinutes, DateTime? due})>[];
    for (final t in tasks) {
      final status = (t['status'] ?? '').toString();
      if (status == 'done' || status == 'completed' || status == 'cancelled') {
        continue;
      }
      final due = parseApiDateTime(t['due_date']);
      final isToday = due != null &&
          due.year == date.year &&
          due.month == date.month &&
          due.day == date.day;
      final horizon = (t['horizon'] ?? '').toString();
      if (!isToday && horizon != 'today' && horizon != 'evening') continue;
      open.add((
        id: (t['id'] ?? '').toString(),
        title: (t['title'] ?? '').toString(),
        estimateMinutes: intOrNull(t['estimated_minutes']) ??
            intOrNull(t['estimate_minutes']) ??
            60,
        due: due,
      ));
    }
    final packed = ScheduleProposal.packLocally(open, day: date);
    return ApiSuccess(DayPlanProposal(
      date: date,
      capacityMinutes: packed.capacityMinutes,
      mode: 'local_rule_based',
      blocks: [
        for (final b in packed.blocks)
          DayPlanBlock(
            id: b.id,
            taskId: b.taskId.isEmpty ? null : b.taskId,
            title: b.title,
            start: b.start,
            end: b.end,
            reason: b.reason,
          ),
      ],
    ));
  }

  /// Accepting creates real time blocks for the kept (possibly tweaked)
  /// proposal blocks. Server accept first; per-block time-block create
  /// is the fallback so acceptance never silently does nothing.
  Future<ApiResult<DayPlanAcceptResult>> acceptDayPlan(
    DateTime date,
    List<DayPlanBlock> kept,
  ) async {
    if (kept.isEmpty) {
      return const ApiSuccess(DayPlanAcceptResult(createdCount: 0));
    }
    final res = await _client.post<DayPlanAcceptResult>(
      ApiPaths.aiDayPlanAccept,
      body: {
        'date': formatApiDate(date),
        'blocks': [for (final b in kept) b.toJson()],
      },
      decode: (data) =>
          DayPlanAcceptResult.fromData(data, fallbackCount: kept.length),
    );
    if (res case ApiSuccess(:final data) when data.createdCount > 0) {
      return res;
    }
    var created = 0;
    final titles = <String>[];
    ApiResult<void>? lastFailure;
    for (final b in kept) {
      final r = await _client.post<void>(
        ApiPaths.timeBlocks,
        body: {
          if (b.taskId != null && b.taskId!.isNotEmpty) 'task_id': b.taskId,
          'title': b.title,
          'kind': b.kind,
          'start': formatApiDateTime(b.start),
          'end': formatApiDateTime(b.end),
        },
        decode: (_) {},
      );
      if (r.isSuccess) {
        created++;
        titles.add(b.title);
      } else {
        lastFailure = r;
      }
    }
    if (created == 0 && lastFailure != null) {
      return ApiFailure(lastFailure.errorOrNull!);
    }
    return ApiSuccess(DayPlanAcceptResult(
      createdCount: created,
      titles: titles,
      viaFallback: true,
    ));
  }

  // -- 62 · Weekly narrative -----------------------------------------------------

  Future<ApiResult<WeeklyNarrative>> weeklyNarrative(DateTime date) async {
    final res = await _client.get<WeeklyNarrative>(
      ApiPaths.aiWeeklyReview,
      query: {'date': formatApiDate(date)},
      decode: WeeklyNarrative.fromData,
    );
    if (res case ApiSuccess(:final data) when !data.isEmpty) return res;
    if (res case ApiSuccess()) return res;
    // Fallback narrative from the canonical week board (real data).
    final board = await _client.get<Map<String, dynamic>>(
      ApiPaths.weekBoard,
      query: {'date': formatApiDate(date)},
      decode: mapFromData,
    );
    if (board case ApiFailure()) return res;
    final map = (board as ApiSuccess<Map<String, dynamic>>).data;
    return ApiSuccess(_narrativeFromWeekBoard(map));
  }

  WeeklyNarrative _narrativeFromWeekBoard(Map<String, dynamic> map) {
    final days = (map['days'] ?? map['columns']) is List
        ? ((map['days'] ?? map['columns']) as List)
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList()
        : const <Map<String, dynamic>>[];
    var done = 0;
    var open = 0;
    final doneRefs = <Map<String, dynamic>>[];
    for (final day in days) {
      for (final key in ['tasks']) {
        final rows = day[key] is List
            ? (day[key] as List).whereType<Map>()
            : const <Map>[];
        for (final raw in rows) {
          final t = Map<String, dynamic>.from(raw);
          final status = (t['status'] ?? '').toString();
          if (status == 'done' || status == 'completed') {
            done++;
            if (doneRefs.length < 5) doneRefs.add(t);
          } else if (status != 'cancelled') {
            open++;
          }
        }
      }
    }
    List<Map<String, dynamic>> rowsOf(String key) => map[key] is List
        ? (map[key] as List)
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList()
        : const [];
    final overdue = rowsOf('overdue_contacts');
    final alerts = rowsOf('budget_alerts');
    return WeeklyNarrative(
      mode: 'local_rule_based',
      weekStart: parseApiDateTime(map['week_start']),
      weekEnd: parseApiDateTime(map['week_end']),
      tasksDone: done,
      sections: [
        NarrativeSection(
          title: 'Tasks',
          body: '$done tasks done this Jalali week, $open still open.',
          citations: citationsFrom({'citations': doneRefs}),
        ),
        if (overdue.isNotEmpty)
          NarrativeSection(
            title: 'People',
            body:
                '${overdue.length} contacts are past their cadence and waiting for a touch.',
            citations: citationsFrom({'citations': overdue}),
          ),
        if (alerts.isNotEmpty)
          NarrativeSection(
            title: 'Money',
            body:
                '${alerts.length} budget envelopes need attention in rials this week.',
            citations: citationsFrom({'citations': alerts}),
          ),
      ],
    );
  }
}

final weeklyNarrativeProvider = FutureProvider.autoDispose
    .family<WeeklyNarrative, DateTime>((ref, date) async {
  ref.watch(sessionEpochProvider);
  return _unwrap(
      await ref.read(phase5RepositoryProvider).weeklyNarrative(date));
});
