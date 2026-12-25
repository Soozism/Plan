import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_result.dart';
import '../../../core/errors/app_error.dart';
import '../../auth/presentation/auth_controller.dart';
import '../data/goals_repository.dart';
import '../domain/goal.dart';

class GoalListState {
  const GoalListState({
    required this.items,
    required this.total,
    required this.query,
  });

  final List<Goal> items;
  final int total;
  final GoalsQuery query;
}

/// Server state for the Goals list: one fetch path, explicit refresh after
/// mutations.
class GoalsController extends AsyncNotifier<GoalListState> {
  GoalsQuery _query = const GoalsQuery();

  @override
  Future<GoalListState> build() async {
    ref.watch(sessionEpochProvider);
    return _fetch(_query);
  }

  GoalsRepository get _repo => ref.read(goalsRepositoryProvider);

  Future<GoalListState> _fetch(GoalsQuery q) async {
    final res = await _repo.listGoals(q);
    switch (res) {
      case ApiSuccess(:final data):
        return GoalListState(items: data.items, total: data.total, query: q);
      case ApiFailure(:final error):
        throw error;
    }
  }

  Future<void> applyFilter(GoalsQuery query) async {
    _query = query;
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => _fetch(_query));
  }

  Future<void> refresh() async {
    state = await AsyncValue.guard(() => _fetch(_query));
  }

  String? get areaId => _query.areaId;

  Future<void> setAreaFilter(String? areaId) =>
      applyFilter(_query.copyWith(areaId: areaId, clearArea: areaId == null));
}

final goalsControllerProvider =
    AsyncNotifierProvider<GoalsController, GoalListState>(GoalsController.new);

/// `GET /goals/{id}/summary/`: goal + key results + milestones + progress.
final goalDetailProvider =
    FutureProvider.autoDispose.family<GoalDetail, String>((ref, goalId) async {
  ref.watch(sessionEpochProvider);
  final res = await ref.read(goalsRepositoryProvider).goalSummary(goalId);
  switch (res) {
    case ApiSuccess(:final data):
      return data;
    case ApiFailure(:final error):
      throw error;
  }
});

// Goal mutations --------------------------------------------------------------

Future<AppError?> saveGoal(
  WidgetRef ref, {
  Goal? existing,
  required GoalDraft draft,
}) async {
  final repo = ref.read(goalsRepositoryProvider);
  final res = existing == null
      ? await repo.createGoal(draft)
      : await repo.updateGoal(existing.id, draft.toJson());
  if (res.errorOrNull != null) return res.errorOrNull;
  await ref.read(goalsControllerProvider.notifier).refresh();
  if (existing != null) ref.invalidate(goalDetailProvider(existing.id));
  return null;
}

Future<AppError?> deleteGoal(WidgetRef ref, String id) async {
  final res = await ref.read(goalsRepositoryProvider).deleteGoal(id);
  if (res.errorOrNull != null) return res.errorOrNull;
  await ref.read(goalsControllerProvider.notifier).refresh();
  return null;
}

Future<AppError?> runGoalAction(WidgetRef ref, String id, String action) async {
  final res = await ref.read(goalsRepositoryProvider).runGoalAction(id, action);
  if (res.errorOrNull != null) return res.errorOrNull;
  ref.invalidate(goalDetailProvider(id));
  await ref.read(goalsControllerProvider.notifier).refresh();
  return null;
}

// Key result mutations --------------------------------------------------------

Future<AppError?> saveKeyResult(
  WidgetRef ref, {
  required String goalId,
  KeyResult? existing,
  required KeyResultDraft draft,
}) async {
  final repo = ref.read(goalsRepositoryProvider);
  final res = existing == null
      ? await repo.createKeyResult(draft)
      : await repo.updateKeyResult(existing.id, draft.toUpdateJson());
  if (res.errorOrNull != null) return res.errorOrNull;
  ref.invalidate(goalDetailProvider(goalId));
  return null;
}

Future<AppError?> updateKeyResultProgress(
  WidgetRef ref, {
  required String goalId,
  required String keyResultId,
  required double currentValue,
}) async {
  final res = await ref
      .read(goalsRepositoryProvider)
      .updateKeyResultProgress(keyResultId, currentValue);
  if (res.errorOrNull != null) return res.errorOrNull;
  ref.invalidate(goalDetailProvider(goalId));
  return null;
}

Future<AppError?> deleteKeyResult(
  WidgetRef ref, {
  required String goalId,
  required String keyResultId,
}) async {
  final res =
      await ref.read(goalsRepositoryProvider).deleteKeyResult(keyResultId);
  if (res.errorOrNull != null) return res.errorOrNull;
  ref.invalidate(goalDetailProvider(goalId));
  return null;
}

// Milestone mutations ---------------------------------------------------------

Future<AppError?> saveMilestone(
  WidgetRef ref, {
  required String goalId,
  GoalMilestone? existing,
  required MilestoneDraft draft,
}) async {
  final repo = ref.read(goalsRepositoryProvider);
  final res = existing == null
      ? await repo.createMilestone(draft)
      : await repo.updateMilestone(existing.id, draft.toUpdateJson());
  if (res.errorOrNull != null) return res.errorOrNull;
  ref.invalidate(goalDetailProvider(goalId));
  return null;
}

Future<AppError?> completeMilestone(
  WidgetRef ref, {
  required String goalId,
  required String milestoneId,
}) async {
  final res =
      await ref.read(goalsRepositoryProvider).completeMilestone(milestoneId);
  if (res.errorOrNull != null) return res.errorOrNull;
  ref.invalidate(goalDetailProvider(goalId));
  return null;
}

Future<AppError?> deleteMilestone(
  WidgetRef ref, {
  required String goalId,
  required String milestoneId,
}) async {
  final res =
      await ref.read(goalsRepositoryProvider).deleteMilestone(milestoneId);
  if (res.errorOrNull != null) return res.errorOrNull;
  ref.invalidate(goalDetailProvider(goalId));
  return null;
}
