import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_result.dart';
import '../../../core/errors/app_error.dart';
import '../../auth/presentation/auth_controller.dart';
import '../domain/calendar_event.dart';
import '../domain/time_block.dart';
import 'tasks_controller.dart' show plannerRepositoryProvider;

class CalendarRange {
  const CalendarRange({required this.start, required this.end, this.areaId});
  final DateTime start;
  final DateTime end;
  final String? areaId;

  CalendarRange withArea(String? areaId) =>
      CalendarRange(start: start, end: end, areaId: areaId);

  @override
  bool operator ==(Object other) =>
      other is CalendarRange &&
      start == other.start &&
      end == other.end &&
      areaId == other.areaId;
  @override
  int get hashCode => Object.hash(start, end, areaId);
}

class CalendarData {
  const CalendarData({required this.events, required this.timeBlocks});
  final List<CalendarEvent> events;
  final List<TimeBlock> timeBlocks;
}

final calendarDataProvider = FutureProvider.autoDispose
    .family<CalendarData, CalendarRange>((ref, range) async {
  ref.watch(sessionEpochProvider);
  final repo = ref.watch(plannerRepositoryProvider);
  final eventsRes = await repo.listCalendarEvents(
      start: range.start, end: range.end, areaId: range.areaId);
  final blocksRes = await repo.listTimeBlocks();
  if (eventsRes is ApiFailure<List<CalendarEvent>>) throw eventsRes.error;
  if (blocksRes is ApiFailure<List<TimeBlock>>) throw blocksRes.error;
  // Copy before sorting: repository lists may be unmodifiable.
  final events = [...(eventsRes as ApiSuccess<List<CalendarEvent>>).data];
  final blocks = (blocksRes as ApiSuccess<List<TimeBlock>>).data.where((b) {
    final s = b.start;
    final e = b.end;
    if (s == null || e == null) return false;
    return s.isBefore(range.end) && e.isAfter(range.start);
  }).toList(growable: false)
    ..sort(
        (a, b) => (a.start ?? DateTime(0)).compareTo(b.start ?? DateTime(0)));
  events.sort(
      (a, b) => (a.start ?? DateTime(0)).compareTo(b.start ?? DateTime(0)));
  return CalendarData(events: events, timeBlocks: blocks);
});

Future<AppError?> saveCalendarEvent(
  WidgetRef ref, {
  String? id,
  required CalendarEventDraft draft,
}) async {
  final repo = ref.read(plannerRepositoryProvider);
  final res = id == null
      ? await repo.createCalendarEvent(draft)
      : await repo.updateCalendarEvent(id, draft.toJson());
  if (res is ApiFailure<CalendarEvent>) return res.error;
  ref.invalidate(calendarDataProvider);
  return null;
}

Future<AppError?> removeCalendarEvent(WidgetRef ref, String id) async {
  final res = await ref.read(plannerRepositoryProvider).deleteCalendarEvent(id);
  if (res is ApiFailure<void>) return res.error;
  ref.invalidate(calendarDataProvider);
  return null;
}

Future<AppError?> saveTimeBlock(
  WidgetRef ref, {
  String? id,
  required TimeBlockDraft draft,
}) async {
  final repo = ref.read(plannerRepositoryProvider);
  final res = id == null
      ? await repo.createTimeBlock(draft)
      : await repo.updateTimeBlock(id, draft.toUpdateJson());
  if (res is ApiFailure<TimeBlock>) return res.error;
  ref.invalidate(calendarDataProvider);
  return null;
}

Future<AppError?> removeTimeBlock(WidgetRef ref, String id) async {
  final res = await ref.read(plannerRepositoryProvider).deleteTimeBlock(id);
  if (res is ApiFailure<void>) return res.error;
  ref.invalidate(calendarDataProvider);
  return null;
}
