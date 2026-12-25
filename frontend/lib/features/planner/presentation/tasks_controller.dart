import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_result.dart';
import '../../../core/di/providers.dart';
import '../../../core/errors/app_error.dart';
import '../../auth/presentation/auth_controller.dart';
import '../data/planner_repository.dart';
import '../domain/planner_task.dart';

final plannerRepositoryProvider = Provider<PlannerRepository>(
  (ref) => PlannerRepository(ref.watch(apiClientProvider)),
);

class TaskListState {
  const TaskListState({
    required this.items,
    required this.total,
    required this.page,
    required this.hasNext,
    required this.query,
  });

  final List<PlannerTask> items;
  final int total;
  final int page;
  final bool hasNext;
  final TaskQuery query;

  TaskListState copyWith(
          {List<PlannerTask>? items, int? total, int? page, bool? hasNext}) =>
      TaskListState(
        items: items ?? this.items,
        total: total ?? this.total,
        page: page ?? this.page,
        hasNext: hasNext ?? this.hasNext,
        query: query,
      );
}

/// Server state for the Tasks view: one fetch path, one cache, explicit
/// invalidation after mutations. Optimistic updates only for completion toggles.
class TasksController extends AsyncNotifier<TaskListState> {
  TaskQuery _query = const TaskQuery(ordering: '-created_at');

  @override
  Future<TaskListState> build() async {
    ref.watch(sessionEpochProvider);
    return _fetch(_query);
  }

  PlannerRepository get _repo => ref.read(plannerRepositoryProvider);

  Future<TaskListState> _fetch(TaskQuery q) async {
    final res = await _repo.listTasks(q);
    switch (res) {
      case ApiSuccess(:final data):
        return TaskListState(
          items: data.items,
          total: data.total,
          page: data.page,
          hasNext: data.hasNext,
          query: q,
        );
      case ApiFailure(:final error):
        throw error;
    }
  }

  Future<void> applyFilter(TaskQuery query) async {
    _query = query;
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => _fetch(_query));
  }

  Future<void> refresh() async {
    final next = await AsyncValue.guard(() => _fetch(_query));
    state = next;
  }

  String? get areaId => _query.areaId;

  Future<void> setAreaFilter(String? areaId) =>
      applyFilter(_query.copyWith(areaId: areaId, clearArea: areaId == null));

  Future<void> loadMore() async {
    final current = state.value;
    if (current == null || !current.hasNext || state.isLoading) return;
    final nextQuery = current.query.copyWith(page: current.page + 1);
    final res = await _repo.listTasks(nextQuery);
    if (res is ApiSuccess<Paged<PlannerTask>>) {
      state = AsyncData(current.copyWith(
        items: [...current.items, ...res.data.items],
        page: res.data.page,
        total: res.data.total,
        hasNext: res.data.hasNext,
      ));
      _query = _query.copyWith(page: 1);
    }
  }

  Future<AppError?> create(TaskDraft draft) async {
    final res = await _repo.createTask(draft);
    if (res is ApiFailure<PlannerTask>) return res.error;
    await refresh();
    return null;
  }

  Future<AppError?> updateTask(String id, Map<String, dynamic> patch) async {
    final res = await _repo.updateTask(id, patch);
    if (res is ApiFailure<PlannerTask>) return res.error;
    _replace(res.dataOrNull!);
    return null;
  }

  Future<AppError?> delete(String id) async {
    final res = await _repo.deleteTask(id);
    if (res is ApiFailure<void>) return res.error;
    final current = state.value;
    if (current != null) {
      state = AsyncData(current.copyWith(
        items: current.items.where((t) => t.id != id).toList(growable: false),
        total: current.total > 0 ? current.total - 1 : 0,
      ));
    }
    return null;
  }

  /// Optimistic completion toggle with rollback on rejection.
  Future<AppError?> toggleComplete(PlannerTask task) async {
    final current = state.value;
    if (current == null) return null;
    final action = task.isDone ? 'reopen' : 'complete';
    final optimistic = _optimisticCopy(task, done: !task.isDone);
    state = AsyncData(current.copyWith(
      items: current.items
          .map((t) => t.id == task.id ? optimistic : t)
          .toList(growable: false),
    ));
    final res = await _repo.runTaskAction(task.id, action);
    if (res is ApiSuccess<PlannerTask>) {
      _replace(res.data, fallback: optimistic);
      return null;
    }
    // Rollback.
    state = AsyncData(current);
    return (res as ApiFailure<PlannerTask>).error;
  }

  PlannerTask _optimisticCopy(PlannerTask t, {required bool done}) =>
      PlannerTask(
        id: t.id,
        title: t.title,
        description: t.description,
        status: done ? TaskStatus.done : TaskStatus.todo,
        priority: t.priority,
        startDate: t.startDate,
        dueDate: t.dueDate,
        completedAt: done ? DateTime.now() : null,
        estimatedMinutes: t.estimatedMinutes,
        actualMinutes: t.actualMinutes,
        projectId: t.projectId,
        projectName: t.projectName,
        projectNodeId: t.projectNodeId,
        goalId: t.goalId,
        parentTaskId: t.parentTaskId,
        parentTaskTitle: t.parentTaskTitle,
        tagIds: t.tagIds,
        categoryId: t.categoryId,
        categoryName: t.categoryName,
        isOverdue: t.isOverdue,
        subtasksCount: t.subtasksCount,
        createdAt: t.createdAt,
        updatedAt: t.updatedAt,
      );

  void _replace(PlannerTask updated, {PlannerTask? fallback}) {
    final current = state.value;
    if (current == null) return;
    final exists = current.items.any((t) => t.id == updated.id);
    state = AsyncData(current.copyWith(
      items: exists
          ? current.items
              .map((t) => t.id == updated.id ? updated : t)
              .toList(growable: false)
          : current.items,
    ));
  }
}

/// Completion toggle usable from any screen (Overview, My Day, Tasks) without
/// duplicating optimistic-update logic. Refreshes today/overdue caches too.
Future<AppError?> toggleTaskCompletion(WidgetRef ref, PlannerTask task) async {
  final AppError? error;
  final controller = ref.read(tasksControllerProvider.notifier);
  if (ref.read(tasksControllerProvider).hasValue) {
    error = await controller.toggleComplete(task);
  } else {
    final res = await ref
        .read(plannerRepositoryProvider)
        .runTaskAction(task.id, task.isDone ? 'reopen' : 'complete');
    error = res.errorOrNull;
  }
  if (error == null) {
    ref.invalidate(todayTasksProvider);
    ref.invalidate(overdueTasksProvider);
  }
  return error;
}

final tasksControllerProvider =
    AsyncNotifierProvider<TasksController, TaskListState>(TasksController.new);

/// Today's tasks for Overview and My Day. Separate cache from the Tasks view.
final todayTasksProvider =
    FutureProvider.autoDispose<List<PlannerTask>>((ref) async {
  ref.watch(sessionEpochProvider);
  final res = await ref.read(plannerRepositoryProvider).todayTasks();
  return switch (res) {
    ApiSuccess(:final data) => data,
    ApiFailure(:final error) => throw error,
  };
});

final overdueTasksProvider =
    FutureProvider.autoDispose<List<PlannerTask>>((ref) async {
  ref.watch(sessionEpochProvider);
  final res = await ref.read(plannerRepositoryProvider).overdueTasks();
  return switch (res) {
    ApiSuccess(:final data) => data,
    ApiFailure(:final error) => throw error,
  };
});
