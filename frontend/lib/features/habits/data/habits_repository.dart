import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/api/api_result.dart';
import '../../../core/config/env.dart';
import '../../../core/di/providers.dart';
import '../../../core/utils/parsing.dart';
import '../domain/habit.dart';

final habitsRepositoryProvider = Provider<HabitsRepository>(
  (ref) => HabitsRepository(ref.watch(apiClientProvider)),
);

Habit _habit(dynamic d) => Habit.fromJson(Map<String, dynamic>.from(d as Map));
HabitCompletion _completion(dynamic d) =>
    HabitCompletion.fromJson(Map<String, dynamic>.from(d as Map));

class HabitsRepository {
  HabitsRepository(this._api);
  final ApiClient _api;

  /// Full habit list: fetches every page. Previously sent no
  /// `page_size`, so the backend default cap (20) truncated the list.
  Future<ApiResult<Paged<Habit>>> listHabits({
    HabitStatus? status,
    String? areaId,
    int page = 1,
    int pageSize = maxPageSize,
    CancelToken? cancelToken,
  }) {
    return fetchAllPages<Habit>(
      (p) => _api.get<Paged<Habit>>(
        ApiPaths.habits,
        query: {
          if (status != null) 'status': status.wire,
          if (areaId != null) 'area': areaId,
          'page': p,
          'page_size': clampPageSize(pageSize),
        },
        cancelToken: cancelToken,
        decode: (data) => Paged.fromJson<Habit>(
            Map<String, dynamic>.from(data as Map), Habit.fromJson),
      ),
      startPage: page,
    );
  }

  Future<ApiResult<DueToday>> dueToday(
      {DateTime? date, CancelToken? cancelToken}) {
    return _api.get<DueToday>(
      '${ApiPaths.habits}due_today/',
      query: {if (date != null) 'date': formatApiDate(date)},
      cancelToken: cancelToken,
      decode: (data) =>
          DueToday.fromJson(Map<String, dynamic>.from(data as Map)),
    );
  }

  Future<ApiResult<List<HabitStreak>>> streaks(
      {int? minStreak, CancelToken? cancelToken}) {
    return _api.get<List<HabitStreak>>(
      '${ApiPaths.habits}streaks/',
      query: {if (minStreak != null) 'min_streak': minStreak},
      cancelToken: cancelToken,
      decode: (data) => parseList<HabitStreak>(data, HabitStreak.fromJson),
    );
  }

  Future<ApiResult<Habit>> createHabit(HabitDraft draft) =>
      _api.post<Habit>(ApiPaths.habits, body: draft.toJson(), decode: _habit);

  Future<ApiResult<Habit>> updateHabit(String id, Map<String, dynamic> patch) =>
      _api.patch<Habit>('${ApiPaths.habits}$id/', body: patch, decode: _habit);

  Future<ApiResult<void>> deleteHabit(String id) =>
      _api.delete<void>('${ApiPaths.habits}$id/', decode: (_) {});

  /// One of `activate`, `pause`, `archive`, `unarchive`.
  Future<ApiResult<Habit>> runHabitAction(String id, String action) =>
      _api.post<Habit>('${ApiPaths.habits}$id/$action/', decode: _habit);

  Future<ApiResult<HabitCompletion>> completeHabit(
    String id, {
    DateTime? date,
    String notes = '',
  }) =>
      _api.post<HabitCompletion>(
        '${ApiPaths.habits}$id/complete/',
        body: {
          'completion_date': formatApiDate(date ?? DateTime.now()),
          'notes': notes,
        },
        decode: _completion,
      );

  Future<ApiResult<HabitCompletion>> skipHabit(
    String id, {
    DateTime? date,
    String notes = '',
  }) =>
      _api.post<HabitCompletion>(
        '${ApiPaths.habits}$id/skip/',
        body: {
          'completion_date': formatApiDate(date ?? DateTime.now()),
          'notes': notes,
        },
        decode: _completion,
      );

  Future<ApiResult<HabitStatistics>> habitStatistics(String id) =>
      _api.get<HabitStatistics>(
        '${ApiPaths.habits}$id/statistics/',
        decode: (data) =>
            HabitStatistics.fromJson(Map<String, dynamic>.from(data as Map)),
      );

  Future<ApiResult<Paged<HabitCompletion>>> habitCompletions(
    String id, {
    int page = 1,
    int pageSize = maxPageSize,
    CancelToken? cancelToken,
  }) {
    return fetchAllPages<HabitCompletion>(
      (p) => _api.get<Paged<HabitCompletion>>(
        '${ApiPaths.habits}$id/completions/',
        query: {'page': p, 'page_size': clampPageSize(pageSize)},
        cancelToken: cancelToken,
        decode: (data) => Paged.fromJson<HabitCompletion>(
          Map<String, dynamic>.from(data as Map),
          HabitCompletion.fromJson,
        ),
      ),
      startPage: page,
    );
  }
}
