/// Phase-4 domain: Canvas boards (24), estimate bias + pad (33),
/// habit shrink suggestions (45), Age of Money / Sankey / treemap
/// (54), automation rules (59), notification digest + quiet window
/// (61), correlation + year heatmap (66), weekly adherence (67).
///
/// Everything parses tolerantly (alias keys, envelope variants,
/// numbers as strings) because the backend is built in parallel, and
/// every derivation that can be computed client-side from existing
/// data is a pure function here so the UI still works when an
/// endpoint is absent.
library;

import 'dart:math' as math;

import '../../../core/api/decode_helpers.dart';
import '../../../core/utils/jalali.dart';
import '../../../core/utils/parsing.dart';
import '../../relations/domain/relations.dart';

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

/// Rial amount (decimal string or number) as whole rials for ratios.
int rialInt(dynamic value) {
  if (value == null) return 0;
  final v = double.tryParse(value.toString().replaceAll(',', '').trim());
  return v == null ? 0 : v.round();
}

// ---------------------------------------------------------------------------
// 24 · Canvas boards
// ---------------------------------------------------------------------------

enum BoardKind { strategy, architecture, lifeAreas, freeform }

BoardKind boardKindFrom(String raw) => switch (raw.toLowerCase()) {
      'strategy' || 'strategy_map' || 'migration' => BoardKind.strategy,
      'architecture' || 'arch' => BoardKind.architecture,
      'life_areas' || 'areas' || 'life' => BoardKind.lifeAreas,
      _ => BoardKind.freeform,
    };

extension BoardKindWire on BoardKind {
  String get wire => switch (this) {
        BoardKind.strategy => 'strategy',
        BoardKind.architecture => 'architecture',
        BoardKind.lifeAreas => 'life_areas',
        BoardKind.freeform => 'freeform',
      };
}

/// One live entity card on a canvas board. [x]/[y] are board-space
/// coordinates (top-left), persisted on drag end.
class BoardCard {
  const BoardCard({
    required this.id,
    required this.entityType,
    required this.entityId,
    required this.title,
    this.subtitle = '',
    this.status = '',
    this.x = 0,
    this.y = 0,
    this.width = 220,
    this.height = 96,
    this.progress,
  });

  final String id;
  final String entityType;
  final String entityId;
  final String title;

  /// Live subtitle from the entity (status line, due date, …).
  final String subtitle;
  final String status;
  final double x;
  final double y;
  final double width;
  final double height;

  /// 0–1 live progress when the entity carries one.
  final double? progress;

  String get entityKey => '$entityType:$entityId';
  String? get route => EntityTypes.routeFor(entityType, entityId);

  BoardCard movedTo(double nx, double ny) => BoardCard(
        id: id,
        entityType: entityType,
        entityId: entityId,
        title: title,
        subtitle: subtitle,
        status: status,
        x: nx,
        y: ny,
        width: width,
        height: height,
        progress: progress,
      );

  factory BoardCard.fromJson(Map<String, dynamic> j) {
    final entity = j['entity'] is Map
        ? Map<String, dynamic>.from(j['entity'] as Map)
        : const <String, dynamic>{};
    var progress = doubleOrNull(firstOf(j, ['progress', 'progress_percent']) ??
        firstOf(entity, ['progress', 'progress_percent']));
    if (progress != null && progress > 1) progress = progress / 100;
    return BoardCard(
      id: _s(j, ['id', 'card_id']),
      entityType: EntityTypes.normalize(_s(j, ['entity_type', 'type', 'kind'],
          _s(entity, ['type', 'entity_type'], 'task'))),
      entityId: _s(j, ['entity_id', 'target_id'], _s(entity, ['id'])),
      title: _s(j, ['title', 'name', 'label'],
          _s(entity, ['title', 'name', 'label'])),
      subtitle: _s(j, ['subtitle', 'detail', 'description'],
          _s(entity, ['subtitle', 'detail', 'description'])),
      status: _s(j, ['status', 'state'], _s(entity, ['status', 'state'])),
      x: _d(j, ['x', 'pos_x', 'left']),
      y: _d(j, ['y', 'pos_y', 'top']),
      width: _d(j, ['width', 'w'], 220).clamp(140, 480).toDouble(),
      height: _d(j, ['height', 'h'], 96).clamp(64, 320).toDouble(),
      progress: progress?.clamp(0, 1).toDouble(),
    );
  }

  Map<String, dynamic> toJson() => {
        'entity_type': entityType,
        'entity_id': entityId,
        'title': title,
        'x': x,
        'y': y,
        'width': width,
        'height': height,
      };
}

/// One labeled edge between two cards on a board.
class BoardEdge {
  const BoardEdge({
    required this.id,
    required this.fromCardId,
    required this.toCardId,
    this.label = 'related',
    this.convertedLinkId,
  });

  final String id;
  final String fromCardId;
  final String toCardId;
  final String label;

  /// Set once the edge was converted to a real typed [EntityLink].
  final String? convertedLinkId;

  bool get converted => convertedLinkId != null;

  BoardEdge copyWith({String? convertedLinkId}) => BoardEdge(
        id: id,
        fromCardId: fromCardId,
        toCardId: toCardId,
        label: label,
        convertedLinkId: convertedLinkId ?? this.convertedLinkId,
      );

  factory BoardEdge.fromJson(Map<String, dynamic> j) => BoardEdge(
        id: _s(j, ['id', 'edge_id']),
        fromCardId: _s(j, [
          'from_card_id',
          'source_card_id',
          'from_id',
          'source_id',
          'source',
        ]),
        toCardId: _s(j, [
          'to_card_id',
          'target_card_id',
          'to_id',
          'target_id',
          'target',
        ]),
        label: _s(j, ['label', 'relation_type', 'type'], 'related'),
        convertedLinkId: stringOrNull(
            firstOf(j, ['converted_link_id', 'link_id', 'relation_id'])),
      );

  Map<String, dynamic> toJson() => {
        'source_card_id': fromCardId,
        'target_card_id': toCardId,
        'from_card_id': fromCardId,
        'to_card_id': toCardId,
        'label': label,
        'relation_type': label,
      };
}

class CanvasBoard {
  const CanvasBoard({
    required this.id,
    required this.title,
    this.kind = BoardKind.freeform,
    this.cards = const [],
    this.edges = const [],
    this.updatedAt,
  });

  final String id;
  final String title;
  final BoardKind kind;
  final List<BoardCard> cards;
  final List<BoardEdge> edges;
  final DateTime? updatedAt;

  BoardCard? cardById(String id) {
    for (final c in cards) {
      if (c.id == id) return c;
    }
    return null;
  }

  CanvasBoard copyWith({List<BoardCard>? cards, List<BoardEdge>? edges}) =>
      CanvasBoard(
        id: id,
        title: title,
        kind: kind,
        cards: cards ?? this.cards,
        edges: edges ?? this.edges,
        updatedAt: updatedAt,
      );

  factory CanvasBoard.fromJson(Map<String, dynamic> j) => CanvasBoard(
        id: _s(j, ['id', 'board_id']),
        title: _s(j, ['title', 'name']),
        kind: boardKindFrom(_s(j, ['kind', 'type', 'board_type'])),
        cards: _listOf(j, ['cards', 'nodes'])
            .map(BoardCard.fromJson)
            .toList(growable: false),
        edges: _listOf(j, ['edges', 'links'])
            .map(BoardEdge.fromJson)
            .toList(growable: false),
        updatedAt: _dt(j, ['updated_at', 'modified_at']),
      );

  static List<CanvasBoard> listFromData(dynamic data) =>
      mapListFromData(data).map(CanvasBoard.fromJson).toList(growable: false);
}

/// The migration strategy map template (spec phase-4 exit scenario):
/// anabin → resume → apply → interview as live cards. Card entity ids
/// are template-local until the backend resolves/creates them; titles
/// carry the step so the board is usable immediately.
CanvasBoard migrationStrategyTemplate() {
  BoardCard step(String id, String title, String subtitle, double x) =>
      BoardCard(
        id: 'tpl-$id',
        entityType: 'task',
        entityId: 'tpl-$id',
        title: title,
        subtitle: subtitle,
        status: 'todo',
        x: x,
        y: 120,
      );
  final cards = [
    step('anabin', 'anabin degree check', 'Degree recognition first', 40),
    step('resume', 'Resume rewrite (2 pages)', 'Impact numbers, AI roles', 330),
    step('apply', 'Apply — EU Blue Card roles', 'Job offer is the main path',
        620),
    step('interview', 'Interview prep', 'System design + German basics', 910),
  ];
  return CanvasBoard(
    id: 'template-migration',
    title: 'Germany migration strategy map',
    kind: BoardKind.strategy,
    cards: cards,
    edges: [
      for (var i = 0; i < cards.length - 1; i++)
        BoardEdge(
          id: 'tpl-edge-$i',
          fromCardId: cards[i].id,
          toCardId: cards[i + 1].id,
          label: 'blocks',
        ),
    ],
  );
}

// ---------------------------------------------------------------------------
// 33 · Estimate bias + pad
// ---------------------------------------------------------------------------

/// Bias for one slice (overall / one project / one tag).
/// [ratio] = actual ÷ estimate; 1.4 means work takes 40% longer.
class EstimateBiasSlice {
  const EstimateBiasSlice({
    required this.key,
    required this.label,
    required this.samples,
    required this.estimateMinutes,
    required this.actualMinutes,
  });

  final String key;
  final String label;
  final int samples;
  final int estimateMinutes;
  final int actualMinutes;

  double get ratio =>
      estimateMinutes <= 0 ? 1 : actualMinutes / estimateMinutes;

  /// Signed percent drift: +40 = 40% longer than estimated.
  double get biasPercent => (ratio - 1) * 100;

  /// Pad multiplier to apply to future estimates, clamped so one wild
  /// task cannot triple a plan (0.7–2.0).
  double get padFactor => ratio.clamp(0.7, 2.0).toDouble();

  int padded(int estimateMinutes) => (estimateMinutes * padFactor).round();

  factory EstimateBiasSlice.fromJson(Map<String, dynamic> j) {
    final estimate =
        _i(j, ['estimate_minutes', 'estimated_minutes', 'estimate']);
    var actual = _i(j, ['actual_minutes', 'actual']);
    if (actual == 0 && estimate > 0) {
      final ratio = _d(j, ['ratio', 'bias_ratio', 'factor']);
      if (ratio > 0) actual = (estimate * ratio).round();
    }
    return EstimateBiasSlice(
      key: _s(j, ['key', 'id', 'project_id', 'tag_id', 'name', 'label']),
      label: _s(j, ['label', 'name', 'project_name', 'tag_name', 'title']),
      samples: _i(j, ['samples', 'count', 'task_count', 'n']),
      estimateMinutes: estimate,
      actualMinutes: actual,
    );
  }
}

class EstimateBias {
  const EstimateBias({
    this.overall,
    this.byProject = const [],
    this.byTag = const [],
  });

  final EstimateBiasSlice? overall;
  final List<EstimateBiasSlice> byProject;
  final List<EstimateBiasSlice> byTag;

  bool get isEmpty => overall == null || overall!.samples == 0;

  /// Pad for a task in [projectId] with [tagIds]: most specific slice
  /// with enough samples wins (project ≥3, then tag ≥3, then overall).
  double padFactorFor({String? projectId, List<String> tagIds = const []}) {
    for (final s in byProject) {
      if (s.key == projectId && s.samples >= 3) return s.padFactor;
    }
    for (final s in byTag) {
      if (tagIds.contains(s.key) && s.samples >= 3) return s.padFactor;
    }
    return overall?.padFactor ?? 1;
  }

  factory EstimateBias.fromData(dynamic data) {
    final j = mapFromData(data);
    final overallRaw = j['overall'];
    return EstimateBias(
      overall: overallRaw is Map
          ? EstimateBiasSlice.fromJson(Map<String, dynamic>.from(overallRaw))
          : (j.containsKey('ratio') || j.containsKey('samples')
              ? EstimateBiasSlice.fromJson({...j, 'label': 'overall'})
              : null),
      byProject: _listOf(j, ['by_project', 'projects'])
          .map(EstimateBiasSlice.fromJson)
          .toList(growable: false),
      byTag: _listOf(j, ['by_tag', 'tags'])
          .map(EstimateBiasSlice.fromJson)
          .toList(growable: false),
    );
  }

  /// Fallback from existing tasks: finished tasks carrying both an
  /// estimate and an actual duration, grouped by project and tag.
  static EstimateBias fromTasks(
    List<Map<String, dynamic>> tasks, {
    Map<String, String> projectNames = const {},
    Map<String, String> tagNames = const {},
  }) {
    final buckets = <String, EstimateBiasSlice>{};
    void add(String key, String label, int est, int act) {
      final prev = buckets[key];
      buckets[key] = EstimateBiasSlice(
        key: key,
        label: label,
        samples: (prev?.samples ?? 0) + 1,
        estimateMinutes: (prev?.estimateMinutes ?? 0) + est,
        actualMinutes: (prev?.actualMinutes ?? 0) + act,
      );
    }

    for (final t in tasks) {
      final est = parseApiDurationMinutes(
          firstOf(t, ['estimated_duration', 'estimated_minutes', 'estimate']));
      final act = parseApiDurationMinutes(
          firstOf(t, ['actual_duration', 'actual_minutes', 'actual']));
      if (est == null || act == null || est <= 0 || act <= 0) continue;
      add('overall', 'overall', est, act);
      final projectId = stringOrNull(firstOf(t, ['project_id', 'project']));
      if (projectId != null) {
        add(
            'p:$projectId',
            projectNames[projectId] ?? _s(t, ['project_name'], projectId),
            est,
            act);
      }
      for (final tagId in stringIdList(t['tags'] ?? t['tag_ids'])) {
        add('t:$tagId', tagNames[tagId] ?? tagId, est, act);
      }
    }
    List<EstimateBiasSlice> slices(String prefix) {
      final out = [
        for (final e in buckets.entries)
          if (e.key.startsWith(prefix))
            EstimateBiasSlice(
              key: e.key.substring(2),
              label: e.value.label,
              samples: e.value.samples,
              estimateMinutes: e.value.estimateMinutes,
              actualMinutes: e.value.actualMinutes,
            ),
      ]..sort((a, b) => b.samples.compareTo(a.samples));
      return out;
    }

    return EstimateBias(
      overall: buckets['overall'],
      byProject: slices('p:'),
      byTag: slices('t:'),
    );
  }
}

// ---------------------------------------------------------------------------
// 45 · Habit shrink suggestion
// ---------------------------------------------------------------------------

class HabitSuggestion {
  const HabitSuggestion({
    required this.id,
    required this.habitId,
    required this.habitTitle,
    required this.missedStreak,
    required this.currentTarget,
    required this.suggestedTarget,
    this.unit = '',
    this.reason = '',
  });

  final String id;
  final String habitId;
  final String habitTitle;
  final int missedStreak;
  final double currentTarget;
  final double suggestedTarget;
  final String unit;
  final String reason;

  factory HabitSuggestion.fromJson(Map<String, dynamic> j) {
    final habit = j['habit'] is Map
        ? Map<String, dynamic>.from(j['habit'] as Map)
        : const <String, dynamic>{};
    final current = _d(
        j,
        ['current_target_value', 'current_target', 'target_value', 'current'],
        _d(habit, ['target_value']));
    var suggested = _d(j, [
      'suggested_target_value',
      'suggested_target',
      'suggested_value',
      'suggested'
    ]);
    if (suggested <= 0 && current > 0) suggested = shrinkTarget(current);
    return HabitSuggestion(
      id: _s(j, ['id', 'suggestion_id'], _s(j, ['habit_id'])),
      habitId: _s(j, ['habit_id'], _s(habit, ['id'], _s(j, ['id']))),
      habitTitle:
          _s(j, ['habit_title', 'title', 'name'], _s(habit, ['title', 'name'])),
      missedStreak: _i(j,
          ['missed_streak', 'misses', 'missed_count', 'consecutive_misses'], 3),
      currentTarget: current,
      suggestedTarget: suggested,
      unit: _s(j, ['unit']),
      reason: _s(j, ['reason', 'message']),
    );
  }

  /// Half the target, rounded to a friendly step, never below 1
  /// (or 5 minutes for minute-sized targets).
  static double shrinkTarget(double current) {
    if (current <= 1) return current;
    final half = current / 2;
    if (current >= 20) return (half / 5).ceil() * 5;
    return half.ceilToDouble();
  }

  static List<HabitSuggestion> listFromData(dynamic data) =>
      mapListFromData(data)
          .map(HabitSuggestion.fromJson)
          .toList(growable: false);

  /// Fallback: habits whose recent record shows ≥3 misses in a row
  /// (server fields when present, else a dead streak with history).
  static List<HabitSuggestion> fromHabits(List<Map<String, dynamic>> habits) {
    final out = <HabitSuggestion>[];
    for (final h in habits) {
      final status = _s(h, ['status'], 'active');
      if (status != 'active' && status.isNotEmpty) continue;
      final stats = h['statistics'] is Map
          ? Map<String, dynamic>.from(h['statistics'] as Map)
          : const <String, dynamic>{};
      final goal = h['goal'] is Map
          ? Map<String, dynamic>.from(h['goal'] as Map)
          : const <String, dynamic>{};
      final misses = _i(h, ['missed_streak', 'consecutive_misses'],
          _i(stats, ['missed_streak', 'consecutive_misses']));
      final streak = _i(h, ['current_streak'], _i(stats, ['current_streak']));
      final total = _i(stats, ['total_completions', 'total_scheduled']);
      final deadStreak = streak == 0 && total >= 3;
      if (misses < 3 && !deadStreak) continue;
      final current = _d(h, ['target_value'], _d(goal, ['target_value']));
      if (current <= 1) continue;
      out.add(HabitSuggestion(
        id: _s(h, ['id']),
        habitId: _s(h, ['id']),
        habitTitle: _s(h, ['title', 'name']),
        missedStreak: misses >= 3 ? misses : 3,
        currentTarget: current,
        suggestedTarget: shrinkTarget(current),
        unit: _s(h, ['unit'], _s(goal, ['unit'])),
      ));
    }
    return out;
  }
}

// ---------------------------------------------------------------------------
// 54 · Age of Money, Sankey, treemap
// ---------------------------------------------------------------------------

class AgeOfMoney {
  const AgeOfMoney({this.days = 0, this.trend = const [], this.asOf});

  /// Weighted age, in days, of the rials most recently spent.
  final double days;

  /// (date, days) series for the trend sparkline, oldest first.
  final List<({DateTime date, double days})> trend;
  final DateTime? asOf;

  bool get isEmpty => days <= 0 && trend.isEmpty;

  factory AgeOfMoney.fromData(dynamic data) {
    final j = mapFromData(data);
    final points = _listOf(j, ['trend', 'series', 'points', 'history']);
    return AgeOfMoney(
      days: _d(j, ['days', 'age_days', 'age_of_money', 'value']),
      trend: [
        for (final p in points)
          if (_dt(p, ['date', 'day']) != null)
            (
              date: _dt(p, ['date', 'day'])!,
              days: _d(p, ['days', 'age_days', 'value']),
            ),
      ],
      asOf: _dt(j, ['as_of', 'date']),
    );
  }

  /// FIFO fallback from transactions: spend consumes the oldest
  /// income first; age = days between that income and the spend,
  /// weighted by amount over the most recent spends.
  static AgeOfMoney fromTransactions(List<Map<String, dynamic>> txns) {
    final rows = <({DateTime date, int amount, bool income})>[];
    for (final t in txns) {
      final date = _dt(t, ['date', 'occurred_at', 'created_at']);
      final amount = rialInt(firstOf(t, ['amount', 'value']));
      if (date == null || amount == 0) continue;
      final type = _s(t, ['transaction_type', 'type', 'kind']).toLowerCase();
      final income = type.contains('income') ||
          type.contains('credit') ||
          (type.isEmpty && amount > 0);
      rows.add((date: date, amount: amount.abs(), income: income));
    }
    rows.sort((a, b) => a.date.compareTo(b.date));
    final lots = <({DateTime date, int remaining})>[];
    final ages = <({DateTime date, double days, int amount})>[];
    for (final r in rows) {
      if (r.income) {
        lots.add((date: r.date, remaining: r.amount));
        continue;
      }
      var need = r.amount;
      while (need > 0 && lots.isNotEmpty) {
        final lot = lots.first;
        final take = math.min(need, lot.remaining);
        ages.add((
          date: r.date,
          days: r.date.difference(lot.date).inDays.toDouble(),
          amount: take,
        ));
        need -= take;
        lots[0] = (date: lot.date, remaining: lot.remaining - take);
        if (lots.first.remaining <= 0) lots.removeAt(0);
      }
    }
    if (ages.isEmpty) return const AgeOfMoney();
    final recent = ages.length > 40 ? ages.sublist(ages.length - 40) : ages;
    final totalAmount = recent.fold(0, (a, e) => a + e.amount);
    final weighted = totalAmount == 0
        ? 0.0
        : recent.fold(0.0, (a, e) => a + e.days * e.amount) / totalAmount;
    // Trend: rolling weighted age at each spend date (last 30 points).
    final trend = <({DateTime date, double days})>[];
    for (var i = 0; i < ages.length; i++) {
      final window = ages.sublist(math.max(0, i - 19), i + 1);
      final amt = window.fold(0, (a, e) => a + e.amount);
      if (amt > 0) {
        trend.add((
          date: ages[i].date,
          days: window.fold(0.0, (a, e) => a + e.days * e.amount) / amt,
        ));
      }
    }
    return AgeOfMoney(
      days: weighted,
      trend: trend.length > 30 ? trend.sublist(trend.length - 30) : trend,
      asOf: ages.last.date,
    );
  }
}

class SankeyNode {
  const SankeyNode({required this.id, required this.label, this.column = 0});
  final String id;
  final String label;

  /// 0 income, 1 envelope, 2 spend.
  final int column;

  factory SankeyNode.fromJson(Map<String, dynamic> j) => SankeyNode(
        id: _s(j, ['id', 'key', 'name', 'label']),
        label: _s(j, ['label', 'name', 'title', 'id']),
        column: _i(j, ['column', 'layer', 'depth', 'stage']),
      );
}

class SankeyLink {
  const SankeyLink({
    required this.sourceId,
    required this.targetId,
    required this.amountRial,
  });
  final String sourceId;
  final String targetId;
  final int amountRial;

  factory SankeyLink.fromJson(Map<String, dynamic> j) => SankeyLink(
        sourceId: _s(j, ['source_id', 'source', 'from_id', 'from']),
        targetId: _s(j, ['target_id', 'target', 'to_id', 'to']),
        amountRial: rialInt(firstOf(j, ['amount', 'value', 'amount_rial'])),
      );
}

class SankeyData {
  const SankeyData({this.nodes = const [], this.links = const []});
  final List<SankeyNode> nodes;
  final List<SankeyLink> links;

  bool get isEmpty => links.isEmpty;

  int totalFor(String nodeId, {required bool outgoing}) => links
      .where((l) => outgoing ? l.sourceId == nodeId : l.targetId == nodeId)
      .fold(0, (a, l) => a + l.amountRial);

  factory SankeyData.fromData(dynamic data) {
    final j = mapFromData(data);
    final nodes =
        _listOf(j, ['nodes']).map(SankeyNode.fromJson).toList(growable: false);
    final links = _listOf(j, ['links', 'flows', 'edges'])
        .map(SankeyLink.fromJson)
        .toList();
    if (nodes.isEmpty && links.isNotEmpty) {
      // Derive columns from link direction depth.
      final ids = <String>{};
      for (final l in links) {
        ids
          ..add(l.sourceId)
          ..add(l.targetId);
      }
      final sources = links.map((l) => l.sourceId).toSet();
      final targets = links.map((l) => l.targetId).toSet();
      return SankeyData(
        nodes: [
          for (final id in ids)
            SankeyNode(
              id: id,
              label: id,
              column: sources.contains(id) && !targets.contains(id)
                  ? 0
                  : targets.contains(id) && !sources.contains(id)
                      ? 2
                      : 1,
            ),
        ],
        links: links,
      );
    }
    return SankeyData(nodes: nodes, links: links);
  }

  /// Fallback from transactions + envelopes: income sources →
  /// envelope (or Unassigned) → spend category. Envelope assignment
  /// uses the transaction's envelope/category link when present.
  static SankeyData fromTransactions(
    List<Map<String, dynamic>> txns, {
    String unassignedLabel = 'Unassigned',
  }) {
    final flow = <(String, String), int>{};
    final labels = <String, String>{};
    final columns = <String, int>{};
    void node(String id, String label, int column) {
      labels[id] = label;
      columns[id] = column;
    }

    void addFlow(String from, String to, int amount) {
      if (amount <= 0) return;
      flow[(from, to)] = (flow[(from, to)] ?? 0) + amount;
    }

    var incomeTotal = 0;
    final spendByEnvelope = <String, int>{};
    for (final t in txns) {
      final amount = rialInt(firstOf(t, ['amount', 'value'])).abs();
      if (amount == 0) continue;
      final type = _s(t, ['transaction_type', 'type', 'kind']).toLowerCase();
      final envelope = _s(t, ['envelope_name', 'budget_name'],
          stringOrNull(firstOf(t, ['envelope_id', 'budget_id'])) ?? '');
      final envelopeId = envelope.isEmpty ? 'env:unassigned' : 'env:$envelope';
      node(envelopeId, envelope.isEmpty ? unassignedLabel : envelope, 1);
      if (type.contains('income') || type.contains('credit')) {
        final source =
            _s(t, ['payee_name', 'category_name', 'source'], 'Income');
        node('in:$source', source, 0);
        addFlow('in:$source', envelopeId, amount);
        incomeTotal += amount;
      } else if (type.contains('expense') ||
          type.contains('debit') ||
          type.isEmpty) {
        final category = _s(t, ['category_name', 'payee_name'], 'Other');
        node('out:$category', category, 2);
        addFlow(envelopeId, 'out:$category', amount);
        spendByEnvelope[envelopeId] =
            (spendByEnvelope[envelopeId] ?? 0) + amount;
      }
    }
    // Envelopes that spent without recorded income still need inflow
    // so band widths balance: attribute the gap to Unassigned income.
    if (incomeTotal == 0 && spendByEnvelope.isNotEmpty) {
      node('in:Income', 'Income', 0);
      spendByEnvelope
          .forEach((env, amount) => addFlow('in:Income', env, amount));
    }
    return SankeyData(
      nodes: [
        for (final e in labels.entries)
          SankeyNode(id: e.key, label: e.value, column: columns[e.key] ?? 1),
      ],
      links: [
        for (final e in flow.entries)
          SankeyLink(
              sourceId: e.key.$1, targetId: e.key.$2, amountRial: e.value),
      ],
    );
  }
}

class TreemapItem {
  const TreemapItem({
    required this.label,
    required this.amountRial,
    this.group = '',
  });
  final String label;
  final int amountRial;
  final String group;

  factory TreemapItem.fromJson(Map<String, dynamic> j) => TreemapItem(
        label: _s(j, ['label', 'name', 'title', 'project_name', 'area_name']),
        amountRial: rialInt(firstOf(j, ['amount', 'value', 'spent', 'total'])),
        group: _s(j, ['group', 'kind', 'type']),
      );
}

class TreemapData {
  const TreemapData({this.byProject = const [], this.byArea = const []});
  final List<TreemapItem> byProject;
  final List<TreemapItem> byArea;

  bool get isEmpty => byProject.isEmpty && byArea.isEmpty;

  factory TreemapData.fromData(dynamic data) {
    final j = mapFromData(data);
    List<TreemapItem> items(List<String> keys) => _listOf(j, keys)
        .map(TreemapItem.fromJson)
        .where((e) => e.amountRial > 0)
        .toList(growable: false);
    var project = items(['by_project', 'projects']);
    var area = items(['by_area', 'areas']);
    if (project.isEmpty && area.isEmpty) {
      final all = items(['items', 'results', 'data']);
      project = all.where((e) => e.group != 'area').toList();
      area = all.where((e) => e.group == 'area').toList();
    }
    return TreemapData(byProject: project, byArea: area);
  }

  /// Fallback: expense transactions grouped by project / area name.
  static TreemapData fromTransactions(
    List<Map<String, dynamic>> txns, {
    Map<String, String> projectNames = const {},
    Map<String, String> areaNames = const {},
    String otherLabel = 'Other',
  }) {
    final projects = <String, int>{};
    final areas = <String, int>{};
    for (final t in txns) {
      final type = _s(t, ['transaction_type', 'type', 'kind']).toLowerCase();
      if (type.contains('income') || type.contains('credit')) continue;
      final amount = rialInt(firstOf(t, ['amount', 'value'])).abs();
      if (amount == 0) continue;
      final projectId = stringOrNull(firstOf(t, ['project_id', 'project']));
      final projectLabel = _s(
          t,
          ['project_name'],
          projectId == null
              ? otherLabel
              : (projectNames[projectId] ?? projectId));
      projects[projectLabel] = (projects[projectLabel] ?? 0) + amount;
      final areaId = stringOrNull(firstOf(t, ['area_id', 'area']));
      final areaLabel = _s(t, ['area_name'],
          areaId == null ? otherLabel : (areaNames[areaId] ?? areaId));
      areas[areaLabel] = (areas[areaLabel] ?? 0) + amount;
    }
    List<TreemapItem> sorted(Map<String, int> m) => [
          for (final e in m.entries)
            TreemapItem(label: e.key, amountRial: e.value),
        ]..sort((a, b) => b.amountRial.compareTo(a.amountRial));
    return TreemapData(byProject: sorted(projects), byArea: sorted(areas));
  }
}

/// Squarified treemap layout (pure): returns a rect per item inside
/// [width]×[height], areas proportional to amount.
List<({TreemapItem item, double x, double y, double w, double h})>
    treemapLayout(List<TreemapItem> items, double width, double height) {
  final sorted = items.where((e) => e.amountRial > 0).toList()
    ..sort((a, b) => b.amountRial.compareTo(a.amountRial));
  if (sorted.isEmpty || width <= 0 || height <= 0) return const [];
  final total = sorted.fold(0, (a, e) => a + e.amountRial).toDouble();
  final scale = width * height / total;
  final out = <({TreemapItem item, double x, double y, double w, double h})>[];

  void layout(List<TreemapItem> row, double x, double y, double w, double h) {
    if (row.isEmpty) return;
    if (row.length == 1) {
      out.add((item: row.first, x: x, y: y, w: w, h: h));
      return;
    }
    // Split along the longer side at the point closest to half area.
    final rowTotal = row.fold(0, (a, e) => a + e.amountRial).toDouble();
    var acc = 0.0;
    var split = 1;
    for (var i = 0; i < row.length - 1; i++) {
      acc += row[i].amountRial;
      if (acc >= rowTotal / 2) {
        split = i + 1;
        break;
      }
      split = i + 1;
    }
    final first = row.sublist(0, split);
    final rest = row.sublist(split);
    final firstArea =
        first.fold(0, (a, e) => a + e.amountRial).toDouble() * scale;
    if (w >= h) {
      final fw = (firstArea / h).clamp(0, w).toDouble();
      layout(first, x, y, fw, h);
      layout(rest, x + fw, y, w - fw, h);
    } else {
      final fh = (firstArea / w).clamp(0, h).toDouble();
      layout(first, x, y, w, fh);
      layout(rest, x, y + fh, w, h - fh);
    }
  }

  layout(sorted, 0, 0, width, height);
  return out;
}

// ---------------------------------------------------------------------------
// 59 · Automation rules
// ---------------------------------------------------------------------------

class RuleRun {
  const RuleRun({
    required this.id,
    this.ranAt,
    this.status = '',
    this.detail = '',
    this.affectedCount = 0,
  });
  final String id;
  final DateTime? ranAt;
  final String status;
  final String detail;
  final int affectedCount;

  factory RuleRun.fromJson(Map<String, dynamic> j) => RuleRun(
        id: _s(j, ['id', 'run_id']),
        ranAt: _dt(j, ['ran_at', 'created_at', 'started_at', 'at']),
        status: _s(j, ['status', 'result', 'outcome']),
        detail: _s(j, ['detail', 'message', 'summary', 'error']),
        affectedCount: _i(j, ['affected_count', 'affected', 'items', 'count']),
      );

  static List<RuleRun> listFromData(dynamic data) =>
      mapListFromData(data).map(RuleRun.fromJson).toList(growable: false);
}

class AutomationRule {
  const AutomationRule({
    required this.id,
    required this.title,
    this.trigger = '',
    this.action = '',
    this.enabled = true,
    this.lastRunAt,
    this.runCount = 0,
    this.isDefault = false,
  });

  final String id;
  final String title;
  final String trigger;
  final String action;
  final bool enabled;
  final DateTime? lastRunAt;
  final int runCount;
  final bool isDefault;

  AutomationRule copyWith({bool? enabled}) => AutomationRule(
        id: id,
        title: title,
        trigger: trigger,
        action: action,
        enabled: enabled ?? this.enabled,
        lastRunAt: lastRunAt,
        runCount: runCount,
        isDefault: isDefault,
      );

  factory AutomationRule.fromJson(Map<String, dynamic> j) => AutomationRule(
        id: _s(j, ['key', 'id', 'rule_id', 'slug']),
        title: _s(j, ['title', 'name', 'label']),
        trigger: _s(j, ['trigger', 'when', 'condition', 'trigger_label']),
        action: _s(j, ['action', 'then', 'effect', 'action_label']),
        enabled: _b(j, ['enabled', 'is_enabled', 'active', 'is_active'], true),
        lastRunAt: _dt(j, ['last_run_at', 'last_run', 'last_ran_at']),
        runCount: _i(j, ['run_count', 'runs', 'times_run']),
        isDefault: _b(j, ['is_default', 'default', 'builtin']),
      );

  static List<AutomationRule> listFromData(dynamic data) =>
      mapListFromData(data)
          .map(AutomationRule.fromJson)
          .toList(growable: false);

  /// The 6–8 default rules from the spec (feature 59), shown when the
  /// backend has not seeded them yet so the page is never a dead end.
  static const defaults = <AutomationRule>[
    AutomationRule(
      id: 'task-done-kr',
      title: 'Task done → log to key result',
      trigger: 'A task linked to a goal is completed',
      action: 'Record progress on the linked key result',
      isDefault: true,
    ),
    AutomationRule(
      id: 'envelope-overspend',
      title: 'Envelope overspend → review task',
      trigger: 'Spending passes an envelope balance',
      action: 'Create a planner review task',
      isDefault: true,
    ),
    AutomationRule(
      id: 'contact-cadence',
      title: 'Contact cadence overdue → today',
      trigger: 'A person passes their contact rhythm',
      action: 'Surface them in today with open promises',
      isDefault: true,
    ),
    AutomationRule(
      id: 'habit-missed-shrink',
      title: 'Habit missed 3× → shrink suggestion',
      trigger: 'A habit is missed three times in a row',
      action: 'Suggest a smaller target',
      isDefault: true,
    ),
    AutomationRule(
      id: 'project-done-archive',
      title: 'Project done → archive its notes',
      trigger: 'A project is completed',
      action: 'Archive notes linked to the project',
      isDefault: true,
    ),
    AutomationRule(
      id: 'deadline-near',
      title: 'Deadline near → notification',
      trigger: 'A deadline is within 48 hours',
      action: 'Send a notification with a direct action',
      isDefault: true,
    ),
    AutomationRule(
      id: 'envelope-funding',
      title: 'Envelope funding day → planner task',
      trigger: 'Monthly envelope funding is due',
      action: 'Create the funding task in the planner',
      isDefault: true,
    ),
  ];
}

// ---------------------------------------------------------------------------
// 61 · Notification digest + quiet window
// ---------------------------------------------------------------------------

class DigestItem {
  const DigestItem({
    required this.id,
    required this.title,
    this.body = '',
    this.kind = 'general',
    this.isRead = false,
    this.url,
    this.actionLabel = '',
    this.createdAt,
  });

  final String id;
  final String title;
  final String body;
  final String kind;
  final bool isRead;
  final String? url;

  /// Direct-action label from the server (e.g. "Open task").
  final String actionLabel;
  final DateTime? createdAt;

  DigestItem copyWith({bool? isRead}) => DigestItem(
        id: id,
        title: title,
        body: body,
        kind: kind,
        isRead: isRead ?? this.isRead,
        url: url,
        actionLabel: actionLabel,
        createdAt: createdAt,
      );

  factory DigestItem.fromJson(Map<String, dynamic> j) => DigestItem(
        id: _s(j, ['id', 'notification_id']),
        title: _s(j, ['title', 'headline']),
        body: _s(j, ['body', 'message', 'text']),
        kind: _s(j, ['kind', 'type', 'category'], 'general'),
        isRead: _b(j, ['is_read', 'read']) || j['read_at'] != null,
        url: stringOrNull(firstOf(j, ['url', 'link', 'target_url', 'route'])),
        actionLabel: _s(j, ['action_label', 'action', 'cta'], ''),
        createdAt: _dt(j, ['created_at', 'at']),
      );
}

class DigestGroup {
  const DigestGroup({required this.kind, required this.items});
  final String kind;
  final List<DigestItem> items;
  int get unread => items.where((e) => !e.isRead).length;
}

class NotificationDigest {
  const NotificationDigest({this.groups = const [], this.generatedAt});
  final List<DigestGroup> groups;
  final DateTime? generatedAt;

  bool get isEmpty => groups.every((g) => g.items.isEmpty);
  int get unreadCount => groups.fold(0, (a, g) => a + g.unread);
  int get totalCount => groups.fold(0, (a, g) => a + g.items.length);

  factory NotificationDigest.fromData(dynamic data) {
    final j = mapFromData(data);
    final rawGroups = _listOf(j, ['groups', 'sections']);
    if (rawGroups.isNotEmpty) {
      return NotificationDigest(
        groups: [
          for (final g in rawGroups)
            DigestGroup(
              kind: _s(g, ['kind', 'type', 'category', 'title'], 'general'),
              items: _listOf(g, ['items', 'notifications'])
                  .map(DigestItem.fromJson)
                  .toList(growable: false),
            ),
        ],
        generatedAt: _dt(j, ['generated_at', 'date']),
      );
    }
    final items = mapListFromData(data).map(DigestItem.fromJson).toList();
    final flat = items.isNotEmpty
        ? items
        : _listOf(j, ['items', 'notifications'])
            .map(DigestItem.fromJson)
            .toList();
    return NotificationDigest.fromItems(flat);
  }

  /// Grouping fallback from the plain notification list: dedupe by
  /// kind+title (feature 61), newest first inside each group.
  static NotificationDigest fromItems(List<DigestItem> items) {
    final seen = <String>{};
    final byKind = <String, List<DigestItem>>{};
    for (final item in items) {
      final dedupeKey = '${item.kind}|${item.title}';
      if (!item.isRead && !seen.add(dedupeKey)) continue;
      byKind.putIfAbsent(item.kind, () => []).add(item);
    }
    final groups = [
      for (final e in byKind.entries)
        DigestGroup(
          kind: e.key,
          items: e.value
            ..sort((a, b) => (b.createdAt ?? DateTime(1970))
                .compareTo(a.createdAt ?? DateTime(1970))),
        ),
    ]..sort((a, b) => b.unread.compareTo(a.unread));
    return NotificationDigest(groups: groups);
  }
}

class QuietWindow {
  const QuietWindow({
    this.enabled = true,
    this.fromHour = 23,
    this.fromMinute = 0,
    this.toHour = 8,
    this.toMinute = 0,
    this.digestHour = 8,
    this.digestMinute = 0,
  });

  final bool enabled;
  final int fromHour;
  final int fromMinute;
  final int toHour;
  final int toMinute;
  final int digestHour;
  final int digestMinute;

  bool contains(DateTime time) {
    if (!enabled) return false;
    final minutes = time.hour * 60 + time.minute;
    final from = fromHour * 60 + fromMinute;
    final to = toHour * 60 + toMinute;
    if (from == to) return false;
    return from < to
        ? minutes >= from && minutes < to
        : minutes >= from || minutes < to;
  }

  QuietWindow copyWith({
    bool? enabled,
    int? fromHour,
    int? fromMinute,
    int? toHour,
    int? toMinute,
    int? digestHour,
    int? digestMinute,
  }) =>
      QuietWindow(
        enabled: enabled ?? this.enabled,
        fromHour: fromHour ?? this.fromHour,
        fromMinute: fromMinute ?? this.fromMinute,
        toHour: toHour ?? this.toHour,
        toMinute: toMinute ?? this.toMinute,
        digestHour: digestHour ?? this.digestHour,
        digestMinute: digestMinute ?? this.digestMinute,
      );

  Map<String, dynamic> toJson() => {
        'quiet_enabled': enabled,
        'quiet_from': _hhmm(fromHour, fromMinute),
        'quiet_to': _hhmm(toHour, toMinute),
        'digest_at': _hhmm(digestHour, digestMinute),
      };

  static String _hhmm(int h, int m) =>
      '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}';

  factory QuietWindow.fromData(dynamic data) {
    final j = mapFromData(data);
    final nested = j['quiet_window'] is Map
        ? Map<String, dynamic>.from(j['quiet_window'] as Map)
        : j;
    (int, int) parseTime(List<String> keys, int dh, int dm) {
      final raw = firstOf(nested, keys) ?? firstOf(j, keys);
      if (raw is num) return (raw.toInt().clamp(0, 23), 0);
      final match =
          RegExp(r'(\d{1,2}):(\d{2})').firstMatch(raw?.toString() ?? '');
      if (match == null) return (dh, dm);
      return (
        int.parse(match.group(1)!).clamp(0, 23),
        int.parse(match.group(2)!).clamp(0, 59),
      );
    }

    final from = parseTime(['quiet_from', 'from', 'start'], 23, 0);
    final to = parseTime(['quiet_to', 'to', 'end'], 8, 0);
    final digest = parseTime(['digest_at', 'digest_time'], 8, 0);
    return QuietWindow(
      enabled: _b(nested, ['quiet_enabled', 'enabled'], true),
      fromHour: from.$1,
      fromMinute: from.$2,
      toHour: to.$1,
      toMinute: to.$2,
      digestHour: digest.$1,
      digestMinute: digest.$2,
    );
  }
}

// ---------------------------------------------------------------------------
// 66 · Correlation + year heatmap; 67 · weekly adherence
// ---------------------------------------------------------------------------

class CorrelationPair {
  const CorrelationPair({
    required this.leftLabel,
    required this.rightLabel,
    required this.coefficient,
    this.samples = 0,
    this.note = '',
  });

  final String leftLabel;
  final String rightLabel;

  /// Pearson r, −1…1.
  final double coefficient;
  final int samples;
  final String note;

  double get strength => coefficient.abs();

  factory CorrelationPair.fromJson(Map<String, dynamic> j) => CorrelationPair(
        leftLabel: _s(j, ['left_label', 'left', 'a_label', 'x_label', 'a']),
        rightLabel: _s(j, ['right_label', 'right', 'b_label', 'y_label', 'b']),
        coefficient: _d(j, ['coefficient', 'r', 'correlation', 'value'])
            .clamp(-1, 1)
            .toDouble(),
        samples: _i(j, ['sample_days', 'samples', 'n', 'days']),
        note: _s(j, ['note', 'insight', 'message']),
      );

  static List<CorrelationPair> listFromData(dynamic data) {
    final j = mapFromData(data);
    final rows = _listOf(j, ['pairs', 'correlations', 'items']);
    final list = rows.isNotEmpty ? rows : mapListFromData(data);
    return list
        .map(CorrelationPair.fromJson)
        .where((p) => p.leftLabel.isNotEmpty)
        .toList(growable: false);
  }

  /// Pearson correlation of two daily series (pure, testable).
  static double pearson(List<double> xs, List<double> ys) {
    final n = math.min(xs.length, ys.length);
    if (n < 3) return 0;
    final mx = xs.take(n).reduce((a, b) => a + b) / n;
    final my = ys.take(n).reduce((a, b) => a + b) / n;
    var num = 0.0, dx = 0.0, dy = 0.0;
    for (var i = 0; i < n; i++) {
      num += (xs[i] - mx) * (ys[i] - my);
      dx += (xs[i] - mx) * (xs[i] - mx);
      dy += (ys[i] - my) * (ys[i] - my);
    }
    if (dx == 0 || dy == 0) return 0;
    return (num / math.sqrt(dx * dy)).clamp(-1, 1).toDouble();
  }

  /// Fallback from DailySummary-shaped rows: correlate the numeric
  /// daily metrics pairwise, strongest first.
  static List<CorrelationPair> fromDailySummaries(
      List<Map<String, dynamic>> rows) {
    const metrics = <String, String>{
      'tasks_done': 'Tasks done',
      'focus_minutes': 'Focus minutes',
      'habit_score': 'Habit score',
      'spend_rial': 'Spend (rial)',
      'people_touched': 'People touched',
      'energy': 'Energy',
    };
    final series = <String, List<double>>{};
    for (final entry in metrics.entries) {
      final values = [
        for (final r in rows)
          if (doubleOrNull(r[entry.key]) != null) doubleOrNull(r[entry.key])!,
      ];
      if (values.length >= 7) series[entry.value] = values;
    }
    final labels = series.keys.toList();
    final out = <CorrelationPair>[];
    for (var i = 0; i < labels.length; i++) {
      for (var k = i + 1; k < labels.length; k++) {
        final r = pearson(series[labels[i]]!, series[labels[k]]!);
        if (r.abs() >= 0.2) {
          out.add(CorrelationPair(
            leftLabel: labels[i],
            rightLabel: labels[k],
            coefficient: r,
            samples:
                math.min(series[labels[i]]!.length, series[labels[k]]!.length),
          ));
        }
      }
    }
    out.sort((a, b) => b.strength.compareTo(a.strength));
    return out.take(6).toList(growable: false);
  }
}

/// One Jalali day cell of the year heatmap.
class HeatmapDay {
  const HeatmapDay({
    required this.date,
    required this.intensity,
    this.tasksDone = 0,
    this.focusMinutes = 0,
    this.habitScore = 0,
    this.spendRial = 0,
  });

  final DateTime date;

  /// 0–1 rolled-up intensity.
  final double intensity;
  final int tasksDone;
  final int focusMinutes;
  final double habitScore;
  final int spendRial;

  JalaliDate get jalali => JalaliDate.fromDateTime(date);

  factory HeatmapDay.fromJson(Map<String, dynamic> j) {
    var intensity = _d(j, ['intensity', 'score', 'value'], -1);
    if (intensity < 0) {
      intensity = _d(j, ['level']) / 4; // canonical level is 0-4
    } else if (intensity > 1) {
      intensity = intensity / 100;
    }
    return HeatmapDay(
      date: _dt(j, ['date', 'day']) ?? DateTime.now(),
      intensity: intensity.clamp(0, 1).toDouble(),
      tasksDone: _i(j, ['tasks_done', 'tasks']),
      focusMinutes: _i(j, ['focus_minutes', 'focus']),
      habitScore: _d(j, ['habit_score', 'habits']),
      spendRial: rialInt(firstOf(j, ['spend_rial', 'spend'])),
    );
  }

  static List<HeatmapDay> listFromData(dynamic data) {
    final j = mapFromData(data);
    final rows = _listOf(j, ['days', 'cells', 'items']);
    final list = rows.isNotEmpty ? rows : mapListFromData(data);
    return list.map(HeatmapDay.fromJson).toList(growable: false);
  }

  /// Fallback: intensity from DailySummary rows, normalized per metric.
  static List<HeatmapDay> fromDailySummaries(List<Map<String, dynamic>> rows) {
    final parsed = <HeatmapDay>[];
    var maxTasks = 1, maxFocus = 1;
    for (final r in rows) {
      maxTasks = math.max(maxTasks, _i(r, ['tasks_done', 'tasks']));
      maxFocus = math.max(maxFocus, _i(r, ['focus_minutes', 'focus']));
    }
    for (final r in rows) {
      final date = _dt(r, ['date', 'day']);
      if (date == null) continue;
      final tasks = _i(r, ['tasks_done', 'tasks']);
      final focus = _i(r, ['focus_minutes', 'focus']);
      var habit = _d(r, ['habit_score', 'habits']);
      if (habit > 1) habit = habit / 100;
      final intensity =
          (tasks / maxTasks * 0.4 + focus / maxFocus * 0.4 + habit * 0.2)
              .clamp(0, 1)
              .toDouble();
      parsed.add(HeatmapDay(
        date: DateTime(date.year, date.month, date.day),
        intensity: intensity,
        tasksDone: tasks,
        focusMinutes: focus,
        habitScore: habit,
        spendRial: rialInt(firstOf(r, ['spend_rial', 'spend'])),
      ));
    }
    parsed.sort((a, b) => a.date.compareTo(b.date));
    return parsed;
  }
}

class AdherenceWeek {
  const AdherenceWeek({
    required this.weekStart,
    required this.plannedBlocks,
    required this.keptBlocks,
  });

  /// Saturday of the Jalali week.
  final DateTime weekStart;
  final int plannedBlocks;
  final int keptBlocks;

  double get score => plannedBlocks <= 0
      ? 0
      : (keptBlocks / plannedBlocks).clamp(0, 1).toDouble();

  factory AdherenceWeek.fromJson(Map<String, dynamic> j) {
    final planned =
        _i(j, ['planned_blocks', 'planned_block_minutes', 'planned', 'total']);
    var kept = _i(
        j, ['kept_blocks', 'kept_block_minutes', 'kept', 'done', 'completed']);
    if (kept == 0 && planned > 0) {
      var score = _d(j, ['score', 'adherence', 'rate']);
      if (score > 1) score = score / 100;
      kept = (planned * score).round();
    }
    return AdherenceWeek(
      weekStart: _dt(j, ['week_start', 'start', 'date']) ?? DateTime.now(),
      plannedBlocks: planned,
      keptBlocks: kept,
    );
  }

  static List<AdherenceWeek> listFromData(dynamic data) {
    final j = mapFromData(data);
    final rows = _listOf(j, ['trend', 'weeks', 'items', 'series']);
    final list = rows.isNotEmpty ? rows : mapListFromData(data);
    final out = list.map(AdherenceWeek.fromJson).toList()
      ..sort((a, b) => a.weekStart.compareTo(b.weekStart));
    return out;
  }

  /// Saturday-first week start for [date] (Jalali week convention).
  static DateTime saturdayOf(DateTime date) {
    final day = DateTime(date.year, date.month, date.day);
    // DateTime.weekday: Mon=1 … Sat=6, Sun=7. Offset back to Saturday.
    final offset = (day.weekday + 1) % 7;
    return day.subtract(Duration(days: offset));
  }

  /// Fallback from time blocks: a block counts as kept when it is
  /// marked done/completed or its task finished; planned = all past
  /// blocks in the week.
  static List<AdherenceWeek> fromTimeBlocks(
    List<Map<String, dynamic>> blocks, {
    DateTime? now,
  }) {
    final reference = now ?? DateTime.now();
    final byWeek = <DateTime, ({int planned, int kept})>{};
    for (final b in blocks) {
      final start = _dt(b, ['start', 'start_at', 'starts_at']);
      if (start == null || start.isAfter(reference)) continue;
      final week = saturdayOf(start);
      final status = _s(b, ['status', 'state']).toLowerCase();
      final kept = status.contains('done') ||
          status.contains('complete') ||
          status.contains('kept') ||
          _b(b, ['is_done', 'completed', 'kept']);
      final prev = byWeek[week] ?? (planned: 0, kept: 0);
      byWeek[week] = (
        planned: prev.planned + 1,
        kept: prev.kept + (kept ? 1 : 0),
      );
    }
    final weeks = byWeek.keys.toList()..sort();
    return [
      for (final w in weeks)
        AdherenceWeek(
          weekStart: w,
          plannedBlocks: byWeek[w]!.planned,
          keptBlocks: byWeek[w]!.kept,
        ),
    ];
  }
}
