import 'package:dio/dio.dart';

import '../../../core/api/api_client.dart';
import '../../../core/api/api_result.dart';
import '../../../core/config/env.dart';
import '../../../core/errors/app_error.dart';
import '../domain/calendar_event.dart';
import '../domain/planner_task.dart';
import '../domain/time_block.dart';

class TaskQuery {
  const TaskQuery({
    this.search,
    this.statuses = const [],
    this.priorities = const [],
    this.dueBefore,
    this.dueAfter,
    this.projectId,
    this.areaId,
    this.ordering,
    this.page = 1,
    this.pageSize = 20,
  });

  final String? search;
  final List<TaskStatus> statuses;
  final List<TaskPriority> priorities;
  final DateTime? dueBefore;
  final DateTime? dueAfter;
  final String? projectId;
  final String? areaId;

  /// Backend ordering terms, e.g. `due_date`, `-priority`, `-created_at`.
  final String? ordering;
  final int page;
  final int pageSize;

  TaskQuery copyWith({
    String? search,
    bool clearSearch = false,
    List<TaskStatus>? statuses,
    List<TaskPriority>? priorities,
    String? ordering,
    int? page,
    String? areaId,
    bool clearArea = false,
  }) =>
      TaskQuery(
        search: clearSearch ? null : (search ?? this.search),
        statuses: statuses ?? this.statuses,
        priorities: priorities ?? this.priorities,
        dueBefore: dueBefore,
        dueAfter: dueAfter,
        projectId: projectId,
        areaId: clearArea ? null : (areaId ?? this.areaId),
        ordering: ordering ?? this.ordering,
        page: page ?? this.page,
        pageSize: pageSize,
      );

  Map<String, dynamic> toQuery() => {
        if (search != null && search!.trim().isNotEmpty)
          'search': search!.trim(),
        if (statuses.isNotEmpty) 'status': statuses.map((e) => e.wire).toList(),
        if (priorities.isNotEmpty)
          'priority': priorities.map((e) => e.wire).toList(),
        if (dueBefore != null)
          'due_before': dueBefore!.toUtc().toIso8601String(),
        if (dueAfter != null) 'due_after': dueAfter!.toUtc().toIso8601String(),
        if (projectId != null) 'project_id': projectId,
        if (areaId != null) 'area': areaId,
        if (ordering != null && ordering!.isNotEmpty) 'ordering': ordering,
        'page': page,
        'page_size': clampPageSize(pageSize),
      };
}

class PlannerRepository {
  PlannerRepository(this._api);
  final ApiClient _api;

  Future<ApiResult<Paged<PlannerTask>>> listTasks(TaskQuery query,
      {CancelToken? cancelToken}) {
    return _api.get<Paged<PlannerTask>>(
      ApiPaths.tasks,
      query: query.toQuery(),
      cancelToken: cancelToken,
      decode: (data) => Paged.fromJson<PlannerTask>(
        Map<String, dynamic>.from(data as Map),
        PlannerTask.fromJson,
      ),
    );
  }

  Future<ApiResult<PlannerTask>> getTask(String id) => _api.get<PlannerTask>(
        '${ApiPaths.tasks}$id/',
        decode: (d) =>
            PlannerTask.fromJson(Map<String, dynamic>.from(d as Map)),
      );

  Future<ApiResult<PlannerTask>> createTask(TaskDraft draft) =>
      _api.post<PlannerTask>(
        ApiPaths.tasks,
        body: draft.toJson(),
        decode: (d) =>
            PlannerTask.fromJson(Map<String, dynamic>.from(d as Map)),
      );

  Future<ApiResult<PlannerTask>> updateTask(
          String id, Map<String, dynamic> patch) =>
      _api.patch<PlannerTask>(
        '${ApiPaths.tasks}$id/',
        body: patch,
        decode: (d) =>
            PlannerTask.fromJson(Map<String, dynamic>.from(d as Map)),
      );

  Future<ApiResult<void>> deleteTask(String id) => _api.delete<void>(
        '${ApiPaths.tasks}$id/',
        decode: (_) {},
      );

  Future<ApiResult<PlannerTask>> runTaskAction(String id, String action) =>
      _api.post<PlannerTask>(
        '${ApiPaths.tasks}$id/$action/',
        decode: (d) =>
            PlannerTask.fromJson(Map<String, dynamic>.from(d as Map)),
      );

  Future<ApiResult<List<PlannerTask>>> todayTasks() => _fetchTaskCollection(
        '${ApiPaths.tasks}today/',
      );

  Future<ApiResult<List<PlannerTask>>> overdueTasks() => _fetchTaskCollection(
        '${ApiPaths.tasks}overdue/',
      );

  /// `today/` and `overdue/` are collection actions; tolerate page or list shape.
  Future<ApiResult<List<PlannerTask>>> _fetchTaskCollection(String path) {
    return _api.get<List<PlannerTask>>(
      path,
      decode: (data) {
        if (data is Map) {
          final paged = Paged.fromJson<PlannerTask>(
            Map<String, dynamic>.from(data),
            PlannerTask.fromJson,
          );
          return paged.items;
        }
        return parseList<PlannerTask>(data, PlannerTask.fromJson);
      },
    );
  }

  Future<ApiResult<void>> startTimer({String? taskId, String? description}) =>
      _api.post<void>(
        '${ApiPaths.timeEntries}start_timer/',
        body: {
          if (taskId != null) 'task_id': taskId,
          if (description != null && description.isNotEmpty)
            'description': description,
        },
        decode: (_) {},
      );

  Future<ApiResult<void>> stopTimer() => _api.post<void>(
        '${ApiPaths.timeEntries}stop_timer/',
        decode: (_) {},
      );

  Future<ApiResult<Map<String, dynamic>>> runningTimer() =>
      _api.get<Map<String, dynamic>>(
        '${ApiPaths.timeEntries}running_timer/',
        decode: (d) => Map<String, dynamic>.from(d as Map),
      );

  Future<ApiResult<List<CalendarEvent>>> listCalendarEvents({
    required DateTime start,
    required DateTime end,
    String? areaId,
    CancelToken? cancelToken,
  }) {
    return _api.get<List<CalendarEvent>>(
      ApiPaths.calendar,
      query: {
        'start': start.toUtc().toIso8601String(),
        'end': end.toUtc().toIso8601String(),
        if (areaId != null) 'area': areaId,
      },
      cancelToken: cancelToken,
      decode: (data) {
        if (data is Map) {
          final paged = Paged.fromJson<CalendarEvent>(
            Map<String, dynamic>.from(data),
            CalendarEvent.fromJson,
          );
          return paged.items;
        }
        return parseList<CalendarEvent>(data, CalendarEvent.fromJson);
      },
    );
  }

  Future<ApiResult<CalendarEvent>> createCalendarEvent(
          CalendarEventDraft draft) =>
      _api.post<CalendarEvent>(
        ApiPaths.calendar,
        body: draft.toJson(),
        decode: (d) =>
            CalendarEvent.fromJson(Map<String, dynamic>.from(d as Map)),
      );

  Future<ApiResult<CalendarEvent>> updateCalendarEvent(
          String id, Map<String, dynamic> patch) =>
      _api.patch<CalendarEvent>(
        '${ApiPaths.calendar}$id/',
        body: patch,
        decode: (d) =>
            CalendarEvent.fromJson(Map<String, dynamic>.from(d as Map)),
      );

  Future<ApiResult<void>> deleteCalendarEvent(String id) => _api.delete<void>(
        '${ApiPaths.calendar}$id/',
        decode: (_) {},
      );

  Future<ApiResult<List<TimeBlock>>> listTimeBlocks(
      {CancelToken? cancelToken}) {
    return _api.get<List<TimeBlock>>(
      ApiPaths.timeBlocks,
      cancelToken: cancelToken,
      decode: (data) {
        if (data is Map) {
          final paged = Paged.fromJson<TimeBlock>(
            Map<String, dynamic>.from(data),
            TimeBlock.fromJson,
          );
          return paged.items;
        }
        return parseList<TimeBlock>(data, TimeBlock.fromJson);
      },
    );
  }

  Future<ApiResult<TimeBlock>> createTimeBlock(TimeBlockDraft draft) =>
      _api.post<TimeBlock>(
        ApiPaths.timeBlocks,
        body: draft.toCreateJson(),
        decode: (d) => TimeBlock.fromJson(Map<String, dynamic>.from(d as Map)),
      );

  Future<ApiResult<TimeBlock>> updateTimeBlock(
          String id, Map<String, dynamic> patch) =>
      _api.patch<TimeBlock>(
        '${ApiPaths.timeBlocks}$id/',
        body: patch,
        decode: (d) => TimeBlock.fromJson(Map<String, dynamic>.from(d as Map)),
      );

  Future<ApiResult<void>> deleteTimeBlock(String id) => _api.delete<void>(
        '${ApiPaths.timeBlocks}$id/',
        decode: (_) {},
      );
}

/// Convenience for screens: maps a repository failure to a typed error.
AppError? failureOf(ApiResult<dynamic> result) => result.errorOrNull;
