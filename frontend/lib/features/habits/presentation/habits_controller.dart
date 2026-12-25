import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_result.dart';
import '../../../core/errors/app_error.dart';
import '../../auth/presentation/auth_controller.dart';
import '../data/habits_repository.dart';
import '../domain/habit.dart';

class HabitListState {
  const HabitListState({required this.items, required this.total});

  final List<Habit> items;
  final int total;
}

/// Server state for the Habits list.
class HabitsController extends AsyncNotifier<HabitListState> {
  String? _areaId;

  String? get areaId => _areaId;

  @override
  Future<HabitListState> build() async {
    ref.watch(sessionEpochProvider);
    return _fetch();
  }

  Future<HabitListState> _fetch() async {
    final res =
        await ref.read(habitsRepositoryProvider).listHabits(areaId: _areaId);
    switch (res) {
      case ApiSuccess(:final data):
        return HabitListState(items: data.items, total: data.total);
      case ApiFailure(:final error):
        throw error;
    }
  }

  Future<void> refresh() async {
    state = await AsyncValue.guard(_fetch);
  }

  Future<void> setAreaFilter(String? areaId) async {
    _areaId = areaId;
    state = const AsyncLoading();
    state = await AsyncValue.guard(_fetch);
  }
}

final habitsControllerProvider =
    AsyncNotifierProvider<HabitsController, HabitListState>(
        HabitsController.new);

/// `GET /habits/due_today/`.
final dueTodayProvider = FutureProvider.autoDispose<DueToday>((ref) async {
  ref.watch(sessionEpochProvider);
  final res = await ref.read(habitsRepositoryProvider).dueToday();
  switch (res) {
    case ApiSuccess(:final data):
      return data;
    case ApiFailure(:final error):
      throw error;
  }
});

/// Detail panel data: backend statistics plus completion history.
class HabitDetailData {
  const HabitDetailData(
      {required this.statistics, this.completions = const []});

  final HabitStatistics statistics;
  final List<HabitCompletion> completions;
}

final habitDetailProvider = FutureProvider.autoDispose
    .family<HabitDetailData, String>((ref, habitId) async {
  ref.watch(sessionEpochProvider);
  final repo = ref.read(habitsRepositoryProvider);
  final statsRes = await repo.habitStatistics(habitId);
  final HabitStatistics statistics;
  switch (statsRes) {
    case ApiSuccess(:final data):
      statistics = data;
    case ApiFailure(:final error):
      throw error;
  }
  final completionsRes = await repo.habitCompletions(habitId);
  final List<HabitCompletion> completions;
  switch (completionsRes) {
    case ApiSuccess(:final data):
      completions = data.items;
    case ApiFailure(:final error):
      throw error;
  }
  return HabitDetailData(statistics: statistics, completions: completions);
});

// Habit mutations -------------------------------------------------------------

Future<AppError?> saveHabit(
  WidgetRef ref, {
  Habit? existing,
  required HabitDraft draft,
}) async {
  final repo = ref.read(habitsRepositoryProvider);
  final res = existing == null
      ? await repo.createHabit(draft)
      : await repo.updateHabit(existing.id, draft.toJson());
  if (res.errorOrNull != null) return res.errorOrNull;
  if (existing != null) ref.invalidate(habitDetailProvider(existing.id));
  ref.invalidate(dueTodayProvider);
  await ref.read(habitsControllerProvider.notifier).refresh();
  return null;
}

Future<AppError?> deleteHabit(WidgetRef ref, String id) async {
  final res = await ref.read(habitsRepositoryProvider).deleteHabit(id);
  if (res.errorOrNull != null) return res.errorOrNull;
  ref.invalidate(dueTodayProvider);
  await ref.read(habitsControllerProvider.notifier).refresh();
  return null;
}

Future<AppError?> runHabitAction(
    WidgetRef ref, String habitId, String action) async {
  final res =
      await ref.read(habitsRepositoryProvider).runHabitAction(habitId, action);
  if (res.errorOrNull != null) return res.errorOrNull;
  ref.invalidate(dueTodayProvider);
  ref.invalidate(habitDetailProvider(habitId));
  await ref.read(habitsControllerProvider.notifier).refresh();
  return null;
}

Future<AppError?> completeHabit(WidgetRef ref, String habitId,
    {String notes = ''}) async {
  final res = await ref
      .read(habitsRepositoryProvider)
      .completeHabit(habitId, date: DateTime.now(), notes: notes);
  if (res.errorOrNull != null) return res.errorOrNull;
  ref.invalidate(dueTodayProvider);
  ref.invalidate(habitDetailProvider(habitId));
  await ref.read(habitsControllerProvider.notifier).refresh();
  return null;
}

Future<AppError?> skipHabit(WidgetRef ref, String habitId,
    {String notes = ''}) async {
  final res = await ref
      .read(habitsRepositoryProvider)
      .skipHabit(habitId, date: DateTime.now(), notes: notes);
  if (res.errorOrNull != null) return res.errorOrNull;
  ref.invalidate(dueTodayProvider);
  ref.invalidate(habitDetailProvider(habitId));
  await ref.read(habitsControllerProvider.notifier).refresh();
  return null;
}
