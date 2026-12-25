/// Phase-5 domain: AI agent on the graph (62) + voice-to-entity (64).
///
/// The backend agent is local and rule-based (no LLM/STT provider key):
/// payloads carry `mode`/`provider` and an honest pending reason when a
/// provider is not configured. Parsing is tolerant (alias keys,
/// envelope variants) like phases 3/4, and every narrative claim can
/// carry entity citations that render as navigating chips.
library;

import '../../../core/api/decode_helpers.dart';
import '../../../core/utils/parsing.dart';
import '../../relations/domain/relations.dart';

String _s(Map<String, dynamic> j, List<String> keys, [String fallback = '']) =>
    (firstOf(j, keys) ?? fallback).toString();

int _i(Map<String, dynamic> j, List<String> keys, [int fallback = 0]) =>
    intOrNull(firstOf(j, keys)) ??
    (doubleOrNull(firstOf(j, keys))?.round() ?? fallback);

List<Map<String, dynamic>> _maps(dynamic raw) => raw is List
    ? raw
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList(growable: false)
    : const [];

List<Map<String, dynamic>> _listOf(Map<String, dynamic> j, List<String> keys) {
  for (final k in keys) {
    if (j[k] is List) return _maps(j[k]);
  }
  return const [];
}

/// Entity citations from any of the alias keys backends use
/// (`citations`, `refs`, `entity_refs`, `sources`, `entities`), plus a
/// single nested ref (`entity`, `linked_entity`, `created_entity`).
List<EntityRef> citationsFrom(Map<String, dynamic> j) {
  final out = <EntityRef>[];
  final seen = <String>{};
  void add(Map<String, dynamic> row) {
    // A citation may nest the ref: {entity: {...}, snippet: ...}.
    final nested = row['entity'] ?? row['ref'] ?? row['target'];
    final ref = EntityRef.fromJson(
      nested is Map ? Map<String, dynamic>.from(nested) : row,
    );
    if (ref.id.isEmpty || ref.type.isEmpty) return;
    if (seen.add(ref.key)) out.add(ref);
  }

  for (final row in _listOf(
      j, ['citations', 'refs', 'entity_refs', 'sources', 'entities'])) {
    add(row);
  }
  for (final key in [
    'entity',
    'linked_entity',
    'created_entity',
    'result_entity'
  ]) {
    final v = j[key];
    if (v is Map) add(Map<String, dynamic>.from(v));
  }
  // Flat linked ids: {note_id: ..., task_id: ...} / {entity_type, entity_id}.
  final flatType =
      _s(j, ['linked_entity_type', 'entity_type', 'converted_type']);
  final flatId = _s(j, ['linked_entity_id', 'entity_id', 'converted_id']);
  if (flatType.isNotEmpty && flatId.isNotEmpty) {
    add({
      'type': flatType,
      'id': flatId,
      'title': _s(j, ['linked_title', 'entity_title', 'title']),
    });
  }
  for (final type in ['note', 'task', 'project', 'goal', 'contact', 'habit']) {
    final id = _s(j, ['linked_${type}_id', 'created_${type}_id']);
    if (id.isNotEmpty) {
      add({
        'type': type,
        'id': id,
        'title': _s(j, ['linked_title', 'title'])
      });
    }
  }
  return out;
}

String? routeForCitation(EntityRef ref) =>
    EntityTypes.routeFor(ref.type, ref.id);

// ---------------------------------------------------------------------------
// 62 · Day-plan proposal
// ---------------------------------------------------------------------------

enum DayPlanDecision { pending, kept, dropped }

class DayPlanBlock {
  const DayPlanBlock({
    required this.id,
    required this.title,
    required this.start,
    required this.end,
    this.taskId,
    this.kind = 'focus',
    this.reason = '',
    this.decision = DayPlanDecision.kept,
    this.citations = const [],
  });

  final String id;
  final String? taskId;
  final String title;
  final DateTime start;
  final DateTime end;
  final String kind;
  final String reason;
  final DayPlanDecision decision;
  final List<EntityRef> citations;

  int get minutes => end.difference(start).inMinutes;
  bool get kept => decision != DayPlanDecision.dropped;

  DayPlanBlock copyWith({
    DateTime? start,
    DateTime? end,
    DayPlanDecision? decision,
    String? title,
  }) =>
      DayPlanBlock(
        id: id,
        taskId: taskId,
        title: title ?? this.title,
        start: start ?? this.start,
        end: end ?? this.end,
        kind: kind,
        reason: reason,
        decision: decision ?? this.decision,
        citations: citations,
      );

  /// Tweak: move to [start] keeping duration, or resize to [minutes].
  DayPlanBlock tweaked({DateTime? start, int? minutes}) {
    final newStart = start ?? this.start;
    final dur = minutes ?? this.minutes;
    return copyWith(
      start: newStart,
      end: newStart.add(Duration(minutes: dur <= 0 ? 30 : dur)),
    );
  }

  Map<String, dynamic> toJson() => {
        if (id.isNotEmpty) 'id': id,
        if (taskId != null && taskId!.isNotEmpty) 'task_id': taskId,
        'title': title,
        'kind': kind,
        'start': formatApiDateTime(start),
        'end': formatApiDateTime(end),
      };

  factory DayPlanBlock.fromJson(Map<String, dynamic> j) {
    final start =
        parseApiDateTime(firstOf(j, ['start', 'start_at'])) ?? DateTime.now();
    final end = parseApiDateTime(firstOf(j, ['end', 'end_at'])) ??
        start
            .add(Duration(minutes: _i(j, ['minutes', 'duration_minutes'], 60)));
    final taskId = _s(j, ['task_id', 'task']);
    return DayPlanBlock(
      id: _s(j, ['id', 'block_id'], taskId),
      taskId: taskId.isEmpty ? null : taskId,
      title: _s(j, ['title', 'task_title', 'name']),
      start: start,
      end: end.isAfter(start) ? end : start.add(const Duration(minutes: 30)),
      kind: _s(j, ['kind', 'type'], 'focus'),
      reason: _s(j, ['reason', 'why', 'rationale']),
      citations: citationsFrom(j),
    );
  }
}

class DayPlanProposal {
  const DayPlanProposal({
    required this.date,
    this.blocks = const [],
    this.capacityMinutes = 300,
    this.mode = 'local_rule_based',
    this.provider = '',
    this.pendingReason = '',
    this.warnings = const [],
  });

  final DateTime date;
  final List<DayPlanBlock> blocks;
  final int capacityMinutes;

  /// e.g. `local_rule_based`, `llm`, `pending_provider`.
  final String mode;
  final String provider;
  final String pendingReason;
  final List<String> warnings;

  bool get isLocal => mode.contains('local') || mode.contains('rule');
  bool get isPending => mode.contains('pending') || pendingReason.isNotEmpty;
  int get keptMinutes =>
      blocks.where((b) => b.kept).fold(0, (a, b) => a + b.minutes);
  bool get overCapacity => capacityMinutes > 0 && keptMinutes > capacityMinutes;

  DayPlanProposal replaceBlock(DayPlanBlock block) => DayPlanProposal(
        date: date,
        blocks: [for (final b in blocks) b.id == block.id ? block : b],
        capacityMinutes: capacityMinutes,
        mode: mode,
        provider: provider,
        pendingReason: pendingReason,
        warnings: warnings,
      );

  factory DayPlanProposal.fromData(dynamic data, {required DateTime date}) {
    final map = mapFromData(data);
    final inner = map['proposal'] ?? map['plan'] ?? map['day_plan'];
    final j = inner is Map ? Map<String, dynamic>.from(inner) : map;
    final capacity = j['capacity'];
    return DayPlanProposal(
      date: parseApiDateTime(firstOf(j, ['date', 'day'])) ?? date,
      blocks: _listOf(j, ['blocks', 'proposals', 'items', 'schedule'])
          .map(DayPlanBlock.fromJson)
          .where((b) => b.title.isNotEmpty)
          .toList(growable: false),
      capacityMinutes: () {
        final direct = _i(j, ['capacity_minutes']);
        if (direct > 0) return direct;
        if (capacity is Map) {
          return _i(Map<String, dynamic>.from(capacity),
              ['capacity_minutes', 'capacity'], 300);
        }
        return _i(j, ['capacity'], 300);
      }(),
      mode: _s(j, ['mode', 'engine'], 'local_rule_based'),
      provider: _s(j, ['provider', 'model']),
      pendingReason: _s(j, ['pending_reason', 'status_reason']),
      warnings: [
        for (final w in (j['warnings'] as List? ?? const [])) w.toString(),
      ],
    );
  }
}

class DayPlanAcceptResult {
  const DayPlanAcceptResult({
    required this.createdCount,
    this.titles = const [],
    this.viaFallback = false,
  });

  final int createdCount;
  final List<String> titles;
  final bool viaFallback;

  factory DayPlanAcceptResult.fromData(dynamic data, {int fallbackCount = 0}) {
    final map = mapFromData(data);
    final created = _listOf(map, ['created_blocks', 'blocks', 'created']);
    return DayPlanAcceptResult(
      createdCount: _i(map, ['created_count', 'count'], created.length) > 0
          ? _i(map, ['created_count', 'count'], created.length)
          : fallbackCount,
      titles: [
        for (final b in created) _s(b, ['title', 'name']),
      ].where((t) => t.isNotEmpty).toList(growable: false),
    );
  }
}

// ---------------------------------------------------------------------------
// 62 · Weekly review narrative
// ---------------------------------------------------------------------------

class NarrativeSection {
  const NarrativeSection({
    required this.title,
    required this.body,
    this.citations = const [],
  });

  final String title;
  final String body;
  final List<EntityRef> citations;

  factory NarrativeSection.fromJson(Map<String, dynamic> j) => NarrativeSection(
        title: _s(j, ['title', 'heading', 'label']),
        body: _s(j, ['body', 'text', 'narrative', 'summary', 'content']),
        citations: citationsFrom(j),
      );
}

class WeeklyNarrative {
  const WeeklyNarrative({
    this.sections = const [],
    this.weekStart,
    this.weekEnd,
    this.mode = 'local_rule_based',
    this.provider = '',
    this.pendingReason = '',
    this.spentRial,
    this.tasksDone,
    this.citations = const [],
  });

  final List<NarrativeSection> sections;
  final DateTime? weekStart;
  final DateTime? weekEnd;
  final String mode;
  final String provider;
  final String pendingReason;

  /// Rial (IRR) spent in the week, decimal string when reported.
  final String? spentRial;
  final int? tasksDone;
  final List<EntityRef> citations;

  bool get isLocal => mode.contains('local') || mode.contains('rule');
  bool get isPending => mode.contains('pending') || pendingReason.isNotEmpty;
  bool get isEmpty => sections.every((s) => s.body.trim().isEmpty);

  factory WeeklyNarrative.fromData(dynamic data) {
    final map = mapFromData(data);
    final inner = map['review'] ?? map['narrative'] ?? map['weekly_review'];
    final j =
        inner is Map && (inner['sections'] != null || inner['body'] != null)
            ? Map<String, dynamic>.from(inner)
            : map;
    var sections = _listOf(j, ['sections', 'items', 'highlights', 'parts'])
        .map(NarrativeSection.fromJson)
        .where((s) => s.body.isNotEmpty || s.title.isNotEmpty)
        .toList(growable: false);
    if (sections.isEmpty) {
      final body = _s(j, ['narrative', 'body', 'text', 'summary']);
      if (body.isNotEmpty) {
        sections = [
          NarrativeSection(title: '', body: body, citations: citationsFrom(j)),
        ];
      }
    }
    final metrics = j['metrics'] is Map
        ? Map<String, dynamic>.from(j['metrics'] as Map)
        : const <String, dynamic>{};
    return WeeklyNarrative(
      sections: sections,
      weekStart: parseApiDateTime(firstOf(j, ['week_start', 'from', 'start'])),
      weekEnd: parseApiDateTime(firstOf(j, ['week_end', 'to', 'end'])),
      mode: _s(j, ['mode', 'engine'], 'local_rule_based'),
      provider: _s(j, ['provider', 'model']),
      pendingReason: _s(j, ['pending_reason', 'status_reason']),
      spentRial: stringOrNull(firstOf(j, ['spent_irr', 'spent_rial']) ??
          firstOf(metrics, ['spent_irr', 'spent_rial', 'spent'])),
      tasksDone: () {
        final v = firstOf(j, ['tasks_done', 'tasks_completed']) ??
            firstOf(metrics, ['tasks_done', 'tasks_completed']);
        return v == null ? null : intOrNull(v);
      }(),
      citations: citationsFrom(j),
    );
  }
}
