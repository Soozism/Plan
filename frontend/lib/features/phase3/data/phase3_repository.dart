import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/api/api_result.dart';
import '../../../core/api/decode_helpers.dart';
import '../../../core/config/env.dart';
import '../../../core/di/providers.dart';
import '../../../core/utils/parsing.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../relations/presentation/relations_providers.dart';
import '../domain/phase3.dart';

final phase3RepositoryProvider = Provider<Phase3Repository>(
  (ref) => Phase3Repository(ref.watch(apiClientProvider)),
);

/// Phase-3 API. Paths live in [ApiPaths]; parsing is tolerant and
/// every read has a client-side fallback from existing endpoints so a
/// missing parallel-backend route degrades to real data, not an error
/// page. Nullable client only so widget tests can subclass with a fake.
class Phase3Repository {
  Phase3Repository(this._api);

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

  Future<ApiResult<void>> _patch(String path, Map<String, dynamic> body) =>
      _client.patch<void>(path, body: body, decode: (_) {});

  // -- 18 · Gantt -------------------------------------------------------------

  Future<ApiResult<GanttData>> gantt() async {
    final res = await _client.get<GanttData>(
      ApiPaths.plannerGantt,
      decode: GanttData.fromData,
    );
    if (res case ApiSuccess(:final data) when !data.isEmpty) return res;
    // Fallback: bars from existing project/goal/task dates.
    final projects = await _listOrEmpty(ApiPaths.projects);
    final goals = await _listOrEmpty(ApiPaths.goals);
    final tasks = await _listOrEmpty(ApiPaths.tasks);
    final deps = await _listOrEmpty(ApiPaths.taskDependencies);
    final fallback = GanttData.fromExisting(
      projects: projects,
      goals: goals,
      tasks: tasks,
      dependencies: deps,
    );
    if (!fallback.isEmpty) return ApiSuccess(fallback);
    return res;
  }

  /// Drag-shift one bar (and optionally its dependents). Each kind
  /// PATCHes its own collection's start/due dates.
  Future<ApiResult<void>> shiftBar(GanttBar bar, int days) {
    final shifted = bar.shifted(days);
    final path = switch (bar.kind) {
      GanttKind.project => ApiPaths.projects,
      GanttKind.goal => ApiPaths.goals,
      _ => ApiPaths.tasks,
    };
    return _patch('$path${bar.id}/', {
      'start_date': formatApiDate(shifted.start),
      if (bar.kind == GanttKind.task)
        'due_date': formatApiDateTime(DateTime(
            shifted.end.year, shifted.end.month, shifted.end.day, 23, 59))
      else
        'target_date': formatApiDate(shifted.end),
    });
  }

  Future<ApiResult<void>> shiftBars(List<GanttBar> bars, int days) async {
    for (final bar in bars) {
      final res = await shiftBar(bar, days);
      if (res case ApiFailure()) return res;
    }
    return const ApiSuccess(null);
  }

  // -- 19 · Hourly blocks + capacity ------------------------------------------

  Future<ApiResult<List<Map<String, dynamic>>>> timeBlocksRaw(
          DateTime from, DateTime to) =>
      _client.get<List<Map<String, dynamic>>>(
        ApiPaths.timeBlocks,
        query: {
          'start': formatApiDateTime(from),
          'end': formatApiDateTime(to),
          'page_size': 200,
        },
        decode: mapListFromData,
      );

  Future<ApiResult<void>> moveTimeBlock(
          String id, DateTime start, DateTime end) =>
      _patch('${ApiPaths.timeBlocks}$id/', {
        'start': formatApiDateTime(start),
        'end': formatApiDateTime(end),
      });

  Future<ApiResult<void>> createTimeBlock({
    String? taskId,
    String? title,
    required DateTime start,
    required DateTime end,
  }) =>
      _client.post<void>(
        ApiPaths.timeBlocks,
        body: {
          if (taskId != null) 'task_id': taskId,
          if (title != null) 'title': title,
          'start': formatApiDateTime(start),
          'end': formatApiDateTime(end),
        },
        decode: (_) {},
      );

  Future<ApiResult<DayCapacity>> capacity(DateTime date) async {
    final res = await _client.get<DayCapacity>(
      ApiPaths.plannerCapacity,
      query: {'date': formatApiDate(date)},
      decode: (data) {
        // Canonical workload payload is a Jalali week; pick the day.
        final map = mapFromData(data);
        final days = map['days'];
        if (days is List) {
          for (final d in days.whereType<Map>()) {
            final day = Map<String, dynamic>.from(d);
            if ((day['date'] ?? '').toString() == formatApiDate(date)) {
              return DayCapacity.fromJson(day, fallback: date);
            }
          }
        }
        return DayCapacity.fromJson(map, fallback: date);
      },
    );
    if (res case ApiSuccess()) return res;
    // Fallback: planned minutes from tasks due that day.
    final tasks = await _listOrEmpty(ApiPaths.tasks);
    var planned = 0;
    for (final t in tasks) {
      final due = parseApiDateTime(t['due_date']);
      if (due == null) continue;
      if (due.year == date.year &&
          due.month == date.month &&
          due.day == date.day) {
        planned += intOrNull(t['estimated_minutes']) ?? 60;
      }
    }
    return ApiSuccess(DayCapacity(date: date, plannedMinutes: planned));
  }

  // -- 20/41/42 · Goal tree, KPI, KR check-in ---------------------------------

  Future<ApiResult<GoalTree>> goalTree() async {
    final res = await _client.get<GoalTree>(
      ApiPaths.goalsTree,
      decode: GoalTree.fromData,
    );
    if (res case ApiSuccess(:final data) when !data.isEmpty) return res;
    final goals = await _listOrEmpty(ApiPaths.goals);
    final fallback = GoalTree.fromFlatGoals(goals);
    if (!fallback.isEmpty) return ApiSuccess(fallback);
    return res;
  }

  Future<ApiResult<List<StandingKpi>>> standingKpis({String? areaId}) async {
    final res = await _client.get<List<StandingKpi>>(
      ApiPaths.standingKpis,
      query: {if (areaId != null) 'area_id': areaId, 'page_size': 100},
      decode: (data) =>
          mapListFromData(data).map(StandingKpi.fromJson).toList(),
    );
    if (res case ApiSuccess()) return res;
    // Fallback: standing goals (goal_type standing/kpi) read as KPIs.
    final goals = await _listOrEmpty(ApiPaths.goals);
    return ApiSuccess([
      for (final g in goals)
        if ((g['goal_type'] ?? g['kind'] ?? '')
                .toString()
                .contains('standing') ||
            (g['is_standing'] == true))
          StandingKpi.fromJson(g),
    ]);
  }

  Future<ApiResult<StandingKpi>> createStandingKpi(StandingKpi kpi) =>
      _client.post<StandingKpi>(
        ApiPaths.standingKpis,
        body: kpi.toJson(),
        decode: (data) => StandingKpi.fromJson(mapFromData(data)),
      );

  Future<ApiResult<void>> krCheckIn(
    String keyResultId, {
    required double value,
    required double confidence,
    String note = '',
  }) async {
    final res = await _client.post<void>(
      ApiPaths.keyResultCheckins(keyResultId),
      body: {'current_value': value, 'confidence': confidence, 'note': note},
      decode: (_) {},
    );
    if (res case ApiSuccess()) return res;
    // Fallback: existing KR progress endpoint shape.
    return _patch('${ApiPaths.keyResults}$keyResultId/', {
      'current_value': value,
      'confidence': confidence,
    });
  }

  // -- 23 · Local graph ---------------------------------------------------------

  Future<ApiResult<LocalGraph>> localGraph({
    required String entityType,
    required String entityId,
    int depth = 2,
  }) async {
    final res = await _client.get<LocalGraph>(
      ApiPaths.relationsGraph,
      query: {
        'entity_type': entityType,
        'entity_id': entityId,
        'depth': depth,
      },
      decode: (data) =>
          LocalGraph.fromData(data, centerType: entityType, centerId: entityId),
    );
    if (res case ApiSuccess(:final data) when !data.isEmpty) return res;
    // Fallback: phase-1 links (depth 1) around the entity.
    final links = await _client.get<List<Map<String, dynamic>>>(
      ApiPaths.relationsLinks,
      query: {
        'entity_type': entityType,
        'entity_id': entityId,
        'page_size': 100
      },
      decode: mapListFromData,
    );
    final rows = switch (links) {
      ApiSuccess(:final data) => data,
      ApiFailure() => const <Map<String, dynamic>>[],
    };
    final neighbors =
        <({String type, String id, String title, String relation})>[];
    for (final j in rows) {
      final isSource = (j['source_id'] ?? '').toString() == entityId;
      final type =
          (isSource ? j['target_type'] : j['source_type'] ?? '').toString();
      final id = (isSource ? j['target_id'] : j['source_id'] ?? '').toString();
      final title =
          (isSource ? j['target_title'] : j['source_title'] ?? '').toString();
      if (id.isEmpty || id == entityId) continue;
      neighbors.add((
        type: type.isEmpty ? 'other' : type,
        id: id,
        title: title,
        relation: (j['relation_type'] ?? '').toString(),
      ));
    }
    return ApiSuccess(LocalGraph.fromLinks(
      centerType: entityType,
      centerId: entityId,
      centerTitle: '',
      neighbors: neighbors,
    ));
  }

  // -- 26 · Daily page ----------------------------------------------------------

  Future<ApiResult<DailyPageData>> dailyPage(DateTime date) async {
    final res = await _client.get<DailyPageData>(
      ApiPaths.plannerDailyPage,
      query: {'date': formatApiDate(date)},
      decode: (data) => DailyPageData.fromData(data, date: date),
    );
    if (res case ApiSuccess()) return res;
    // Fallback: assemble from tasks/blocks/events due that day.
    bool sameDay(DateTime? d) =>
        d != null &&
        d.year == date.year &&
        d.month == date.month &&
        d.day == date.day;
    final tasks = await _listOrEmpty(ApiPaths.tasks);
    final blocks = await _listOrEmpty(ApiPaths.timeBlocks);
    final events = await _listOrEmpty(ApiPaths.calendar);
    return ApiSuccess(DailyPageData(
      date: date,
      tasks: [
        for (final t in tasks)
          if (sameDay(parseApiDateTime(t['due_date'])))
            DailyEntry.fromJson(t, 'task'),
      ],
      blocks: [
        for (final b in blocks)
          if (sameDay(parseApiDateTime(b['start'])))
            DailyEntry.fromJson(b, 'block'),
      ],
      events: [
        for (final e in events)
          if (sameDay(parseApiDateTime(e['start'])))
            DailyEntry.fromJson(e, 'event'),
      ],
    ));
  }

  Future<ApiResult<void>> saveJournal(DateTime date, String text) =>
      _client.post<void>(
        ApiPaths.plannerDailyPage,
        body: {'date': formatApiDate(date), 'journal': text},
        decode: (_) {},
      );

  // -- 27 · Area balance ----------------------------------------------------------

  Future<ApiResult<List<AreaBalance>>> areaBalance() async {
    final res = await _client.get<List<AreaBalance>>(
      ApiPaths.areasBalance,
      decode: areaBalanceFromData,
    );
    if (res case ApiSuccess(:final data) when data.isNotEmpty) return res;
    // Fallback: area rollup counts already on /core/areas/.
    final areas = await _listOrEmpty(ApiPaths.areas);
    return ApiSuccess(normalizeAreaBalance([
      for (final a in areas)
        AreaBalance(
          areaId: (a['id'] ?? '').toString(),
          name: (a['name'] ?? '').toString(),
          color: (a['color'] ?? '').toString(),
          activityCount: () {
            final counts = a['counts'];
            if (counts is Map) {
              return counts.values
                  .fold(0, (sum, v) => sum + (intOrNull(v) ?? 0));
            }
            return intOrNull(a['entity_count']) ?? 0;
          }(),
        ),
    ]));
  }

  // -- 30 · Rituals ---------------------------------------------------------------

  Future<ApiResult<RitualData>> morningRitual(DateTime date) => _ritual(date);

  Future<ApiResult<RitualData>> eveningRitual(DateTime date) => _ritual(date);

  Future<ApiResult<RitualData>> _ritual(DateTime date) async {
    final res = await _client.get<RitualData>(
      ApiPaths.rituals,
      query: {'date': formatApiDate(date)},
      decode: RitualData.fromData,
    );
    if (res case ApiSuccess(:final data) when data.candidates.isNotEmpty) {
      return res;
    }
    // Fallback: open tasks due today/tomorrow or rolled, as candidates.
    final tasks = await _listOrEmpty(ApiPaths.tasks);
    final candidates = <RitualCandidate>[];
    final done = <DailyEntry>[];
    for (final t in tasks) {
      final status = (t['status'] ?? '').toString();
      final due = parseApiDateTime(t['due_date']);
      final isToday = due != null &&
          due.year == date.year &&
          due.month == date.month &&
          due.day == date.day;
      if (status == 'done' || status == 'completed') {
        if (isToday) done.add(DailyEntry.fromJson(t, 'task'));
        continue;
      }
      if (status == 'cancelled') continue;
      if (isToday || rolloverCountOf(t) > 0 || status == 'in_progress') {
        candidates.add(RitualCandidate.fromJson(t));
      }
    }
    final cap = await capacity(date);
    return ApiSuccess(RitualData(
      candidates: candidates,
      doneToday: done,
      capacity: switch (cap) {
        ApiSuccess(:final data) => data,
        ApiFailure() => DayCapacity(date: date),
      },
    ));
  }

  Future<ApiResult<void>> submitMorning(
          DateTime date, List<RitualCandidate> selected) =>
      _client.post<void>(
        ApiPaths.ritualMorning,
        body: {
          'date': formatApiDate(date),
          'task_ids': [for (final c in selected) c.taskId],
          'estimates': {
            for (final c in selected)
              if (c.estimateMinutes != null) c.taskId: c.estimateMinutes,
          },
          'apply': true,
        },
        decode: (_) {},
      );

  Future<ApiResult<void>> submitEvening(
    DateTime date, {
    required List<String> rollOverTaskIds,
    int? energy,
    String note = '',
  }) =>
      _client.post<void>(
        ApiPaths.ritualEvening,
        body: {
          'date': formatApiDate(date),
          'rollover_task_ids': rollOverTaskIds,
          if (energy != null) 'energy': energy,
          'note': note,
        },
        decode: (_) {},
      );

  // -- 31 · Schedule proposal ------------------------------------------------------

  Future<ApiResult<ScheduleProposal>> scheduleProposal(DateTime date) async {
    final res = await _client.post<ScheduleProposal>(
      ApiPaths.scheduleProposal,
      body: {
        'from_date': formatApiDate(date),
        'to_date': formatApiDate(date),
        'apply': false,
      },
      decode: ScheduleProposal.fromData,
    );
    if (res case ApiSuccess(:final data) when data.blocks.isNotEmpty) {
      return res;
    }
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
      if (!isToday && status != 'in_progress') continue;
      open.add((
        id: (t['id'] ?? '').toString(),
        title: (t['title'] ?? '').toString(),
        estimateMinutes: intOrNull(t['estimated_minutes']) ?? 60,
        due: due,
      ));
    }
    return ApiSuccess(ScheduleProposal.packLocally(open, day: date));
  }

  Future<ApiResult<void>> decideProposalBlock(
      ProposedBlock block, ProposalDecision decision) async {
    // Proposals are not persisted server-side (apply=false preview):
    // accepting materializes a real time block, rejecting is local.
    if (decision == ProposalDecision.accepted) {
      return createTimeBlock(
        taskId: block.taskId.isEmpty ? null : block.taskId,
        title: block.title,
        start: block.start,
        end: block.end,
      );
    }
    return const ApiSuccess(null);
  }

  // -- 32 · Workload -----------------------------------------------------------------

  Future<ApiResult<WorkloadData>> workload(DateTime anchor) async {
    final res = await _client.get<WorkloadData>(
      ApiPaths.plannerWorkload,
      query: {'date': formatApiDate(anchor)},
      decode: (data) => WorkloadData.fromData(data, anchor: anchor),
    );
    if (res case ApiSuccess(:final data) when data.days.isNotEmpty) return res;
    final tasks = await _listOrEmpty(ApiPaths.tasks);
    return ApiSuccess(WorkloadData.fromTaskEstimates(
      [
        for (final t in tasks)
          (
            due: parseApiDateTime(t['due_date']),
            estimateMinutes: intOrNull(t['estimated_minutes']),
            done: t['status'] == 'done' || t['status'] == 'completed',
          ),
      ],
      anchor: anchor,
    ));
  }

  // -- 34 · Recurring tasks ------------------------------------------------------------

  Future<ApiResult<List<RecurringTaskRule>>> recurringTasks() async {
    final res = await _client.get<List<RecurringTaskRule>>(
      ApiPaths.plannerRecurringTasks,
      query: {'page_size': 100},
      decode: (data) =>
          mapListFromData(data).map(RecurringTaskRule.fromJson).toList(),
    );
    if (res case ApiSuccess()) return res;
    // Fallback: tasks carrying a recurrence rule.
    final tasks = await _listOrEmpty(ApiPaths.tasks);
    return ApiSuccess([
      for (final t in tasks)
        if ((t['recurrence_rule'] ?? t['rrule'] ?? '').toString().isNotEmpty)
          RecurringTaskRule.fromJson(t),
    ]);
  }

  Future<ApiResult<RecurringTaskRule>> createRecurringTask(
          RecurringTaskRule rule) =>
      _client.post<RecurringTaskRule>(
        ApiPaths.plannerRecurringTasks,
        body: rule.toJson(),
        decode: (data) => RecurringTaskRule.fromJson(mapFromData(data)),
      );

  Future<ApiResult<void>> setOccurrenceStatus(
    String ruleId,
    TaskOccurrence occurrence,
    OccurrenceStatus status,
  ) async {
    final res = await _client.post<void>(
      ApiPaths.plannerOccurrenceStatus,
      body: {
        'source_type': 'recurring_task',
        'source_id': ruleId,
        'occurrence_date': formatApiDate(occurrence.date),
        'status': status == OccurrenceStatus.missed ? 'pending' : status.name,
      },
      decode: (_) {},
    );
    if (res case ApiSuccess()) return res;
    final taskId = occurrence.taskId;
    if (taskId != null && taskId.isNotEmpty) {
      return _patch('${ApiPaths.tasks}$taskId/', {
        'status': switch (status) {
          OccurrenceStatus.done => 'done',
          OccurrenceStatus.skipped => 'cancelled',
          _ => 'todo',
        },
      });
    }
    return res;
  }

  // -- 37 · Project health ---------------------------------------------------------------

  Future<ApiResult<List<HealthCheckin>>> projectHealth(String projectId) async {
    final res = await _client.get<List<HealthCheckin>>(
      ApiPaths.projectHealthCheckins(projectId),
      query: {'page_size': 100},
      decode: (data) =>
          mapListFromData(data).map(HealthCheckin.fromJson).toList(),
    );
    if (res case ApiSuccess()) return res;
    return const ApiSuccess([]);
  }

  Future<ApiResult<void>> submitProjectHealth(
      String projectId, HealthCheckin checkin) async {
    final res = await _client.post<void>(
      ApiPaths.projectHealthCheckins(projectId),
      body: checkin.toJson(),
      decode: (_) {},
    );
    if (res case ApiSuccess()) return res;
    return _patch('${ApiPaths.projects}$projectId/', {
      'health': checkin.level.name,
    });
  }

  // -- 48/49 · Person events + groups -------------------------------------------------------

  Future<ApiResult<List<PersonEvent>>> personEvents({String? contactId}) async {
    final res = await _client.get<List<PersonEvent>>(
      ApiPaths.peoplePersonEvents,
      query: {'days': 365},
      decode: (data) {
        final map = mapFromData(data);
        final rows = (map['events'] ?? map['triggers']) is List
            ? ((map['events'] ?? map['triggers']) as List)
                .whereType<Map>()
                .map((e) => Map<String, dynamic>.from(e))
                .toList()
            : mapListFromData(data);
        return rows.map(PersonEvent.fromJson).toList();
      },
    );
    if (res case ApiSuccess(:final data)) {
      return ApiSuccess([
        for (final e in data)
          if (contactId == null || e.contactId == contactId) e,
      ]);
    }
    final rows = await _listOrEmpty(ApiPaths.contactEvents,
        query: {if (contactId != null) 'contact_id': contactId});
    return ApiSuccess(rows.map(PersonEvent.fromJson).toList());
  }

  Future<ApiResult<PersonEvent>> createPersonEvent(PersonEvent event) async {
    if (event.contactId.isNotEmpty) {
      final res = await _client.post<PersonEvent>(
        ApiPaths.peopleContactPersonEvents(event.contactId),
        body: event.toJson(),
        decode: (data) => PersonEvent.fromJson(mapFromData(data)),
      );
      if (res.isSuccess) return res;
    }
    return _client.post<PersonEvent>(
      ApiPaths.contactEvents,
      body: {
        ...event.toJson(),
        if (event.date != null) 'start': formatApiDateTime(event.date!),
        if (event.date != null)
          'end': formatApiDateTime(event.date!.add(const Duration(hours: 1))),
      },
      decode: (data) => PersonEvent.fromJson(mapFromData(data)),
    );
  }

  Future<ApiResult<List<ContactGroupInfo>>> contactGroups() async {
    final rows = await _listOrEmpty(ApiPaths.contactGroups);
    return ApiSuccess(rows.map(ContactGroupInfo.fromJson).toList());
  }

  Future<ApiResult<ContactGroupInfo>> createContactGroup(String name) =>
      _client.post<ContactGroupInfo>(
        ApiPaths.contactGroups,
        body: {'name': name.trim()},
        decode: (data) => ContactGroupInfo.fromJson(mapFromData(data)),
      );

  Future<ApiResult<void>> addToGroup(String groupId, String contactId) =>
      _client.post<void>(
        ApiPaths.peopleGroupMembers(groupId),
        body: {
          'contact_ids': [contactId]
        },
        decode: (_) {},
      );

  // -- 50–53 · Envelopes -----------------------------------------------------------------------

  Future<ApiResult<List<Envelope>>> envelopes({String? areaId}) async {
    final res = await _client.get<List<Envelope>>(
      ApiPaths.financeEnvelopes,
      query: {'page_size': 100, if (areaId != null) 'area': areaId},
      decode: (data) => mapListFromData(data).map(Envelope.fromJson).toList(),
    );
    if (res case ApiSuccess(:final data) when data.isNotEmpty) return res;
    // Fallback: phase-2 budgets read as refill envelopes.
    final budgets = await _listOrEmpty(ApiPaths.financeBudgets);
    final fallback = [
      for (final b in budgets)
        Envelope(
          id: (b['id'] ?? '').toString(),
          name: (b['name'] ?? '').toString(),
          balance: (b['funded_amount'] ?? b['amount'] ?? '0').toString(),
          targetAmount: (b['target_amount'] ?? b['amount'])?.toString(),
          currencyCode: (b['currency_code'] ?? 'IRR').toString(),
          goalId: b['goal_id']?.toString(),
          raw: b,
        ),
    ];
    if (fallback.isNotEmpty) return ApiSuccess(fallback);
    return res;
  }

  Future<ApiResult<Envelope>> createEnvelope(Envelope envelope) =>
      _client.post<Envelope>(
        ApiPaths.financeEnvelopes,
        body: envelope.toJson(),
        decode: (data) => Envelope.fromJson(mapFromData(data)),
      );

  Future<ApiResult<UnassignedMoney>> unassigned() async {
    final res = await _client.get<UnassignedMoney>(
      ApiPaths.financeUnassigned,
      decode: UnassignedMoney.fromData,
    );
    if (res case ApiSuccess()) return res;
    final accounts = await _listOrEmpty(ApiPaths.financeAccounts);
    final envs = await envelopes();
    return ApiSuccess(UnassignedMoney.fromBalances(
      accountBalances: [
        for (final a in accounts)
          (a['current_balance'] ?? a['balance'])?.toString(),
      ],
      envelopes: switch (envs) {
        ApiSuccess(:final data) => data,
        ApiFailure() => const [],
      },
    ));
  }

  Future<ApiResult<void>> allocateToEnvelope(
      String envelopeId, int amountRial) async {
    final res = await _client.post<void>(
      ApiPaths.financeEnvelopeAllocate(envelopeId),
      body: {'amount': rialString(amountRial), 'currency_code': 'IRR'},
      decode: (_) {},
    );
    return res;
  }

  Future<ApiResult<void>> coverEnvelope({
    required String targetEnvelopeId,
    required String sourceEnvelopeId,
    required int amountRial,
  }) =>
      _client.post<void>(
        ApiPaths.financeEnvelopeCover(targetEnvelopeId),
        body: {
          'source_envelope_id': sourceEnvelopeId,
          'from_envelope_id': sourceEnvelopeId,
          'amount': rialString(amountRial),
          'currency_code': 'IRR',
        },
        decode: (_) {},
      );

  // -- 58 · Note convert ---------------------------------------------------------------------------

  Future<ApiResult<void>> convertNote(
      String noteId, NoteConvertDraft draft) async {
    final res = await _client.post<void>(
      ApiPaths.noteConvert(noteId),
      body: draft.toJson(),
      decode: (_) {},
    );
    if (res case ApiSuccess()) return res;
    // Fallback: create the target entity through its own collection.
    return switch (draft.kind) {
      ConvertKind.task => _client.post<void>(
          ApiPaths.tasks,
          body: {
            'title': draft.title,
            'description': draft.body,
            if (draft.date != null) 'due_date': formatApiDateTime(draft.date!),
            'status': 'todo',
          },
          decode: (_) {},
        ),
      ConvertKind.project => _client.post<void>(
          ApiPaths.projects,
          body: {
            'title': draft.title,
            'description': draft.body,
            if (draft.date != null) 'target_date': formatApiDate(draft.date!),
          },
          decode: (_) {},
        ),
      ConvertKind.person => _client.post<void>(
          ApiPaths.contacts,
          body: {
            'first_name': draft.title,
            'display_name': draft.title,
            'notes': draft.body,
          },
          decode: (_) {},
        ),
      ConvertKind.expense => _client.post<void>(
          ApiPaths.financeTransactions,
          body: {
            'description': draft.title,
            'amount': rialString(draft.amountRial ?? 0),
            'currency_code': 'IRR',
            'transaction_type': 'expense',
            'date': formatApiDate(draft.date ?? DateTime.now()),
          },
          decode: (_) {},
        ),
    };
  }

  // -- 63 · Capture + inbox ----------------------------------------------------------------------------

  Future<ApiResult<void>> capture(String text, {CaptureKind? kind}) async {
    final suggested = kind ?? suggestCaptureKind(text);
    final res = await _client.post<void>(
      ApiPaths.coreCapture,
      body: {'text': text.trim(), 'kind': suggested.name},
      decode: (_) {},
    );
    if (res case ApiSuccess()) return res;
    // Fallback: an inbox task is the capture of last resort.
    return _client.post<void>(
      ApiPaths.tasks,
      body: {'title': text.trim(), 'status': 'inbox'},
      decode: (_) {},
    );
  }

  Future<ApiResult<List<InboxItem>>> inbox() async {
    final res = await _client.get<List<InboxItem>>(
      ApiPaths.coreInbox,
      query: {'page_size': 100},
      decode: inboxFromData,
    );
    if (res case ApiSuccess(:final data) when data.isNotEmpty) return res;
    // Fallback: inbox-status tasks awaiting triage.
    final tasks =
        await _listOrEmpty(ApiPaths.tasks, query: {'status': 'inbox'});
    final fallback = [
      for (final t in tasks)
        if ((t['status'] ?? '') == 'inbox')
          InboxItem.fromJson({
            'id': t['id'],
            'text': t['title'],
            'created_at': t['created_at'],
          }),
    ];
    if (fallback.isNotEmpty) return ApiSuccess(fallback);
    return res;
  }

  Future<ApiResult<void>> triageInboxItem(
      InboxItem item, CaptureKind kind) async {
    final res = await _client.post<void>(
      ApiPaths.coreInboxItem(item.id),
      body: {'action': 'convert', 'target_type': kind.name, 'kind': kind.name},
      decode: (_) {},
    );
    if (res case ApiSuccess()) return res;
    // Fallback: materialize the classified entity, then clear the
    // inbox task when the item came from one.
    final created = switch (kind) {
      CaptureKind.task ||
      CaptureKind.event =>
        _patch('${ApiPaths.tasks}${item.id}/', {'status': 'todo'}),
      CaptureKind.note => _client.post<void>(
          ApiPaths.notes,
          body: {'title': item.text, 'para_bucket': 'inbox'},
          decode: (_) {},
        ),
      CaptureKind.expense => _client.post<void>(
          ApiPaths.financeTransactions,
          body: {
            'description': item.text,
            'amount': rialString(item.amountRial ?? 0),
            'currency_code': 'IRR',
            'transaction_type': 'expense',
            'date': formatApiDate(DateTime.now()),
          },
          decode: (_) {},
        ),
      CaptureKind.person => _client.post<void>(
          ApiPaths.contacts,
          body: {'first_name': item.text, 'display_name': item.text},
          decode: (_) {},
        ),
      CaptureKind.project => _client.post<void>(
          ApiPaths.projects,
          body: {'title': item.text},
          decode: (_) {},
        ),
    };
    final result = await created;
    if (result case ApiSuccess()
        when kind != CaptureKind.task && kind != CaptureKind.event) {
      // Best-effort: remove the source inbox task if it was one.
      await _client.delete<void>('${ApiPaths.tasks}${item.id}/',
          decode: (_) {});
    }
    return result;
  }

  Future<ApiResult<void>> dismissInboxItem(InboxItem item) async {
    final res = await _client.post<void>(
      ApiPaths.coreInboxItem(item.id),
      body: {'action': 'dismiss'},
      decode: (_) {},
    );
    if (res case ApiSuccess()) return res;
    return _client.delete<void>('${ApiPaths.tasks}${item.id}/', decode: (_) {});
  }
}

// Providers -------------------------------------------------------------------

T _unwrap<T>(ApiResult<T> result) => switch (result) {
      ApiSuccess(:final data) => data,
      ApiFailure(:final error) => throw error,
    };

final ganttProvider = FutureProvider.autoDispose<GanttData>((ref) async {
  ref.watch(sessionEpochProvider);
  return _unwrap(await ref.read(phase3RepositoryProvider).gantt());
});

final capacityProvider =
    FutureProvider.autoDispose.family<DayCapacity, DateTime>((ref, date) async {
  ref.watch(sessionEpochProvider);
  return _unwrap(await ref.read(phase3RepositoryProvider).capacity(date));
});

final goalTreeProvider = FutureProvider.autoDispose<GoalTree>((ref) async {
  ref.watch(sessionEpochProvider);
  return _unwrap(await ref.read(phase3RepositoryProvider).goalTree());
});

final standingKpisProvider =
    FutureProvider.autoDispose<List<StandingKpi>>((ref) async {
  ref.watch(sessionEpochProvider);
  return _unwrap(await ref.read(phase3RepositoryProvider).standingKpis());
});

typedef GraphKey = ({String type, String id});

final localGraphProvider =
    FutureProvider.autoDispose.family<LocalGraph, GraphKey>((ref, key) async {
  ref.watch(sessionEpochProvider);
  return _unwrap(await ref
      .read(phase3RepositoryProvider)
      .localGraph(entityType: key.type, entityId: key.id));
});

final dailyPageProvider = FutureProvider.autoDispose
    .family<DailyPageData, DateTime>((ref, date) async {
  ref.watch(sessionEpochProvider);
  return _unwrap(await ref.read(phase3RepositoryProvider).dailyPage(date));
});

final areaBalanceProvider =
    FutureProvider.autoDispose<List<AreaBalance>>((ref) async {
  ref.watch(sessionEpochProvider);
  return _unwrap(await ref.read(phase3RepositoryProvider).areaBalance());
});

final morningRitualProvider =
    FutureProvider.autoDispose.family<RitualData, DateTime>((ref, date) async {
  ref.watch(sessionEpochProvider);
  return _unwrap(await ref.read(phase3RepositoryProvider).morningRitual(date));
});

final eveningRitualProvider =
    FutureProvider.autoDispose.family<RitualData, DateTime>((ref, date) async {
  ref.watch(sessionEpochProvider);
  return _unwrap(await ref.read(phase3RepositoryProvider).eveningRitual(date));
});

final scheduleProposalProvider = FutureProvider.autoDispose
    .family<ScheduleProposal, DateTime>((ref, date) async {
  ref.watch(sessionEpochProvider);
  return _unwrap(
      await ref.read(phase3RepositoryProvider).scheduleProposal(date));
});

final workloadProvider = FutureProvider.autoDispose
    .family<WorkloadData, DateTime>((ref, anchor) async {
  ref.watch(sessionEpochProvider);
  return _unwrap(await ref.read(phase3RepositoryProvider).workload(anchor));
});

final recurringTasksProvider =
    FutureProvider.autoDispose<List<RecurringTaskRule>>((ref) async {
  ref.watch(sessionEpochProvider);
  return _unwrap(await ref.read(phase3RepositoryProvider).recurringTasks());
});

final projectHealthProvider = FutureProvider.autoDispose
    .family<List<HealthCheckin>, String>((ref, projectId) async {
  ref.watch(sessionEpochProvider);
  return _unwrap(
      await ref.read(phase3RepositoryProvider).projectHealth(projectId));
});

final personEventsProvider = FutureProvider.autoDispose
    .family<List<PersonEvent>, String?>((ref, contactId) async {
  ref.watch(sessionEpochProvider);
  return _unwrap(await ref
      .read(phase3RepositoryProvider)
      .personEvents(contactId: contactId));
});

final contactGroupsProvider =
    FutureProvider.autoDispose<List<ContactGroupInfo>>((ref) async {
  ref.watch(sessionEpochProvider);
  return _unwrap(await ref.read(phase3RepositoryProvider).contactGroups());
});

final envelopesProvider =
    FutureProvider.autoDispose<List<Envelope>>((ref) async {
  ref.watch(sessionEpochProvider);
  final areaId = ref.watch(financeAreaFilterProvider);
  return _unwrap(
      await ref.read(phase3RepositoryProvider).envelopes(areaId: areaId));
});

final unassignedProvider =
    FutureProvider.autoDispose<UnassignedMoney>((ref) async {
  ref.watch(sessionEpochProvider);
  return _unwrap(await ref.read(phase3RepositoryProvider).unassigned());
});

final captureInboxProvider =
    FutureProvider.autoDispose<List<InboxItem>>((ref) async {
  ref.watch(sessionEpochProvider);
  return _unwrap(await ref.read(phase3RepositoryProvider).inbox());
});
