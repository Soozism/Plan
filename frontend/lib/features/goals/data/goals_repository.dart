import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/api/api_result.dart';
import '../../../core/config/env.dart';
import '../../../core/di/providers.dart';
import '../domain/goal.dart';

final goalsRepositoryProvider = Provider<GoalsRepository>(
  (ref) => GoalsRepository(ref.watch(apiClientProvider)),
);

/// Query for `GET /goals/` (double-prefixed root lives in [ApiPaths.goals]).
class GoalsQuery {
  const GoalsQuery({this.status, this.goalType});

  final GoalStatus? status;
  final GoalType? goalType;

  Map<String, dynamic> toQuery() => {
        if (status != null) 'status': status!.wire,
        if (goalType != null) 'goal_type': goalType!.wire,
      };
}

Goal _goal(dynamic d) => Goal.fromJson(Map<String, dynamic>.from(d as Map));
KeyResult _keyResult(dynamic d) => KeyResult.fromJson(Map<String, dynamic>.from(d as Map));
GoalMilestone _milestone(dynamic d) =>
    GoalMilestone.fromJson(Map<String, dynamic>.from(d as Map));

class GoalsRepository {
  GoalsRepository(this._api);
  final ApiClient _api;

  Future<ApiResult<Paged<Goal>>> listGoals(GoalsQuery query, {CancelToken? cancelToken}) {
    return _api.get<Paged<Goal>>(
      ApiPaths.goals,
      query: query.toQuery(),
      cancelToken: cancelToken,
      decode: (data) => Paged.fromJson<Goal>(Map<String, dynamic>.from(data as Map), Goal.fromJson),
    );
  }

  /// `GET {id}/summary/` — the only goal read that includes key results,
  /// milestones and server-computed progress.
  Future<ApiResult<GoalDetail>> goalSummary(String id) => _api.get<GoalDetail>(
        '${ApiPaths.goals}$id/summary/',
        decode: (data) => GoalDetail.fromJson(Map<String, dynamic>.from(data as Map)),
      );

  Future<ApiResult<Goal>> createGoal(GoalDraft draft) =>
      _api.post<Goal>(ApiPaths.goals, body: draft.toJson(), decode: _goal);

  Future<ApiResult<Goal>> updateGoal(String id, Map<String, dynamic> patch) =>
      _api.patch<Goal>('${ApiPaths.goals}$id/', body: patch, decode: _goal);

  Future<ApiResult<void>> deleteGoal(String id) => _api.delete<void>(
        '${ApiPaths.goals}$id/',
        query: const {'cascade': 'true'},
        decode: (_) {},
      );

  /// One of `start`, `complete`, `pause`, `cancel`.
  Future<ApiResult<Goal>> runGoalAction(String id, String action) =>
      _api.post<Goal>('${ApiPaths.goals}$id/$action/', decode: _goal);

  // Key results ---------------------------------------------------------------

  Future<ApiResult<Paged<KeyResult>>> listKeyResults(String goalId, {CancelToken? cancelToken}) {
    return _api.get<Paged<KeyResult>>(
      ApiPaths.keyResults,
      query: {'goal_id': goalId},
      cancelToken: cancelToken,
      decode: (data) => Paged.fromJson<KeyResult>(
        Map<String, dynamic>.from(data as Map),
        KeyResult.fromJson,
      ),
    );
  }

  Future<ApiResult<KeyResult>> createKeyResult(KeyResultDraft draft) =>
      _api.post<KeyResult>(ApiPaths.keyResults, body: draft.toJson(), decode: _keyResult);

  Future<ApiResult<KeyResult>> updateKeyResult(String id, Map<String, dynamic> patch) =>
      _api.patch<KeyResult>('${ApiPaths.keyResults}$id/', body: patch, decode: _keyResult);

  Future<ApiResult<void>> deleteKeyResult(String id) =>
      _api.delete<void>('${ApiPaths.keyResults}$id/', decode: (_) {});

  Future<ApiResult<KeyResult>> updateKeyResultProgress(String id, double currentValue) =>
      _api.post<KeyResult>(
        '${ApiPaths.keyResults}$id/progress/',
        body: {'current_value': currentValue},
        decode: _keyResult,
      );

  // Milestones ----------------------------------------------------------------

  Future<ApiResult<Paged<GoalMilestone>>> listMilestones(String goalId, {CancelToken? cancelToken}) {
    return _api.get<Paged<GoalMilestone>>(
      ApiPaths.goalMilestones,
      query: {'goal_id': goalId},
      cancelToken: cancelToken,
      decode: (data) => Paged.fromJson<GoalMilestone>(
        Map<String, dynamic>.from(data as Map),
        GoalMilestone.fromJson,
      ),
    );
  }

  Future<ApiResult<GoalMilestone>> createMilestone(MilestoneDraft draft) => _api.post<GoalMilestone>(
        ApiPaths.goalMilestones,
        body: draft.toJson(),
        decode: _milestone,
      );

  Future<ApiResult<GoalMilestone>> updateMilestone(String id, Map<String, dynamic> patch) =>
      _api.patch<GoalMilestone>(
        '${ApiPaths.goalMilestones}$id/',
        body: patch,
        decode: _milestone,
      );

  Future<ApiResult<void>> deleteMilestone(String id) =>
      _api.delete<void>('${ApiPaths.goalMilestones}$id/', decode: (_) {});

  Future<ApiResult<GoalMilestone>> completeMilestone(String id) =>
      _api.post<GoalMilestone>('${ApiPaths.goalMilestones}$id/complete/', decode: _milestone);
}
