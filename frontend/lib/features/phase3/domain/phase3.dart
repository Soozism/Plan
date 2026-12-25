/// Phase-3 domain: Jalali Gantt (18), hourly time-blocking + capacity
/// (19/32), goal tree + confidence (20/42), local graph depth 2 (23),
/// daily page (26), area balance radar (27), weekly cycle rolls (29),
/// rituals (30), auto-schedule proposals (31), recurring tasks (34),
/// project health (37), standing KPIs (41), person events/groups
/// (48/49), envelope finance (50–53), note convert (58), capture +
/// inbox triage (63).
///
/// Everything parses tolerantly (alias keys, envelope variants, numbers
/// as strings) because the backend is built in parallel, and every
/// derivation that can be computed client-side from existing data is a
/// pure function here so the UI still works when an endpoint is absent.
library;

import '../../../core/api/decode_helpers.dart';
import '../../../core/utils/jalali.dart';
import '../../../core/utils/parsing.dart';

// ---------------------------------------------------------------------------
// Shared tolerant readers
// ---------------------------------------------------------------------------

String _s(Map<String, dynamic> j, List<String> keys, [String fallback = '']) =>
    (firstOf(j, keys) ?? fallback).toString();

int _i(Map<String, dynamic> j, List<String> keys, [int fallback = 0]) =>
    intOrNull(firstOf(j, keys)) ??
    (doubleOrNull(firstOf(j, keys))?.round() ?? fallback);

double _d(Map<String, dynamic> j, List<String> keys, [double fallback = 0]) =>
    doubleOrNull(firstOf(j, keys)) ?? fallback;

bool _b(Map<String, dynamic> j, List<String> keys, [bool fallback = false]) =>
    boolOr(firstOf(j, keys), fallback: fallback);

DateTime? _dt(Map<String, dynamic> j, List<String> keys) =>
    parseApiDateTime(firstOf(j, keys));

List<Map<String, dynamic>> _maps(dynamic raw) => raw is List
    ? raw
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList(growable: false)
    : const [];

List<Map<String, dynamic>> _listOf(Map<String, dynamic> j, List<String> keys) {
  for (final k in keys) {
    final v = j[k];
    if (v is List) return _maps(v);
  }
  return const [];
}

/// Rial amounts travel as decimal strings; arithmetic for shares and
/// covers is done in whole rials (BigInt-safe via double only for
/// display ratios — the stored string is never re-serialized from a
/// double when it can be kept verbatim).
int rialOf(String? amount) {
  if (amount == null) return 0;
  final v = double.tryParse(amount.replaceAll(',', '').trim());
  return v == null ? 0 : v.round();
}

String rialString(int value) => value.toString();

// ---------------------------------------------------------------------------
// 18 · Gantt
// ---------------------------------------------------------------------------

enum GanttKind { project, goal, task, milestone, other }

GanttKind ganttKindFrom(String raw) => switch (raw.toLowerCase()) {
      'project' || 'projects' => GanttKind.project,
      'goal' || 'goals' => GanttKind.goal,
      'task' || 'tasks' => GanttKind.task,
      'milestone' || 'milestones' => GanttKind.milestone,
      _ => GanttKind.other,
    };

class GanttBar {
  const GanttBar({
    required this.id,
    required this.kind,
    required this.title,
    required this.start,
    required this.end,
    this.progress = 0,
    this.parentId,
    this.status = '',
    this.critical = false,
    this.raw = const {},
  });

  final String id;
  final GanttKind kind;
  final String title;
  final DateTime start;
  final DateTime end;

  /// 0–1.
  final double progress;
  final String? parentId;
  final String status;

  /// Server-flagged, or derived by [criticalPathIds].
  final bool critical;
  final Map<String, dynamic> raw;

  int get durationDays =>
      end.difference(DateTime(start.year, start.month, start.day)).inDays + 1;

  GanttBar shifted(int days) => GanttBar(
        id: id,
        kind: kind,
        title: title,
        start: start.add(Duration(days: days)),
        end: end.add(Duration(days: days)),
        progress: progress,
        parentId: parentId,
        status: status,
        critical: critical,
        raw: raw,
      );

  GanttBar copyWith({bool? critical}) => GanttBar(
        id: id,
        kind: kind,
        title: title,
        start: start,
        end: end,
        progress: progress,
        parentId: parentId,
        status: status,
        critical: critical ?? this.critical,
        raw: raw,
      );

  factory GanttBar.fromJson(Map<String, dynamic> j, [GanttKind? kindHint]) {
    final start = _dt(j, ['start', 'start_date', 'start_at', 'begin']) ??
        _dt(j, ['due_date', 'target_date', 'end', 'end_date']) ??
        DateTime.now();
    var end =
        _dt(j, ['end', 'end_date', 'due_date', 'target_date', 'finish']) ??
            start;
    if (end.isBefore(start)) end = start;
    var progress = _d(j, ['progress', 'progress_percent', 'percent']);
    if (progress > 1) progress = progress / 100;
    return GanttBar(
      id: _s(j, ['id', 'entity_id', 'task_id', 'project_id', 'goal_id']),
      kind: j['kind'] != null || j['type'] != null || j['entity_type'] != null
          ? ganttKindFrom(_s(j, ['kind', 'type', 'entity_type'], 'other'))
          : (kindHint ?? GanttKind.other),
      title: _s(j, ['title', 'name', 'label']),
      start: DateTime(start.year, start.month, start.day),
      end: DateTime(end.year, end.month, end.day),
      progress: progress.clamp(0, 1).toDouble(),
      parentId: stringOrNull(
          firstOf(j, ['parent_id', 'project_id', 'goal_id', 'parent'])),
      status: _s(j, ['status', 'health', 'state']),
      critical: _b(j, ['critical', 'is_critical', 'on_critical_path']),
      raw: j,
    );
  }
}

class GanttDependency {
  const GanttDependency({
    required this.fromId,
    required this.toId,
    this.lagDays = 0,
    this.type = 'blocks',
  });

  /// Predecessor → successor.
  final String fromId;
  final String toId;
  final int lagDays;
  final String type;

  factory GanttDependency.fromJson(Map<String, dynamic> j) => GanttDependency(
        fromId: _s(j, [
          'from_id',
          'predecessor_id',
          'predecessor',
          'source_id',
          'source',
          'depends_on_id',
        ]),
        toId: _s(j, [
          'to_id',
          'successor_id',
          'successor',
          'target_id',
          'target',
          'task_id',
        ]),
        lagDays: _i(j, ['lag_days', 'lag']),
        type: _s(j, ['type', 'relation_type'], 'blocks'),
      );
}

class GanttData {
  const GanttData({this.bars = const [], this.dependencies = const []});

  final List<GanttBar> bars;
  final List<GanttDependency> dependencies;

  bool get isEmpty => bars.isEmpty;

  /// Jalali-month axis bounds: first day of the earliest bar's Jalali
  /// month → first day after the latest bar's Jalali month.
  (DateTime, DateTime) get axisRange {
    if (bars.isEmpty) {
      final now = DateTime.now();
      return appMonthRange(now, 'fa');
    }
    var min = bars.first.start;
    var max = bars.first.end;
    for (final b in bars) {
      if (b.start.isBefore(min)) min = b.start;
      if (b.end.isAfter(max)) max = b.end;
    }
    final (axisStart, _) = appMonthRange(min, 'fa');
    final (_, axisEnd) = appMonthRange(max, 'fa');
    return (axisStart, axisEnd);
  }

  /// Successors reachable from [id] (transitive dependents), in
  /// dependency order, cycle-safe.
  List<GanttBar> dependentsOf(String id) {
    final byId = {for (final b in bars) b.id: b};
    final seen = <String>{};
    final out = <GanttBar>[];
    final queue = [id];
    while (queue.isNotEmpty) {
      final current = queue.removeAt(0);
      for (final dep in dependencies) {
        if (dep.fromId != current) continue;
        if (!seen.add(dep.toId)) continue;
        final bar = byId[dep.toId];
        if (bar != null) {
          out.add(bar);
          queue.add(dep.toId);
        }
      }
    }
    return out;
  }

  /// Longest dependency chain by summed duration — the critical path.
  /// Server flags win when present; otherwise this derives it.
  Set<String> get criticalPathIds {
    final flagged = {
      for (final b in bars)
        if (b.critical) b.id,
    };
    if (flagged.isNotEmpty) return flagged;
    if (dependencies.isEmpty) return const {};
    final byId = {for (final b in bars) b.id: b};
    final memo = <String, (int, List<String>)>{};
    (int, List<String>) longestFrom(String id, Set<String> visiting) {
      if (memo.containsKey(id)) return memo[id]!;
      if (!visiting.add(id)) return (0, const []);
      var best = (byId[id]?.durationDays ?? 0, [id]);
      for (final dep in dependencies) {
        if (dep.fromId != id || !byId.containsKey(dep.toId)) continue;
        final (len, path) = longestFrom(dep.toId, visiting);
        final total = (byId[id]?.durationDays ?? 0) + dep.lagDays + len;
        if (total > best.$1) best = (total, [id, ...path]);
      }
      visiting.remove(id);
      return memo[id] = best;
    }

    var best = (0, const <String>[]);
    final hasPredecessor = {for (final d in dependencies) d.toId};
    final inGraph = {
      for (final d in dependencies) ...[d.fromId, d.toId],
    };
    for (final b in bars) {
      // Isolated bars (e.g. the parent project) are not a chain.
      if (!inGraph.contains(b.id)) continue;
      if (hasPredecessor.contains(b.id)) continue;
      final candidate = longestFrom(b.id, {});
      if (candidate.$1 > best.$1) best = candidate;
    }
    return best.$2.toSet();
  }

  GanttData withCriticalMarked() {
    final ids = criticalPathIds;
    if (ids.isEmpty) return this;
    return GanttData(
      bars: [
        for (final b in bars) b.copyWith(critical: ids.contains(b.id)),
      ],
      dependencies: dependencies,
    );
  }

  /// Shift [id] by [days]; when [includeDependents], every transitive
  /// dependent shifts by the same amount (the proposal dialog's job is
  /// to ask first — this is the pure result).
  GanttData shifted(String id, int days, {bool includeDependents = false}) {
    final ids = <String>{
      id,
      if (includeDependents) ...dependentsOf(id).map((b) => b.id),
    };
    return GanttData(
      bars: [
        for (final b in bars) ids.contains(b.id) ? b.shifted(days) : b,
      ],
      dependencies: dependencies,
    );
  }

  factory GanttData.fromData(dynamic data) {
    final map = mapFromData(data);
    final bars = <GanttBar>[
      ..._listOf(map, ['bars', 'items', 'results', 'data'])
          .map((j) => GanttBar.fromJson(j)),
      ..._listOf(map, ['projects'])
          .map((j) => GanttBar.fromJson(j, GanttKind.project)),
      ..._listOf(map, ['goals'])
          .map((j) => GanttBar.fromJson(j, GanttKind.goal)),
      ..._listOf(map, ['tasks'])
          .map((j) => GanttBar.fromJson(j, GanttKind.task)),
      ..._listOf(map, ['milestones'])
          .map((j) => GanttBar.fromJson(j, GanttKind.milestone)),
    ].where((b) => b.id.isNotEmpty).toList(growable: false);
    final deps = _listOf(map, ['dependencies', 'edges', 'links', 'relations'])
        .map(GanttDependency.fromJson)
        .where((d) => d.fromId.isNotEmpty && d.toId.isNotEmpty)
        .toList(growable: false);
    return GanttData(bars: bars, dependencies: deps).withCriticalMarked();
  }

  /// Client-side fallback when `/planner/gantt/` is absent: bars from
  /// existing project/goal/task dates + task dependency rows.
  factory GanttData.fromExisting({
    List<Map<String, dynamic>> projects = const [],
    List<Map<String, dynamic>> goals = const [],
    List<Map<String, dynamic>> tasks = const [],
    List<Map<String, dynamic>> dependencies = const [],
  }) {
    GanttBar? dated(Map<String, dynamic> j, GanttKind kind) {
      final hasDate = firstOf(j, [
            'start_date',
            'start',
            'due_date',
            'target_date',
            'end_date',
          ]) !=
          null;
      if (!hasDate) return null;
      final bar = GanttBar.fromJson(j, kind);
      return bar.id.isEmpty ? null : bar;
    }

    final bars = <GanttBar>[
      for (final j in projects)
        if (dated(j, GanttKind.project) case final b?) b,
      for (final j in goals)
        if (dated(j, GanttKind.goal) case final b?) b,
      for (final j in tasks)
        if (dated(j, GanttKind.task) case final b?) b,
    ];
    final ids = {for (final b in bars) b.id};
    final deps = dependencies
        .map(GanttDependency.fromJson)
        .where((d) => ids.contains(d.fromId) && ids.contains(d.toId))
        .toList(growable: false);
    return GanttData(bars: bars, dependencies: deps).withCriticalMarked();
  }
}

/// Jalali month segments covering [start, end) for the Gantt axis.
List<({DateTime start, DateTime end, String labelFa, int year})>
    jalaliMonthSegments(DateTime start, DateTime end) {
  final out = <({DateTime start, DateTime end, String labelFa, int year})>[];
  var cursor = appMonthRange(start, 'fa').$1;
  var guard = 0;
  while (cursor.isBefore(end) && guard++ < 60) {
    final (_, next) = appMonthRange(cursor, 'fa');
    final j = JalaliDate.fromDateTime(cursor);
    out.add((
      start: cursor,
      end: next,
      labelFa: j.monthNameFa,
      year: j.year,
    ));
    cursor = next;
  }
  return out;
}

// ---------------------------------------------------------------------------
// 19/32 · Capacity + workload
// ---------------------------------------------------------------------------

class DayCapacity {
  const DayCapacity({
    required this.date,
    this.capacityMinutes = 480,
    this.plannedMinutes = 0,
    this.blockedMinutes = 0,
    this.doneMinutes = 0,
  });

  final DateTime date;
  final int capacityMinutes;
  final int plannedMinutes;
  final int blockedMinutes;
  final int doneMinutes;

  int get usedMinutes => blockedMinutes > 0 ? blockedMinutes : plannedMinutes;
  int get freeMinutes => capacityMinutes - usedMinutes;
  bool get overCapacity => usedMinutes > capacityMinutes;
  double get fraction =>
      capacityMinutes <= 0 ? 0 : (usedMinutes / capacityMinutes).clamp(0, 2);

  factory DayCapacity.fromJson(Map<String, dynamic> j, {DateTime? fallback}) {
    int minutes(List<String> keys) {
      final direct = _i(j, keys, -1);
      if (direct >= 0) return direct;
      final hours =
          _d(j, [for (final k in keys) k.replaceAll('minutes', 'hours')], -1);
      return hours >= 0 ? (hours * 60).round() : 0;
    }

    return DayCapacity(
      date: _dt(j, ['date', 'day']) ?? fallback ?? DateTime.now(),
      capacityMinutes: () {
        final v =
            minutes(['capacity_minutes', 'capacity', 'available_minutes']);
        return v > 0 ? v : 480;
      }(),
      plannedMinutes:
          minutes(['planned_minutes', 'estimated_minutes', 'planned']),
      blockedMinutes: minutes(['blocked_minutes', 'scheduled_minutes']),
      doneMinutes: minutes(['done_minutes', 'completed_minutes']),
    );
  }
}

class WorkloadData {
  const WorkloadData({this.days = const [], this.weeklyCapacityMinutes = 0});

  final List<DayCapacity> days;
  final int weeklyCapacityMinutes;

  int get plannedTotal => days.fold(0, (a, d) => a + d.usedMinutes);
  int get capacityTotal => weeklyCapacityMinutes > 0
      ? weeklyCapacityMinutes
      : days.fold(0, (a, d) => a + d.capacityMinutes);
  bool get overCapacity => plannedTotal > capacityTotal;
  List<DayCapacity> get overDays =>
      days.where((d) => d.overCapacity).toList(growable: false);

  factory WorkloadData.fromData(dynamic data, {DateTime? anchor}) {
    final map = mapFromData(data);
    var days = _listOf(map, ['days', 'items', 'results', 'workload'])
        .map((j) => DayCapacity.fromJson(j))
        .toList();
    if (days.isEmpty && data is List) {
      days = _maps(data).map((j) => DayCapacity.fromJson(j)).toList();
    }
    if (days.isEmpty && map.isNotEmpty && map.containsKey('date')) {
      days = [DayCapacity.fromJson(map, fallback: anchor)];
    }
    return WorkloadData(
      days: days,
      weeklyCapacityMinutes:
          _i(map, ['weekly_capacity_minutes', 'week_capacity_minutes']),
    );
  }

  /// Fallback: Saturday–Friday week from task estimates due that day.
  factory WorkloadData.fromTaskEstimates(
    List<({DateTime? due, int? estimateMinutes, bool done})> tasks, {
    required DateTime anchor,
    int dailyCapacityMinutes = 480,
  }) {
    final saturday = startOfAppWeek(anchor, 'fa');
    final planned = List<int>.filled(7, 0);
    for (final t in tasks) {
      if (t.done || t.due == null) continue;
      final day = DateTime(t.due!.year, t.due!.month, t.due!.day);
      final idx = day.difference(saturday).inDays;
      if (idx >= 0 && idx < 7) planned[idx] += t.estimateMinutes ?? 60;
    }
    return WorkloadData(days: [
      for (var i = 0; i < 7; i++)
        DayCapacity(
          date: saturday.add(Duration(days: i)),
          capacityMinutes: dailyCapacityMinutes,
          plannedMinutes: planned[i],
        ),
    ]);
  }
}

// ---------------------------------------------------------------------------
// 20/41/42 · Goal tree, standing KPI, KR check-in + confidence
// ---------------------------------------------------------------------------

class ConfidencePoint {
  const ConfidencePoint(
      {required this.date, required this.value, this.note = ''});

  final DateTime date;

  /// 0–1 (0.7 = good, OKR style).
  final double value;
  final String note;

  factory ConfidencePoint.fromJson(Map<String, dynamic> j) {
    var v = _d(j, ['confidence', 'value', 'score']);
    if (v > 1) v = v / 100;
    return ConfidencePoint(
      date: _dt(j, ['date', 'created_at', 'checked_at']) ?? DateTime.now(),
      value: v.clamp(0, 1).toDouble(),
      note: _s(j, ['note', 'comment']),
    );
  }
}

enum ConfidenceLevel { onTrack, atRisk, offTrack }

ConfidenceLevel confidenceLevel(double value) => value >= 0.6
    ? ConfidenceLevel.onTrack
    : value >= 0.35
        ? ConfidenceLevel.atRisk
        : ConfidenceLevel.offTrack;

class GoalTreeNode {
  const GoalTreeNode({
    required this.id,
    required this.title,
    this.kind = 'goal',
    this.progress = 0,
    this.confidence,
    this.confidenceTrend = const [],
    this.children = const [],
    this.targetDate,
    this.health = '',
    this.raw = const {},
  });

  final String id;
  final String title;

  /// life | year | season | goal | key_result | project | habit
  final String kind;
  final double progress;
  final double? confidence;
  final List<ConfidencePoint> confidenceTrend;
  final List<GoalTreeNode> children;
  final DateTime? targetDate;
  final String health;
  final Map<String, dynamic> raw;

  factory GoalTreeNode.fromJson(Map<String, dynamic> j) {
    var progress = _d(j, ['progress', 'progress_percent', 'percent']);
    if (progress > 1) progress /= 100;
    double? confidence;
    final rawConf = firstOf(j, ['confidence', 'confidence_score']);
    if (rawConf != null) {
      confidence = doubleOrNull(rawConf);
      if (confidence != null && confidence > 1) confidence /= 100;
    }
    final trend = _listOf(j, [
      'confidence_trend',
      'confidence_history',
      'check_ins',
      'checkins'
    ]).map(ConfidencePoint.fromJson).toList()
      ..sort((a, b) => a.date.compareTo(b.date));
    final children = <GoalTreeNode>[
      ..._listOf(j, ['children', 'sub_goals', 'subgoals'])
          .map(GoalTreeNode.fromJson),
      ..._listOf(j, ['key_results', 'krs'])
          .map((k) => GoalTreeNode.fromJson({...k, 'kind': 'key_result'})),
      ..._listOf(j, ['projects'])
          .map((p) => GoalTreeNode.fromJson({...p, 'kind': 'project'})),
      ..._listOf(j, ['habits'])
          .map((h) => GoalTreeNode.fromJson({...h, 'kind': 'habit'})),
    ];
    return GoalTreeNode(
      id: _s(j, ['id', 'goal_id', 'entity_id']),
      title: _s(j, ['title', 'name', 'label']),
      kind: _s(j, ['kind', 'level', 'type', 'horizon'], 'goal'),
      progress: progress.clamp(0, 1).toDouble(),
      confidence: confidence?.clamp(0, 1).toDouble() ??
          (trend.isEmpty ? null : trend.last.value),
      confidenceTrend: trend,
      children: children,
      targetDate: _dt(j, ['target_date', 'due_date', 'end_date']),
      health: _s(j, ['health', 'status']),
      raw: j,
    );
  }
}

class GoalTree {
  const GoalTree({this.roots = const []});
  final List<GoalTreeNode> roots;
  bool get isEmpty => roots.isEmpty;

  factory GoalTree.fromData(dynamic data) {
    final map = mapFromData(data);
    final rawRoots =
        _listOf(map, ['roots', 'tree', 'goals', 'items', 'results', 'data']);
    if (rawRoots.isNotEmpty) {
      return GoalTree(roots: rawRoots.map(GoalTreeNode.fromJson).toList());
    }
    if (data is List) {
      return GoalTree(roots: _maps(data).map(GoalTreeNode.fromJson).toList());
    }
    if (map.containsKey('id') || map.containsKey('title')) {
      return GoalTree(roots: [GoalTreeNode.fromJson(map)]);
    }
    return const GoalTree();
  }

  /// Fallback: nest flat goals by parent_goal_id; KRs/projects/habits
  /// attach when the goal payload carried them.
  factory GoalTree.fromFlatGoals(List<Map<String, dynamic>> goals) {
    final nodes = {
      for (final g in goals) _s(g, ['id']): g
    };
    final childrenOf = <String?, List<Map<String, dynamic>>>{};
    for (final g in goals) {
      final parent =
          stringOrNull(firstOf(g, ['parent_goal_id', 'parent_id', 'parent']));
      childrenOf
          .putIfAbsent(
              parent != null && nodes.containsKey(parent) ? parent : null,
              () => [])
          .add(g);
    }
    GoalTreeNode build(Map<String, dynamic> g, Set<String> seen) {
      final id = _s(g, ['id']);
      final base = GoalTreeNode.fromJson(g);
      if (!seen.add(id)) return base;
      return GoalTreeNode(
        id: base.id,
        title: base.title,
        kind: base.kind,
        progress: base.progress,
        confidence: base.confidence,
        confidenceTrend: base.confidenceTrend,
        targetDate: base.targetDate,
        health: base.health,
        raw: base.raw,
        children: [
          ...base.children,
          for (final c in childrenOf[id] ?? const <Map<String, dynamic>>[])
            build(c, seen),
        ],
      );
    }

    return GoalTree(roots: [
      for (final g in childrenOf[null] ?? const <Map<String, dynamic>>[])
        build(g, {}),
    ]);
  }
}

class StandingKpi {
  const StandingKpi({
    required this.id,
    required this.name,
    this.areaId,
    this.areaName = '',
    this.currentValue = 0,
    this.targetValue = 0,
    this.unit = '',
    this.trend = const [],
    this.raw = const {},
  });

  final String id;
  final String name;
  final String? areaId;
  final String areaName;
  final double currentValue;
  final double targetValue;
  final String unit;
  final List<double> trend;
  final Map<String, dynamic> raw;

  double get fraction =>
      targetValue == 0 ? 0 : (currentValue / targetValue).clamp(0, 2);

  factory StandingKpi.fromJson(Map<String, dynamic> j) => StandingKpi(
        id: _s(j, ['id']),
        name: _s(j, ['name', 'title', 'label']),
        areaId: stringOrNull(firstOf(j, ['area_id', 'area'])),
        areaName: _s(j, ['area_name']),
        currentValue: _d(j, ['current_value', 'value', 'current']),
        targetValue: _d(j, ['target_value', 'target']),
        unit: _s(j, ['unit']),
        trend: [
          for (final v
              in (firstOf(j, ['trend', 'history', 'series']) as List? ??
                  const []))
            if (v is num)
              v.toDouble()
            else if (v is Map)
              _d(Map<String, dynamic>.from(v), ['value', 'confidence']),
        ],
        raw: j,
      );

  Map<String, dynamic> toJson() => {
        if (id.isNotEmpty) 'id': id,
        'name': name,
        if (areaId != null) 'area_id': areaId,
        'current_value': currentValue,
        'target_value': targetValue,
        'unit': unit,
        'is_standing': true,
      };
}

// ---------------------------------------------------------------------------
// 23/49 · Local graph (depth 2) + people network
// ---------------------------------------------------------------------------

/// Module colours for graph nodes (also used by the people network).
const Map<String, int> moduleColorValues = {
  'task': 0xFF2F6F62,
  'project': 0xFF2A5C8A,
  'goal': 0xFF9A6516,
  'key_result': 0xFFB07D2B,
  'habit': 0xFF3E6B2C,
  'contact': 0xFF6B4E8F,
  'person': 0xFF6B4E8F,
  'note': 0xFF4F5B66,
  'finance': 0xFF8A4B2A,
  'transaction': 0xFF8A4B2A,
  'envelope': 0xFFA35D1F,
  'area': 0xFF1F7A8C,
  'event': 0xFF546E9E,
  'calendar_event': 0xFF546E9E,
};

int moduleColorValue(String type) =>
    moduleColorValues[type.toLowerCase()] ?? 0xFF4F5B66;

class GraphNode {
  const GraphNode({
    required this.type,
    required this.id,
    required this.title,
    this.depth = 0,
    this.subtitle = '',
  });

  final String type;
  final String id;
  final String title;
  final int depth;
  final String subtitle;

  String get key => '$type:$id';

  factory GraphNode.fromJson(Map<String, dynamic> j) => GraphNode(
        type: _s(j, ['type', 'entity_type', 'kind', 'module'], 'other'),
        id: _s(j, ['id', 'entity_id']),
        title: _s(j, ['title', 'name', 'label']),
        depth: _i(j, ['depth', 'distance', 'level']),
        subtitle: _s(j, ['subtitle', 'status', 'relation_type']),
      );
}

class GraphEdge {
  const GraphEdge(
      {required this.fromKey, required this.toKey, this.label = ''});
  final String fromKey;
  final String toKey;
  final String label;

  factory GraphEdge.fromJson(Map<String, dynamic> j) {
    String keyOf(List<String> typeKeys, List<String> idKeys, String single) {
      final singleValue = stringOrNull(j[single]);
      if (singleValue != null && singleValue.contains(':')) return singleValue;
      final type = _s(j, typeKeys, 'other');
      final id = _s(j, idKeys);
      return '$type:$id';
    }

    final source = j['source'] is Map
        ? GraphNode.fromJson(Map<String, dynamic>.from(j['source'] as Map)).key
        : keyOf(['source_type', 'from_type'],
            ['source_id', 'from_id', 'source'], 'from');
    final target = j['target'] is Map
        ? GraphNode.fromJson(Map<String, dynamic>.from(j['target'] as Map)).key
        : keyOf(
            ['target_type', 'to_type'], ['target_id', 'to_id', 'target'], 'to');
    return GraphEdge(
      fromKey: source,
      toKey: target,
      label: _s(j, ['label', 'relation_type', 'type']),
    );
  }
}

class LocalGraph {
  const LocalGraph(
      {this.nodes = const [], this.edges = const [], this.centerKey = ''});

  final List<GraphNode> nodes;
  final List<GraphEdge> edges;
  final String centerKey;

  bool get isEmpty => nodes.length <= 1;

  GraphNode? get center {
    for (final n in nodes) {
      if (n.key == centerKey || n.depth == 0) return n;
    }
    return nodes.isEmpty ? null : nodes.first;
  }

  List<GraphNode> atDepth(int depth) =>
      nodes.where((n) => n.depth == depth).toList(growable: false);

  factory LocalGraph.fromData(dynamic data,
      {String? centerType, String? centerId}) {
    final map = mapFromData(data);
    var nodes = _listOf(map, ['nodes', 'entities', 'items'])
        .map(GraphNode.fromJson)
        .where((n) => n.id.isNotEmpty)
        .toList();
    final edges = _listOf(map, ['edges', 'links', 'relations'])
        .map(GraphEdge.fromJson)
        .toList();
    // Nested shape: {center: {...}, neighbors: [{..., neighbors: [...]}]}
    final centerRaw = firstOf(map, ['center', 'root', 'entity']);
    if (nodes.isEmpty && centerRaw is Map) {
      final center = GraphNode.fromJson(Map<String, dynamic>.from(centerRaw));
      nodes = [
        GraphNode(type: center.type, id: center.id, title: center.title)
      ];
      void walk(Map<String, dynamic> j, String parentKey, int depth) {
        for (final child
            in _listOf(j, ['neighbors', 'children', 'related', 'links'])) {
          final node = GraphNode.fromJson(child);
          if (node.id.isEmpty) continue;
          nodes.add(GraphNode(
              type: node.type, id: node.id, title: node.title, depth: depth));
          edges.add(GraphEdge(
              fromKey: parentKey,
              toKey: node.key,
              label: _s(child, ['relation_type', 'label'])));
          if (depth < 2) walk(child, node.key, depth + 1);
        }
      }

      walk(map, nodes.first.key, 1);
    }
    // De-dupe nodes, keep shallowest depth.
    final byKey = <String, GraphNode>{};
    for (final n in nodes) {
      final prev = byKey[n.key];
      if (prev == null || n.depth < prev.depth) byKey[n.key] = n;
    }
    final centerKey = centerType != null && centerId != null
        ? '$centerType:$centerId'
        : (byKey.values.where((n) => n.depth == 0).firstOrNull?.key ?? '');
    return LocalGraph(
      nodes: byKey.values.toList(growable: false),
      edges: edges
          .where(
              (e) => byKey.containsKey(e.fromKey) && byKey.containsKey(e.toKey))
          .toList(growable: false),
      centerKey: centerKey,
    );
  }

  /// Fallback from the phase-1 links bundle (depth 1; depth-2 nodes
  /// appear once the graph endpoint exists).
  factory LocalGraph.fromLinks({
    required String centerType,
    required String centerId,
    required String centerTitle,
    required List<({String type, String id, String title, String relation})>
        neighbors,
  }) {
    final center =
        GraphNode(type: centerType, id: centerId, title: centerTitle);
    return LocalGraph(
      centerKey: center.key,
      nodes: [
        center,
        for (final n in neighbors)
          GraphNode(type: n.type, id: n.id, title: n.title, depth: 1),
      ],
      edges: [
        for (final n in neighbors)
          GraphEdge(
              fromKey: center.key,
              toKey: '${n.type}:${n.id}',
              label: n.relation),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// 26 · Daily page
// ---------------------------------------------------------------------------

class DailyEntry {
  const DailyEntry({
    required this.id,
    required this.title,
    this.subtitle = '',
    this.time,
    this.done = false,
    this.amount,
    this.kind = '',
  });

  final String id;
  final String title;
  final String subtitle;
  final DateTime? time;
  final bool done;
  final String? amount;
  final String kind;

  factory DailyEntry.fromJson(Map<String, dynamic> j, [String kind = '']) =>
      DailyEntry(
        id: _s(j, ['id', 'entity_id']),
        title: _s(j, ['title', 'name', 'label', 'description', 'task_title']),
        subtitle: _s(j, ['subtitle', 'status', 'category_name', 'note']),
        time: _dt(j, ['start', 'start_at', 'time', 'date', 'occurred_at']),
        done: _b(j, ['done', 'is_done', 'completed', 'is_completed']) ||
            j['status'] == 'done' ||
            j['status'] == 'completed',
        amount: stringOrNull(firstOf(j, ['amount', 'total', 'spent'])),
        kind: _s(j, ['kind', 'type'], kind),
      );
}

class DailyPageData {
  const DailyPageData({
    required this.date,
    this.blocks = const [],
    this.habits = const [],
    this.tasks = const [],
    this.events = const [],
    this.spending = const [],
    this.people = const [],
    this.journal = '',
    this.spentTotal,
    this.capacity,
  });

  final DateTime date;
  final List<DailyEntry> blocks;
  final List<DailyEntry> habits;
  final List<DailyEntry> tasks;
  final List<DailyEntry> events;
  final List<DailyEntry> spending;
  final List<DailyEntry> people;
  final String journal;
  final String? spentTotal;
  final DayCapacity? capacity;

  factory DailyPageData.fromData(dynamic data, {required DateTime date}) {
    final map = mapFromData(data);
    List<DailyEntry> entries(List<String> keys, String kind) =>
        _listOf(map, keys).map((j) => DailyEntry.fromJson(j, kind)).toList();
    final capacityRaw = firstOf(map, ['capacity']);
    return DailyPageData(
      date: _dt(map, ['date', 'day']) ?? date,
      blocks: entries(['blocks', 'time_blocks'], 'block'),
      habits: entries(['habits', 'habit_completions'], 'habit'),
      tasks: entries(['tasks', 'today_tasks'], 'task'),
      events: entries(['events', 'calendar_events'], 'event'),
      spending: entries(['spending', 'expenses', 'transactions'], 'expense'),
      people: entries(
          ['people', 'people_touched', 'contacts', 'interactions'], 'person'),
      journal: _s(map, ['journal', 'journal_text', 'note', 'free_text']),
      spentTotal: stringOrNull(
          firstOf(map, ['spent_total', 'total_spent', 'spending_total'])),
      capacity: capacityRaw is Map
          ? DayCapacity.fromJson(Map<String, dynamic>.from(capacityRaw),
              fallback: date)
          : null,
    );
  }
}

// ---------------------------------------------------------------------------
// 27 · Area balance radar
// ---------------------------------------------------------------------------

class AreaBalance {
  const AreaBalance({
    required this.areaId,
    required this.name,
    this.color = '',
    this.score = 0,
    this.activityCount = 0,
    this.neglected = false,
  });

  final String areaId;
  final String name;
  final String color;

  /// 0–1 relative attention this Jalali month.
  final double score;
  final int activityCount;
  final bool neglected;

  factory AreaBalance.fromJson(Map<String, dynamic> j) {
    var score = _d(j, ['score', 'balance', 'share', 'attention', 'value'], -1);
    if (score > 1) score /= 100;
    return AreaBalance(
      areaId: _s(j, ['area_id', 'id']),
      name: _s(j, ['name', 'area_name', 'title']),
      color: _s(j, ['color']),
      score: score < 0 ? 0 : score.clamp(0, 1).toDouble(),
      activityCount: _i(j, ['activity_count', 'count', 'activities', 'total']),
      neglected: _b(j, ['neglected', 'is_neglected']),
    );
  }
}

List<AreaBalance> areaBalanceFromData(dynamic data) {
  final map = mapFromData(data);
  var rows = _listOf(map, ['areas', 'balance', 'items', 'results', 'data'])
      .map(AreaBalance.fromJson)
      .toList();
  if (rows.isEmpty && data is List) {
    rows = _maps(data).map(AreaBalance.fromJson).toList();
  }
  return normalizeAreaBalance(rows);
}

/// Normalize raw activity counts to 0–1 scores and flag the neglected
/// tail (< 25% of the busiest area) when the server didn't.
List<AreaBalance> normalizeAreaBalance(List<AreaBalance> rows) {
  if (rows.isEmpty) return rows;
  final maxCount =
      rows.fold(0, (a, r) => r.activityCount > a ? r.activityCount : a);
  final hasScores = rows.any((r) => r.score > 0);
  return [
    for (final r in rows)
      AreaBalance(
        areaId: r.areaId,
        name: r.name,
        color: r.color,
        activityCount: r.activityCount,
        score: hasScores
            ? r.score
            : (maxCount == 0 ? 0 : r.activityCount / maxCount),
        neglected:
            r.neglected || (maxCount > 0 && r.activityCount < maxCount * 0.25),
      ),
  ];
}

// ---------------------------------------------------------------------------
// 29 · Weekly cycle rolls
// ---------------------------------------------------------------------------

/// Rolled ×N count from any of the wire spellings.
int rolloverCountOf(Map<String, dynamic> j) =>
    _i(j, ['rollover_count', 'rolled_count', 'roll_count', 'times_rolled']);

// ---------------------------------------------------------------------------
// 30 · Rituals
// ---------------------------------------------------------------------------

class RitualCandidate {
  const RitualCandidate({
    required this.taskId,
    required this.title,
    this.estimateMinutes,
    this.selected = false,
    this.blockStart,
    this.rolloverCount = 0,
    this.deadlineAtRisk = false,
  });

  final String taskId;
  final String title;
  final int? estimateMinutes;
  final bool selected;
  final DateTime? blockStart;
  final int rolloverCount;
  final bool deadlineAtRisk;

  RitualCandidate copyWith({
    int? estimateMinutes,
    bool? selected,
    DateTime? blockStart,
    bool clearBlock = false,
  }) =>
      RitualCandidate(
        taskId: taskId,
        title: title,
        estimateMinutes: estimateMinutes ?? this.estimateMinutes,
        selected: selected ?? this.selected,
        blockStart: clearBlock ? null : (blockStart ?? this.blockStart),
        rolloverCount: rolloverCount,
        deadlineAtRisk: deadlineAtRisk,
      );

  factory RitualCandidate.fromJson(Map<String, dynamic> j) => RitualCandidate(
        taskId: _s(j, ['task_id', 'id']),
        title: _s(j, ['title', 'name', 'task_title']),
        estimateMinutes: () {
          final v =
              _i(j, ['estimate_minutes', 'estimated_minutes', 'estimate'], -1);
          return v < 0 ? null : v;
        }(),
        selected: _b(j, ['selected', 'is_selected', 'chosen']),
        blockStart: _dt(j, ['block_start', 'start', 'scheduled_at']),
        rolloverCount: rolloverCountOf(j),
        deadlineAtRisk: _b(j, ['deadline_at_risk', 'at_risk']),
      );

  Map<String, dynamic> toJson() => {
        'task_id': taskId,
        'title': title,
        'estimate_minutes': estimateMinutes,
        'selected': selected,
        if (blockStart != null) 'block_start': formatApiDateTime(blockStart),
      };
}

class RitualData {
  const RitualData({
    this.candidates = const [],
    this.capacity,
    this.doneToday = const [],
    this.energy,
    this.note = '',
    this.completed = false,
  });

  final List<RitualCandidate> candidates;
  final DayCapacity? capacity;
  final List<DailyEntry> doneToday;
  final int? energy;
  final String note;
  final bool completed;

  int get selectedMinutes => candidates
      .where((c) => c.selected)
      .fold(0, (a, c) => a + (c.estimateMinutes ?? 60));

  bool get overCapacity =>
      capacity != null && selectedMinutes > capacity!.capacityMinutes;

  factory RitualData.fromData(dynamic data) {
    var map = mapFromData(data);
    // Canonical GET /planner/rituals/ nests {morning, evening, capacity}.
    final nested = firstOf(map, ['morning', 'evening']);
    if (nested is Map) {
      map = {...Map<String, dynamic>.from(nested), 'capacity': map['capacity']};
    }
    final capacityRaw = firstOf(map, ['capacity']);
    return RitualData(
      candidates: _listOf(map,
              ['candidates', 'selected_tasks', 'tasks', 'suggested', 'items'])
          .map(RitualCandidate.fromJson)
          .where((c) => c.taskId.isNotEmpty)
          .toList(),
      capacity: capacityRaw is Map
          ? DayCapacity.fromJson(Map<String, dynamic>.from(capacityRaw))
          : null,
      doneToday: _listOf(map, ['done_today', 'completed_tasks', 'done'])
          .map((j) => DailyEntry.fromJson(j, 'task'))
          .toList(),
      energy: () {
        final v = _i(map, ['energy', 'energy_level'], -1);
        return v < 0 ? null : v;
      }(),
      note: _s(map, ['note', 'shutdown_note', 'journal']),
      completed: _b(map, ['completed', 'is_completed', 'done']),
    );
  }
}

// ---------------------------------------------------------------------------
// 31 · Auto-schedule proposal
// ---------------------------------------------------------------------------

enum ProposalDecision { pending, accepted, rejected }

class ProposedBlock {
  const ProposedBlock({
    required this.id,
    required this.taskId,
    required this.title,
    required this.start,
    required this.end,
    this.decision = ProposalDecision.pending,
    this.deadlineAtRisk = false,
    this.reason = '',
  });

  final String id;
  final String taskId;
  final String title;
  final DateTime start;
  final DateTime end;
  final ProposalDecision decision;
  final bool deadlineAtRisk;
  final String reason;

  int get minutes => end.difference(start).inMinutes;

  ProposedBlock copyWith({ProposalDecision? decision}) => ProposedBlock(
        id: id,
        taskId: taskId,
        title: title,
        start: start,
        end: end,
        decision: decision ?? this.decision,
        deadlineAtRisk: deadlineAtRisk,
        reason: reason,
      );

  factory ProposedBlock.fromJson(Map<String, dynamic> j) {
    final start =
        _dt(j, ['start', 'start_at', 'block_start']) ?? DateTime.now();
    final end = _dt(j, ['end', 'end_at', 'block_end']) ??
        start
            .add(Duration(minutes: _i(j, ['minutes', 'duration_minutes'], 60)));
    return ProposedBlock(
      id: _s(j, ['id', 'block_id'], _s(j, ['task_id'])),
      taskId: _s(j, ['task_id', 'task']),
      title: _s(j, ['title', 'task_title', 'name']),
      start: start,
      end: end,
      decision: switch (_s(j, ['decision', 'status']).toLowerCase()) {
        'accepted' || 'accept' => ProposalDecision.accepted,
        'rejected' || 'reject' => ProposalDecision.rejected,
        _ => ProposalDecision.pending,
      },
      deadlineAtRisk: _b(j, ['deadline_at_risk', 'at_risk']),
      reason: _s(j, ['reason', 'explanation']),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'task_id': taskId,
        'title': title,
        'start': formatApiDateTime(start),
        'end': formatApiDateTime(end),
        'decision': decision.name,
      };
}

class ScheduleProposal {
  const ScheduleProposal({
    this.blocks = const [],
    this.capacityMinutes = 0,
    this.freeMinutes = 0,
    this.overcommitted = false,
    this.atRiskTaskIds = const [],
  });

  final List<ProposedBlock> blocks;
  final int capacityMinutes;
  final int freeMinutes;
  final bool overcommitted;
  final List<String> atRiskTaskIds;

  int get proposedMinutes => blocks
      .where((b) => b.decision != ProposalDecision.rejected)
      .fold(0, (a, b) => a + b.minutes);

  bool get isOvercommitted =>
      overcommitted ||
      (freeMinutes > 0 && proposedMinutes > freeMinutes) ||
      (capacityMinutes > 0 && proposedMinutes > capacityMinutes);

  ScheduleProposal decide(String blockId, ProposalDecision decision) =>
      ScheduleProposal(
        blocks: [
          for (final b in blocks)
            b.id == blockId ? b.copyWith(decision: decision) : b,
        ],
        capacityMinutes: capacityMinutes,
        freeMinutes: freeMinutes,
        overcommitted: overcommitted,
        atRiskTaskIds: atRiskTaskIds,
      );

  factory ScheduleProposal.fromData(dynamic data) {
    final map = mapFromData(data);
    final blocks = _listOf(map, [
      'proposals',
      'blocks',
      'proposed_blocks',
      'proposal',
      'items'
    ]).map(ProposedBlock.fromJson).toList();
    return ScheduleProposal(
      blocks: blocks,
      capacityMinutes: _i(map, ['capacity_minutes', 'capacity']) > 0
          ? _i(map, ['capacity_minutes', 'capacity'])
          : () {
              final caps = _listOf(map, ['capacity']);
              return caps.isEmpty
                  ? 0
                  : _i(caps.first, ['capacity_minutes', 'capacity']);
            }(),
      freeMinutes: _i(map, ['free_minutes', 'available_minutes']),
      overcommitted: _b(map, ['overcommitted', 'is_overcommitted']),
      atRiskTaskIds: [
        for (final v in (firstOf(map, [
              'deadline_risks',
              'deadline_at_risk',
              'at_risk_task_ids'
            ]) as List? ??
            const []))
          v is Map
              ? _s(Map<String, dynamic>.from(v), ['task_id', 'id'])
              : v.toString(),
      ],
    );
  }

  /// Deterministic client-side proposal when the endpoint is absent:
  /// pack selected tasks into the allowed windows (work 09–18 on
  /// Sat–Wed, awake 08–01 otherwise), flagging deadlines whose
  /// remaining estimate no longer fits before the due date.
  factory ScheduleProposal.packLocally(
    List<({String id, String title, int estimateMinutes, DateTime? due})>
        tasks, {
    required DateTime day,
    int capacityMinutes = 480,
  }) {
    // Dart: Mon=1..Sun=7; workdays are Saturday–Wednesday, so personal
    // blocks start after work (18:00) and at 08:00 on Thu/Fri.
    final workday = day.weekday == DateTime.saturday ||
        day.weekday == DateTime.sunday ||
        day.weekday <= DateTime.wednesday;
    var cursor = DateTime(day.year, day.month, day.day, workday ? 18 : 8);
    final blocks = <ProposedBlock>[];
    final atRisk = <String>[];
    var used = 0;
    for (final t in tasks) {
      final minutes = t.estimateMinutes <= 0 ? 60 : t.estimateMinutes;
      final start = cursor;
      final end = start.add(Duration(minutes: minutes));
      final risk = t.due != null && end.isAfter(t.due!) ||
          (t.due != null && used + minutes > capacityMinutes);
      if (risk) atRisk.add(t.id);
      blocks.add(ProposedBlock(
        id: 'local-${t.id}',
        taskId: t.id,
        title: t.title,
        start: start,
        end: end,
        deadlineAtRisk: risk,
      ));
      cursor = end.add(const Duration(minutes: 10));
      used += minutes;
    }
    return ScheduleProposal(
      blocks: blocks,
      capacityMinutes: capacityMinutes,
      freeMinutes: capacityMinutes,
      overcommitted: used > capacityMinutes,
      atRiskTaskIds: atRisk,
    );
  }
}

/// Deadline-at-risk: remaining estimate exceeds free capacity before due.
bool deadlineAtRisk({
  required int remainingMinutes,
  required DateTime due,
  required DateTime now,
  int dailyFreeMinutes = 240,
}) {
  final days = due.difference(DateTime(now.year, now.month, now.day)).inDays;
  if (days < 0) return remainingMinutes > 0;
  return remainingMinutes > (days + 1) * dailyFreeMinutes;
}

// ---------------------------------------------------------------------------
// 34 · Recurring tasks + occurrence status
// ---------------------------------------------------------------------------

enum OccurrenceStatus { pending, done, skipped, missed }

OccurrenceStatus occurrenceStatusFrom(String raw) =>
    switch (raw.toLowerCase()) {
      'done' || 'completed' => OccurrenceStatus.done,
      'skipped' || 'skip' => OccurrenceStatus.skipped,
      'missed' || 'overdue' => OccurrenceStatus.missed,
      _ => OccurrenceStatus.pending,
    };

class TaskOccurrence {
  const TaskOccurrence({
    required this.id,
    required this.date,
    this.status = OccurrenceStatus.pending,
    this.taskId,
  });

  final String id;
  final DateTime date;
  final OccurrenceStatus status;
  final String? taskId;

  TaskOccurrence copyWith({OccurrenceStatus? status}) => TaskOccurrence(
        id: id,
        date: date,
        status: status ?? this.status,
        taskId: taskId,
      );

  factory TaskOccurrence.fromJson(Map<String, dynamic> j) {
    final date =
        _dt(j, ['date', 'occurrence_date', 'scheduled_for', 'due_date']) ??
            DateTime.now();
    var status = occurrenceStatusFrom(_s(j, ['status', 'state']));
    if (status == OccurrenceStatus.pending &&
        date.isBefore(DateTime.now().subtract(const Duration(days: 1)))) {
      // A past pending occurrence reads as missed until acted on.
      status = OccurrenceStatus.missed;
    }
    return TaskOccurrence(
      id: _s(j, ['id', 'occurrence_id']),
      date: date,
      status: status,
      taskId: stringOrNull(firstOf(j, ['task_id', 'generated_task_id'])),
    );
  }
}

class RecurringTaskRule {
  const RecurringTaskRule({
    required this.id,
    required this.title,
    this.rule = '',
    this.occurrences = const [],
    this.nextOccurrence,
    this.active = true,
    this.raw = const {},
  });

  final String id;
  final String title;

  /// RRULE or human rule (`weekly:SA`, `daily`, …) as the server sends it.
  final String rule;
  final List<TaskOccurrence> occurrences;
  final DateTime? nextOccurrence;
  final bool active;
  final Map<String, dynamic> raw;

  factory RecurringTaskRule.fromJson(Map<String, dynamic> j) =>
      RecurringTaskRule(
        id: _s(j, ['id']),
        title: _s(j, ['title', 'name', 'task_title']),
        rule: _s(j, ['recurrence_rule', 'rrule', 'rule', 'recurrence']),
        occurrences: _listOf(j, ['occurrences', 'instances'])
            .map(TaskOccurrence.fromJson)
            .toList(),
        nextOccurrence: _dt(j, ['next_occurrence', 'next_date', 'next_due']),
        active: _b(j, ['active', 'is_active'], true),
        raw: j,
      );

  Map<String, dynamic> toJson() => {
        if (id.isNotEmpty) 'id': id,
        'title': title,
        'recurrence_rule': rule,
        'is_active': active,
      };
}

// ---------------------------------------------------------------------------
// 37 · Project health check-in + roadmap sparkline
// ---------------------------------------------------------------------------

enum HealthLevel { good, watch, bad }

HealthLevel healthLevelFrom(String raw) => switch (raw.toLowerCase()) {
      'good' || 'healthy' || 'on_track' || 'green' => HealthLevel.good,
      'bad' || 'at_risk' || 'off_track' || 'red' => HealthLevel.bad,
      _ => HealthLevel.watch,
    };

class HealthCheckin {
  const HealthCheckin({
    required this.id,
    required this.level,
    this.note = '',
    this.date,
    this.score,
  });

  final String id;
  final HealthLevel level;
  final String note;
  final DateTime? date;

  /// 0–1 for the sparkline; derived from level when absent.
  final double? score;

  double get sparkValue =>
      score ??
      switch (level) {
        HealthLevel.good => 1,
        HealthLevel.watch => 0.55,
        HealthLevel.bad => 0.15,
      };

  factory HealthCheckin.fromJson(Map<String, dynamic> j) {
    var score = _d(j, ['score', 'value'], -1);
    if (score > 1) score /= 100;
    return HealthCheckin(
      id: _s(j, ['id']),
      level: healthLevelFrom(_s(j, ['level', 'health', 'status'], 'watch')),
      note: _s(j, ['note', 'comment']),
      date: _dt(j, ['date', 'created_at', 'checked_at']),
      score: score < 0 ? null : score.clamp(0, 1).toDouble(),
    );
  }

  Map<String, dynamic> toJson() => {
        'level': level.name,
        'health': level.name,
        'note': note,
      };
}

// ---------------------------------------------------------------------------
// 48/49 · Person events, contact groups, people network
// ---------------------------------------------------------------------------

class PersonEvent {
  const PersonEvent({
    required this.id,
    required this.contactId,
    required this.title,
    this.kind = 'other',
    this.date,
    this.recurringYearly = false,
    this.contactName = '',
  });

  final String id;
  final String contactId;
  final String title;

  /// birthday | job_change | city_change | anniversary | other
  final String kind;
  final DateTime? date;
  final bool recurringYearly;
  final String contactName;

  bool get isBirthday => kind.toLowerCase().contains('birth');

  /// Next yearly occurrence (Jalali-aware display is the UI's job; the
  /// Gregorian anniversary is what the wire stores).
  DateTime? nextOccurrence(DateTime from) {
    final d = date;
    if (d == null) return null;
    if (!recurringYearly && !isBirthday) return d;
    var next = DateTime(from.year, d.month, d.day);
    if (next.isBefore(DateTime(from.year, from.month, from.day))) {
      next = DateTime(from.year + 1, d.month, d.day);
    }
    return next;
  }

  factory PersonEvent.fromJson(Map<String, dynamic> j) {
    final contact = j['contact'] is Map
        ? Map<String, dynamic>.from(j['contact'] as Map)
        : const <String, dynamic>{};
    return PersonEvent(
      id: _s(j, ['id']),
      contactId: _s(j, ['contact_id', 'person_id'], _s(contact, ['id'])),
      title: _s(j, ['title', 'name', 'label']),
      kind: _s(j, ['event_type', 'kind', 'type'], 'other'),
      date:
          _dt(j, ['date', 'trigger_date', 'start', 'start_at', 'occurred_at']),
      recurringYearly: _b(j,
          ['recurring_annual', 'recurring_yearly', 'yearly', 'is_recurring']),
      contactName: _s(j, ['contact_name', 'person_name'],
          _s(contact, ['title', 'name', 'display_name'])),
    );
  }

  Map<String, dynamic> toJson() => {
        if (id.isNotEmpty) 'id': id,
        'contact_id': contactId,
        'title': title,
        'event_type': kind,
        if (date != null) 'date': formatApiDate(date!),
        'recurring_annual': recurringYearly,
      };
}

class ContactGroupInfo {
  const ContactGroupInfo({
    required this.id,
    required this.name,
    this.description = '',
    this.color = '',
    this.memberIds = const [],
    this.memberNames = const [],
  });

  final String id;
  final String name;
  final String description;
  final String color;
  final List<String> memberIds;
  final List<String> memberNames;

  int get memberCount =>
      memberIds.isNotEmpty ? memberIds.length : memberNames.length;

  factory ContactGroupInfo.fromJson(Map<String, dynamic> j) {
    final members = _listOf(j, ['members', 'contacts', 'member_details']);
    return ContactGroupInfo(
      id: _s(j, ['id']),
      name: _s(j, ['name', 'title']),
      description: _s(j, ['description']),
      color: _s(j, ['color']),
      memberIds: [
        ...stringIdList(firstOf(j, ['member_ids', 'contact_ids', 'members'])),
        for (final m in members)
          if (_s(m, ['id', 'contact_id']).isNotEmpty)
            _s(m, ['id', 'contact_id']),
      ],
      memberNames: [
        for (final m in members) _s(m, ['name', 'display_name', 'title']),
      ].where((n) => n.isNotEmpty).toList(),
    );
  }
}

/// People network graph from groups: people linked when they share a
/// group; group hubs included so the structure reads at a glance.
LocalGraph peopleNetworkGraph(
  List<ContactGroupInfo> groups,
  Map<String, String> contactNames,
) {
  final nodes = <String, GraphNode>{};
  final edges = <GraphEdge>[];
  for (final g in groups) {
    final hub = GraphNode(type: 'group', id: g.id, title: g.name, depth: 1);
    nodes[hub.key] = hub;
    for (final memberId in g.memberIds) {
      final node = GraphNode(
        type: 'contact',
        id: memberId,
        title: contactNames[memberId] ?? memberId,
        depth: 2,
      );
      nodes[node.key] = node;
      edges.add(GraphEdge(fromKey: hub.key, toKey: node.key, label: g.name));
    }
  }
  return LocalGraph(nodes: nodes.values.toList(), edges: edges);
}

// ---------------------------------------------------------------------------
// 50–53 · Envelope finance (zero-based Rial)
// ---------------------------------------------------------------------------

enum EnvelopeKind { refill, saveByDate, debtPayoff, sinkingFund }

EnvelopeKind envelopeKindFrom(String raw) => switch (raw.toLowerCase()) {
      'save_by_date' ||
      'save_by' ||
      'savings' ||
      'goal' =>
        EnvelopeKind.saveByDate,
      'debt' || 'debt_payoff' || 'payoff' => EnvelopeKind.debtPayoff,
      'sinking' || 'sinking_fund' => EnvelopeKind.sinkingFund,
      _ => EnvelopeKind.refill,
    };

extension EnvelopeKindWire on EnvelopeKind {
  String get wire => switch (this) {
        EnvelopeKind.refill => 'refill',
        EnvelopeKind.saveByDate => 'save_by_date',
        EnvelopeKind.debtPayoff => 'debt_payoff',
        EnvelopeKind.sinkingFund => 'sinking_fund',
      };
}

class Envelope {
  const Envelope({
    required this.id,
    required this.name,
    this.kind = EnvelopeKind.refill,
    this.balance = '0',
    this.targetAmount,
    this.monthlyShare,
    this.targetDate,
    this.currencyCode = 'IRR',
    this.areaId,
    this.goalId,
    this.keyResultId,
    this.overspentAmount,
    this.raw = const {},
  });

  final String id;
  final String name;
  final EnvelopeKind kind;

  /// Decimal-string Rial amounts (never doubles on the wire).
  final String balance;
  final String? targetAmount;
  final String? monthlyShare;
  final DateTime? targetDate;
  final String currencyCode;
  final String? areaId;
  final String? goalId;
  final String? keyResultId;
  final String? overspentAmount;
  final Map<String, dynamic> raw;

  int get balanceRial => rialOf(balance);
  int get targetRial => rialOf(targetAmount);
  bool get isOverspent => balanceRial < 0 || rialOf(overspentAmount) > 0;
  int get overspendRial =>
      rialOf(overspentAmount) > 0 ? rialOf(overspentAmount) : -balanceRial;
  double get fundedFraction =>
      targetRial <= 0 ? 0 : (balanceRial / targetRial).clamp(0, 2);

  /// Monthly share: server value wins; otherwise computed from the
  /// remaining amount over the Jalali months left until target date
  /// (save-by / sinking / debt), or target/12 for a plain refill.
  int get computedMonthlyShareRial {
    final server = rialOf(monthlyShare);
    if (server > 0) return server;
    final remaining = targetRial - balanceRial;
    if (remaining <= 0) return 0;
    final target = targetDate;
    if (target == null) return (remaining / 12).ceil();
    final now = JalaliDate.fromDateTime(DateTime.now());
    final t = JalaliDate.fromDateTime(target);
    var months = (t.year - now.year) * 12 + (t.month - now.month);
    if (t.day > now.day) months += 1;
    if (months < 1) months = 1;
    return (remaining / months).ceil();
  }

  Envelope copyWith({String? balance, String? overspentAmount}) => Envelope(
        id: id,
        name: name,
        kind: kind,
        balance: balance ?? this.balance,
        targetAmount: targetAmount,
        monthlyShare: monthlyShare,
        targetDate: targetDate,
        currencyCode: currencyCode,
        areaId: areaId,
        goalId: goalId,
        keyResultId: keyResultId,
        overspentAmount: overspentAmount ?? this.overspentAmount,
        raw: raw,
      );

  factory Envelope.fromJson(Map<String, dynamic> j) => Envelope(
        id: _s(j, ['id']),
        name: _s(j, ['name', 'title', 'label']),
        kind: envelopeKindFrom(
            _s(j, ['kind', 'type', 'goal_type', 'envelope_type'])),
        balance:
            _s(j, ['balance', 'funded_amount', 'available', 'amount'], '0'),
        targetAmount: stringOrNull(
            firstOf(j, ['target_amount', 'target', 'goal_amount'])),
        monthlyShare: stringOrNull(
            firstOf(j, ['monthly_share', 'monthly_amount', 'share'])),
        targetDate: _dt(j, ['target_date', 'due_date', 'by_date']),
        currencyCode: _s(j, ['currency_code', 'currency'], 'IRR'),
        areaId: stringOrNull(firstOf(j, ['area_id', 'area'])),
        goalId: stringOrNull(firstOf(j, ['goal_id', 'goal'])),
        keyResultId: stringOrNull(firstOf(j, ['key_result_id', 'kr_id'])),
        overspentAmount:
            stringOrNull(firstOf(j, ['overspent_amount', 'overspend'])),
        raw: j,
      );

  Map<String, dynamic> toJson() => {
        if (id.isNotEmpty) 'id': id,
        'name': name,
        'kind': kind.wire,
        'balance': balance,
        if (targetAmount != null) 'target_amount': targetAmount,
        if (targetDate != null) 'target_date': formatApiDate(targetDate!),
        'currency_code': currencyCode,
        if (areaId != null) 'area_id': areaId,
        if (goalId != null) 'goal_id': goalId,
        if (keyResultId != null) 'key_result_id': keyResultId,
      };
}

class UnassignedMoney {
  const UnassignedMoney({
    this.amount = '0',
    this.currencyCode = 'IRR',
    this.incomeThisMonth,
    this.allocatedThisMonth,
  });

  final String amount;
  final String currencyCode;
  final String? incomeThisMonth;
  final String? allocatedThisMonth;

  int get amountRial => rialOf(amount);

  factory UnassignedMoney.fromData(dynamic data) {
    final map = mapFromData(data);
    return UnassignedMoney(
      amount: _s(
          map,
          [
            'unassigned_irr',
            'ready_to_assign_irr',
            'unassigned',
            'amount',
            'balance',
            'available'
          ],
          '0'),
      currencyCode: _s(map, ['currency_code', 'currency'], 'IRR'),
      incomeThisMonth: stringOrNull(firstOf(map,
          ['income_this_jalali_month_irr', 'income_this_month', 'income'])),
      allocatedThisMonth: stringOrNull(
          firstOf(map, ['assigned_irr', 'allocated_this_month', 'allocated'])),
    );
  }

  /// Fallback: account balances minus envelope balances (zero-based).
  factory UnassignedMoney.fromBalances({
    required Iterable<String?> accountBalances,
    required Iterable<Envelope> envelopes,
  }) {
    final total = accountBalances.fold(0, (a, b) => a + rialOf(b));
    final allocated = envelopes.fold(0, (a, e) => a + e.balanceRial);
    return UnassignedMoney(amount: rialString(total - allocated));
  }
}

/// Cover an overspend from another envelope — the trade-off in numbers.
({Envelope source, Envelope target, int movedRial}) coverOverspend({
  required Envelope source,
  required Envelope target,
  int? amountRial,
}) {
  final moved = amountRial ?? target.overspendRial;
  return (
    source: source.copyWith(balance: rialString(source.balanceRial - moved)),
    target: target.copyWith(
      balance: rialString(target.balanceRial + moved),
      overspentAmount: '0',
    ),
    movedRial: moved,
  );
}

// ---------------------------------------------------------------------------
// 58 · Note convert (parse mentions / dates / amounts)
// ---------------------------------------------------------------------------

enum ConvertKind { task, project, person, expense }

class NoteConvertDraft {
  const NoteConvertDraft({
    required this.kind,
    required this.title,
    this.mentions = const [],
    this.date,
    this.amountRial,
    this.body = '',
  });

  final ConvertKind kind;
  final String title;
  final List<String> mentions;
  final DateTime? date;
  final int? amountRial;
  final String body;

  Map<String, dynamic> toJson() => {
        'kind': kind.name,
        'target_type': kind.name,
        'title': title,
        'name': title,
        'body': body,
        'mentions': mentions,
        if (date != null) 'date': formatApiDate(date!),
        if (date != null) 'due_date': formatApiDateTime(date!),
        if (amountRial != null) 'amount': rialString(amountRial!),
        if (amountRial != null) 'currency_code': 'IRR',
      };
}

/// Parse `[[mentions]]`, a Jalali or ISO date, and a Rial amount out of
/// note text so convert pre-fills instead of asking again.
NoteConvertDraft parseNoteConvert(
  ConvertKind kind, {
  required String title,
  required String body,
}) {
  final text = '$title\n$body';
  final mentions = RegExp(r'\[\[([^\]]+)\]\]')
      .allMatches(text)
      .map((m) => m.group(1)!.trim())
      .where((m) => m.isNotEmpty)
      .toList(growable: false);

  DateTime? date;
  final iso = RegExp(r'(\d{4})-(\d{1,2})-(\d{1,2})').firstMatch(text);
  if (iso != null) {
    final y = int.parse(iso.group(1)!);
    final m = int.parse(iso.group(2)!);
    final d = int.parse(iso.group(3)!);
    // 13xx/14xx years are Jalali; 19xx/20xx are Gregorian.
    date = y < 1700
        ? JalaliDate(y, m.clamp(1, 12), d.clamp(1, 31)).toDateTime()
        : DateTime(y, m, d);
  }
  if (date == null) {
    for (var i = 0; i < jalaliMonthNamesFa.length; i++) {
      final match =
          RegExp('(\\d{1,2})\\s*${jalaliMonthNamesFa[i]}(?:\\s*(\\d{4}))?')
              .firstMatch(text);
      if (match != null) {
        final nowJ = JalaliDate.fromDateTime(DateTime.now());
        final year =
            match.group(2) != null ? int.parse(match.group(2)!) : nowJ.year;
        date = JalaliDate(year, i + 1, int.parse(match.group(1)!)).toDateTime();
        break;
      }
    }
  }

  int? amount;
  final amountMatch =
      RegExp(r'([\d۰-۹][\d۰-۹,٬]*)\s*(?:ریال|IRR|تومان)?\s*(?:ریال|IRR)')
          .firstMatch(text);
  final bareAmount = amountMatch ??
      RegExp(r'([\d][\d,]{3,})\s*(?:ریال|IRR)?').firstMatch(text);
  if (bareAmount != null) {
    final digits = bareAmount
        .group(1)!
        .replaceAll(RegExp(r'[,٬]'), '')
        .split('')
        .map((ch) {
      const fa = '۰۱۲۳۴۵۶۷۸۹';
      final idx = fa.indexOf(ch);
      return idx >= 0 ? '$idx' : ch;
    }).join();
    amount = int.tryParse(digits);
  }

  return NoteConvertDraft(
    kind: kind,
    title: title.trim().isEmpty
        ? body.trim().split('\n').first.trim()
        : title.trim(),
    mentions: mentions,
    date: date,
    amountRial: amount,
    body: body,
  );
}

// ---------------------------------------------------------------------------
// 63 · Global capture + inbox triage
// ---------------------------------------------------------------------------

enum CaptureKind { task, note, expense, person, project, event }

CaptureKind captureKindFrom(String raw) => switch (raw.toLowerCase()) {
      'note' || 'idea' => CaptureKind.note,
      'expense' || 'transaction' || 'finance' => CaptureKind.expense,
      'person' || 'contact' => CaptureKind.person,
      'project' => CaptureKind.project,
      'event' || 'calendar_event' => CaptureKind.event,
      _ => CaptureKind.task,
    };

/// Rule-based classification suggestion for one-line capture
/// (AI suggestion from the server wins when present).
CaptureKind suggestCaptureKind(String text) {
  final t = text.trim().toLowerCase();
  if (RegExp(r'(\d[\d,٬]*\s*(ریال|irr|تومان))|خرج|پرداخت|خریدم').hasMatch(t)) {
    return CaptureKind.expense;
  }
  if (t.startsWith('پروژه') || t.startsWith('project')) {
    return CaptureKind.project;
  }
  if (RegExp(r'جلسه|قرار|meeting|رویداد|تولد').hasMatch(t)) {
    return CaptureKind.event;
  }
  if (RegExp(r'تماس با|زنگ به|call |پیگیری از').hasMatch(t)) {
    return CaptureKind.person;
  }
  if (t.startsWith('ایده') || t.startsWith('idea') || t.contains('[[ ')) {
    return CaptureKind.note;
  }
  return CaptureKind.task;
}

class InboxItem {
  const InboxItem({
    required this.id,
    required this.text,
    this.suggestedKind = CaptureKind.task,
    this.createdAt,
    this.amountRial,
    this.raw = const {},
  });

  final String id;
  final String text;
  final CaptureKind suggestedKind;
  final DateTime? createdAt;
  final int? amountRial;
  final Map<String, dynamic> raw;

  factory InboxItem.fromJson(Map<String, dynamic> j) {
    final text = _s(j, ['text', 'title', 'content', 'body', 'name']);
    final suggestion =
        firstOf(j, ['suggested_kind', 'suggestion', 'kind', 'type']);
    return InboxItem(
      id: _s(j, ['id']),
      text: text,
      suggestedKind: suggestion != null
          ? captureKindFrom(suggestion.toString())
          : suggestCaptureKind(text),
      createdAt: _dt(j, ['created_at', 'captured_at']),
      amountRial: () {
        final v = firstOf(j, ['amount', 'amount_rial']);
        return v == null ? null : rialOf(v.toString());
      }(),
      raw: j,
    );
  }
}

List<InboxItem> inboxFromData(dynamic data) {
  final map = mapFromData(data);
  var items = _listOf(map, ['items', 'inbox', 'results', 'data', 'captures'])
      .map(InboxItem.fromJson)
      .toList();
  if (items.isEmpty && data is List) {
    items = _maps(data).map(InboxItem.fromJson).toList();
  }
  return items.where((i) => i.id.isNotEmpty || i.text.isNotEmpty).toList();
}
