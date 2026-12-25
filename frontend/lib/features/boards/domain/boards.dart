/// Phase-2 boards & views domain: SavedView config, cross-module week
/// board, dashboard KPIs, habit heatmap, orphan report, finance series,
/// plus the pure derivations the boards group by (horizon, cadence,
/// goal health, envelope funding) and note templates / PARA buckets.
///
/// Everything parses tolerantly: the backend is built in parallel, so
/// alias keys and envelope variants degrade to data, never a crash.
library;

import '../../../core/api/decode_helpers.dart';
import '../../../core/utils/jalali.dart';
import '../../../core/utils/parsing.dart';

// ---------------------------------------------------------------------------
// SavedView (feature 15)
// ---------------------------------------------------------------------------

enum ViewLayout {
  list('list'),
  board('board'),
  timeline('timeline'),
  calendar('calendar'),
  heatmap('heatmap');

  const ViewLayout(this.wire);
  final String wire;

  static ViewLayout fromWire(String? value) => ViewLayout.values
      .firstWhere((e) => e.wire == value, orElse: () => ViewLayout.list);
}

/// `{module, filter_json, sort, layout, group_by}` — every board and
/// dashboard widget is a SavedView over the same data, not new data.
class SavedView {
  const SavedView({
    this.id = '',
    required this.name,
    required this.module,
    this.layout = ViewLayout.list,
    this.groupBy,
    this.sort,
    this.filter = const {},
    this.isDefault = false,
  });

  final String id;
  final String name;

  /// tasks | projects | goals | people | habits | finance | notes
  final String module;
  final ViewLayout layout;
  final String? groupBy;
  final String? sort;
  final Map<String, dynamic> filter;
  final bool isDefault;

  SavedView copyWith({
    String? id,
    String? name,
    ViewLayout? layout,
    String? groupBy,
    String? sort,
    Map<String, dynamic>? filter,
    bool? isDefault,
  }) =>
      SavedView(
        id: id ?? this.id,
        name: name ?? this.name,
        module: module,
        layout: layout ?? this.layout,
        groupBy: groupBy ?? this.groupBy,
        sort: sort ?? this.sort,
        filter: filter ?? this.filter,
        isDefault: isDefault ?? this.isDefault,
      );

  factory SavedView.fromJson(Map<String, dynamic> json) {
    final rawFilter = firstOf(json, ['filter_json', 'filter', 'filters']);
    return SavedView(
      id: (json['id'] ?? '').toString(),
      name: (firstOf(json, ['name', 'title']) ?? '').toString(),
      module:
          (firstOf(json, ['module', 'entity_type', 'kind']) ?? '').toString(),
      layout: ViewLayout.fromWire(
          firstOf(json, ['layout', 'view_type', 'type'])?.toString()),
      groupBy: stringOrNull(firstOf(json, ['group_by', 'groupBy'])),
      sort: stringOrNull(firstOf(json, ['sort', 'ordering', 'order_by'])),
      filter:
          rawFilter is Map ? Map<String, dynamic>.from(rawFilter) : const {},
      isDefault: boolOr(firstOf(json, ['is_default', 'default'])),
    );
  }

  Map<String, dynamic> toJson() => {
        if (id.isNotEmpty) 'id': id,
        'name': name,
        'module': module,
        'layout': layout.wire,
        'group_by': groupBy,
        'sort': sort,
        'filter_json': filter,
        'is_default': isDefault,
      };
}

// ---------------------------------------------------------------------------
// Week board (feature 17)
// ---------------------------------------------------------------------------

enum WeekCardKind { task, habit, event, promise, alert, other }

WeekCardKind weekCardKindFrom(String raw) => switch (raw.toLowerCase()) {
      'task' || 'tasks' => WeekCardKind.task,
      'habit' || 'habits' => WeekCardKind.habit,
      'event' || 'events' || 'calendar_event' => WeekCardKind.event,
      'promise' || 'promises' || 'person' || 'contact' => WeekCardKind.promise,
      'alert' || 'alerts' || 'budget_alert' || 'budget' => WeekCardKind.alert,
      _ => WeekCardKind.other,
    };

class WeekCard {
  const WeekCard({
    required this.id,
    required this.kind,
    this.title = '',
    this.subtitle = '',
    this.date,
    this.done = false,
    this.raw = const {},
  });

  final String id;
  final WeekCardKind kind;
  final String title;
  final String subtitle;
  final DateTime? date;
  final bool done;
  final Map<String, dynamic> raw;

  /// Only tasks (due date) and promises (follow-up) reschedule by drag;
  /// habits/events/alerts are anchored to their day.
  bool get draggable =>
      kind == WeekCardKind.task || kind == WeekCardKind.promise;

  WeekCard copyWith({DateTime? date}) => WeekCard(
        id: id,
        kind: kind,
        title: title,
        subtitle: subtitle,
        date: date ?? this.date,
        done: done,
        raw: raw,
      );

  factory WeekCard.fromJson(Map<String, dynamic> json, WeekCardKind kind) {
    final person = firstOf(json, ['contact_name', 'person_name', 'person']);
    return WeekCard(
      id: (firstOf(json, ['id', 'task_id', 'habit_id', 'event_id']) ?? '')
          .toString(),
      kind: json['kind'] != null || json['type'] != null
          ? weekCardKindFrom((json['kind'] ?? json['type']).toString())
          : kind,
      title: (firstOf(json, ['title', 'name', 'label', 'message']) ?? '')
          .toString(),
      subtitle: (firstOf(json, [
                'subtitle',
                'description',
                'context',
                'project_name',
                'status',
              ]) ??
              (person is String ? person : null) ??
              '')
          .toString(),
      date: parseApiDateTime(
          firstOf(json, ['date', 'due_date', 'start', 'start_at', 'day'])),
      done: boolOr(firstOf(json, ['done', 'is_done', 'completed'])) ||
          json['status'] == 'done' ||
          json['status'] == 'completed',
      raw: json,
    );
  }
}

class WeekDay {
  const WeekDay({
    required this.date,
    this.jalaliLabel,
    this.cards = const [],
  });

  final DateTime date;

  /// Server-provided Jalali label; UI falls back to local conversion.
  final String? jalaliLabel;
  final List<WeekCard> cards;

  WeekDay copyWith({List<WeekCard>? cards}) => WeekDay(
        date: date,
        jalaliLabel: jalaliLabel,
        cards: cards ?? this.cards,
      );

  factory WeekDay.fromJson(Map<String, dynamic> json) {
    final date =
        parseApiDateTime(firstOf(json, ['date', 'day', 'gregorian_date'])) ??
            DateTime.now();
    final cards = <WeekCard>[];
    void add(String key, WeekCardKind kind) {
      final raw = json[key];
      if (raw is List) {
        cards.addAll(raw
            .whereType<Map>()
            .map((e) => WeekCard.fromJson(Map<String, dynamic>.from(e), kind)));
      }
    }

    add('tasks', WeekCardKind.task);
    add('habits', WeekCardKind.habit);
    add('events', WeekCardKind.event);
    add('promises', WeekCardKind.promise);
    add('alerts', WeekCardKind.alert);
    add('budget_alerts', WeekCardKind.alert);
    add('cards', WeekCardKind.other);
    add('items', WeekCardKind.other);
    return WeekDay(
      date: DateTime(date.year, date.month, date.day),
      jalaliLabel:
          stringOrNull(firstOf(json, ['jalali_label', 'jalali', 'label'])),
      cards: cards,
    );
  }
}

class WeekBoard {
  const WeekBoard({required this.days});
  final List<WeekDay> days;

  factory WeekBoard.fromData(dynamic data, {required DateTime anchor}) {
    final map = mapFromData(data);
    final rawDays = map['days'] ?? map['week'] ?? data;
    var days = <WeekDay>[];
    if (rawDays is List) {
      days = rawDays
          .whereType<Map>()
          .map((e) => WeekDay.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    }
    // Always render a full Saturday–Friday week, filling gaps locally.
    final saturday = startOfAppWeek(anchor, 'fa');
    final byDate = {
      for (final d in days) formatApiDate(d.date): d,
    };
    return WeekBoard(days: [
      for (var i = 0; i < 7; i++)
        byDate[formatApiDate(saturday.add(Duration(days: i)))] ??
            WeekDay(date: saturday.add(Duration(days: i))),
    ]);
  }

  /// Optimistic local move; returns the new board (rollback = keep old).
  WeekBoard moveCard(WeekCard card, DateTime toDay) {
    final target = DateTime(toDay.year, toDay.month, toDay.day);
    return WeekBoard(days: [
      for (final day in days)
        if (day.date == target)
          day.copyWith(cards: [
            ...day.cards.where((c) => c.id != card.id),
            card.copyWith(date: target),
          ])
        else
          day.copyWith(cards: day.cards.where((c) => c.id != card.id).toList()),
    ]);
  }
}

// ---------------------------------------------------------------------------
// Dashboard KPIs (feature 25)
// ---------------------------------------------------------------------------

class Kpi {
  const Kpi({
    required this.key,
    this.label = '',
    this.value = '',
    this.delta,
    this.deltaLabel,
    this.sparkline = const [],
    this.currency,
    this.route,
    this.positiveIsGood = true,
  });

  final String key;
  final String label;

  /// Verbatim display value (money stays a decimal string).
  final String value;
  final double? delta;
  final String? deltaLabel;
  final List<double> sparkline;
  final String? currency;
  final String? route;
  final bool positiveIsGood;

  factory Kpi.fromJson(Map<String, dynamic> json) {
    final rawSpark = firstOf(json, ['sparkline', 'series', 'trend', 'history']);
    return Kpi(
      key: (firstOf(json, ['key', 'id', 'name']) ?? '').toString(),
      label: (firstOf(json, ['label', 'title', 'name']) ?? '').toString(),
      value: (firstOf(json, ['value', 'amount', 'total']) ?? '').toString(),
      delta: doubleOrNull(firstOf(
          json, ['delta', 'change', 'delta_percent', 'change_percent'])),
      deltaLabel: stringOrNull(firstOf(json, ['delta_label', 'change_label'])),
      sparkline: rawSpark is List
          ? rawSpark
              .map((e) => e is Map
                  ? doubleOrNull(firstOf(Map<String, dynamic>.from(e),
                          ['value', 'amount', 'total', 'count'])) ??
                      0
                  : doubleOrNull(e) ?? 0)
              .toList(growable: false)
          : const [],
      currency:
          stringOrNull(firstOf(json, ['currency', 'currency_code', 'unit'])),
      route: stringOrNull(firstOf(json, ['route', 'url', 'link', 'path'])),
      positiveIsGood: boolOr(json['positive_is_good'], fallback: true),
    );
  }
}

/// Max 9 KPI cards on the home dashboard (spec 25).
List<Kpi> capKpis(List<Kpi> kpis) => kpis.take(9).toList(growable: false);

class LinkedViewItem {
  const LinkedViewItem({
    this.id = '',
    this.title = '',
    this.subtitle = '',
    this.route,
  });
  final String id;
  final String title;
  final String subtitle;
  final String? route;

  factory LinkedViewItem.fromJson(Map<String, dynamic> json) => LinkedViewItem(
        id: (json['id'] ?? '').toString(),
        title: (firstOf(json, ['title', 'name', 'label']) ?? '').toString(),
        subtitle:
            (firstOf(json, ['subtitle', 'context', 'status', 'description']) ??
                    '')
                .toString(),
        route: stringOrNull(firstOf(json, ['route', 'url', 'path'])),
      );
}

class DashboardHome {
  const DashboardHome({
    this.kpis = const [],
    this.today = const [],
    this.goalsAtRisk = const [],
    this.overduePeople = const [],
    this.budgetAlerts = const [],
    this.projectsNoNextAction = const [],
  });

  final List<Kpi> kpis;
  final List<LinkedViewItem> today;
  final List<LinkedViewItem> goalsAtRisk;
  final List<LinkedViewItem> overduePeople;
  final List<LinkedViewItem> budgetAlerts;
  final List<LinkedViewItem> projectsNoNextAction;

  factory DashboardHome.fromData(dynamic data) {
    final map = mapFromData(data);
    List<LinkedViewItem> items(List<String> keys) {
      final raw = firstOf(map, keys);
      if (raw is List) {
        return raw
            .whereType<Map>()
            .map((e) => LinkedViewItem.fromJson(Map<String, dynamic>.from(e)))
            .toList(growable: false);
      }
      if (raw is Map) {
        final inner = firstOf(Map<String, dynamic>.from(raw),
            ['items', 'results', 'active', 'due_today', 'overdue']);
        if (inner is List) {
          return inner
              .whereType<Map>()
              .map((e) => LinkedViewItem.fromJson(Map<String, dynamic>.from(e)))
              .toList(growable: false);
        }
      }
      return const [];
    }

    final rawKpis = firstOf(map, ['kpis', 'kpi_cards', 'cards', 'metrics']);
    var kpis = <Kpi>[];
    if (rawKpis is List) {
      kpis = rawKpis
          .whereType<Map>()
          .map((e) => Kpi.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    } else if (rawKpis is Map) {
      kpis = rawKpis.entries
          .map((e) => e.value is Map
              ? Kpi.fromJson({
                  'key': e.key,
                  ...Map<String, dynamic>.from(e.value as Map),
                })
              : Kpi(key: e.key.toString(), value: e.value.toString()))
          .toList();
    }
    // Fallback: derive headline KPIs from the legacy dashboard sections
    // so the home renders before the backend ships kpis[].
    if (kpis.isEmpty) kpis = _derivedKpis(map);
    final linked = map['linked_views'] is Map
        ? Map<String, dynamic>.from(map['linked_views'] as Map)
        : map;
    List<LinkedViewItem> linkedItems(List<String> keys) {
      final saved = map;
      // Reuse [items] against the linked map by temporary swap is not
      // possible; parse directly.
      final raw = firstOf(linked, keys);
      if (raw is List) {
        return raw
            .whereType<Map>()
            .map((e) => LinkedViewItem.fromJson(Map<String, dynamic>.from(e)))
            .toList(growable: false);
      }
      return identical(linked, saved) ? const [] : items(keys);
    }

    return DashboardHome(
      kpis: capKpis(kpis),
      today: linkedItems(['today', 'due_today', 'tasks_today']),
      goalsAtRisk: linkedItems(['goals_at_risk', 'at_risk_goals']),
      overduePeople:
          linkedItems(['overdue_people', 'people_overdue', 'cadence_overdue']),
      budgetAlerts: linkedItems(['budget_alerts', 'alerts']),
      projectsNoNextAction: linkedItems(
          ['projects_no_next_action', 'projects_without_next_action']),
    );
  }

  static List<Kpi> _derivedKpis(Map<String, dynamic> map) {
    final out = <Kpi>[];
    void add(String key, dynamic section, List<String> valueKeys) {
      if (section is Map) {
        final m = Map<String, dynamic>.from(section);
        final v = firstOf(m, valueKeys);
        if (v != null) out.add(Kpi(key: key, value: v.toString()));
      }
    }

    add('tasks_due_today', map['tasks'], ['due_today_count']);
    add('tasks_overdue', map['tasks'], ['overdue_count']);
    add('tasks_completed_today', map['tasks'], ['completed_today_count']);
    add('habits_completed_today', map['habits'], ['completed_today_count']);
    add('habits_active', map['habits'], ['active_count']);
    add('notifications_unread', map['notifications'], ['unread_count']);
    return out;
  }
}

// ---------------------------------------------------------------------------
// Habit heatmap (feature 21)
// ---------------------------------------------------------------------------

class HeatmapDay {
  const HeatmapDay({required this.date, this.count = 0});
  final DateTime date;
  final int count;
}

class HabitHeatmap {
  const HabitHeatmap({
    this.days = const [],
    this.strength,
    this.streak = 0,
    this.longestStreak,
  });

  final List<HeatmapDay> days;

  /// Forgiving strength score 0–1 (Loop-style), when the backend sends it.
  final double? strength;
  final int streak;
  final int? longestStreak;

  factory HabitHeatmap.fromData(dynamic data) {
    final map = mapFromData(data);
    final raw = firstOf(map, ['days', 'heatmap', 'entries', 'data']);
    final days = <HeatmapDay>[];
    if (raw is List) {
      for (final e in raw.whereType<Map>()) {
        final m = Map<String, dynamic>.from(e);
        final date = parseApiDateTime(firstOf(m, ['date', 'day']));
        if (date == null) continue;
        days.add(HeatmapDay(
          date: DateTime(date.year, date.month, date.day),
          count: intOrNull(firstOf(m, ['count', 'value', 'completions'])) ??
              (boolOr(firstOf(m, ['completed', 'done'])) ? 1 : 0),
        ));
      }
    } else if (raw is Map) {
      raw.forEach((k, v) {
        final date = parseApiDateTime(k);
        if (date != null) {
          days.add(HeatmapDay(
              date: DateTime(date.year, date.month, date.day),
              count: intOrNull(v) ?? 0));
        }
      });
    }
    days.sort((a, b) => a.date.compareTo(b.date));
    var strength = doubleOrNull(firstOf(map, ['strength', 'score']));
    if (strength != null && strength > 1) strength = strength / 100;
    return HabitHeatmap(
      days: days,
      strength: strength?.clamp(0.0, 1.0).toDouble(),
      streak: intOrNull(firstOf(map, ['streak', 'current_streak'])) ?? 0,
      longestStreak: intOrNull(firstOf(map, ['longest_streak', 'best_streak'])),
    );
  }

  /// Cells for one Jalali year: 12 month rows are rendered by the UI;
  /// this returns count-by-ISO-date for O(1) lookup.
  Map<String, int> get countByDate =>
      {for (final d in days) formatApiDate(d.date): d.count};
}

/// Local strength fallback: exponentially-weighted adherence over the
/// last [windowDays], so one miss decays instead of zeroing (spec 21).
double habitStrength(List<HeatmapDay> days, {int windowDays = 66}) {
  if (days.isEmpty) return 0;
  final sorted = [...days]..sort((a, b) => a.date.compareTo(b.date));
  final recent = sorted.length > windowDays
      ? sorted.sublist(sorted.length - windowDays)
      : sorted;
  var score = 0.0;
  const alpha = 0.08;
  for (final d in recent) {
    score += alpha * ((d.count > 0 ? 1.0 : 0.0) - score);
  }
  return (score / (1 - _pow(1 - alpha, recent.length)))
      .clamp(0.0, 1.0)
      .toDouble();
}

double _pow(double base, int exp) {
  var r = 1.0;
  for (var i = 0; i < exp; i++) {
    r *= base;
  }
  return r;
}

// ---------------------------------------------------------------------------
// Orphans (feature 14)
// ---------------------------------------------------------------------------

class OrphanGroup {
  const OrphanGroup({required this.key, this.items = const []});
  final String key;
  final List<LinkedViewItem> items;
}

class OrphanReport {
  const OrphanReport({this.groups = const []});
  final List<OrphanGroup> groups;

  bool get isClean => groups.every((g) => g.items.isEmpty);
  int get total => groups.fold(0, (a, g) => a + g.items.length);

  static const knownKeys = [
    'projects_without_next_action',
    'goals_without_project_or_habit',
    'habits_without_goal',
    'people_without_recent_contact',
  ];

  factory OrphanReport.fromData(dynamic data) {
    final map = mapFromData(data);
    final source = map['orphans'] is Map
        ? Map<String, dynamic>.from(map['orphans'] as Map)
        : map;
    final groups = <OrphanGroup>[];
    final seen = <String>{};
    void addGroup(String key, dynamic raw) {
      if (raw is! List || seen.contains(key)) return;
      seen.add(key);
      groups.add(OrphanGroup(
        key: key,
        items: raw
            .whereType<Map>()
            .map((e) => LinkedViewItem.fromJson(Map<String, dynamic>.from(e)))
            .toList(growable: false),
      ));
    }

    // Known keys first (stable order), then any extra backend groups.
    for (final key in knownKeys) {
      addGroup(key, source[key]);
    }
    source.forEach((k, v) {
      if (v is List) addGroup(k, v);
    });
    return OrphanReport(groups: groups);
  }
}

// ---------------------------------------------------------------------------
// Finance / insights series (feature 22)
// ---------------------------------------------------------------------------

class SeriesPoint {
  const SeriesPoint({
    this.date,
    this.label = '',
    this.value = 0,
    this.income,
    this.expenses,
    this.net,
  });

  final DateTime? date;
  final String label;
  final double value;
  final double? income;
  final double? expenses;
  final double? net;

  factory SeriesPoint.fromJson(Map<String, dynamic> json) {
    final date = parseApiDateTime(firstOf(json, ['date', 'day', 'month']));
    final income = doubleOrNull(firstOf(json, ['income', 'inflow']));
    final expenses = doubleOrNull(
        firstOf(json, ['expenses', 'expense', 'outflow', 'spent']));
    final net = doubleOrNull(firstOf(json, ['net', 'net_worth', 'balance']));
    return SeriesPoint(
      date: date,
      label: (firstOf(json, [
                'label',
                'name',
                'category',
                'category_name',
                'project',
                'project_name',
                'period',
              ]) ??
              '')
          .toString(),
      value: doubleOrNull(firstOf(
              json, ['value', 'amount', 'total', 'spent', 'net', 'balance'])) ??
          net ??
          0,
      income: income,
      expenses: expenses,
      net: net ??
          (income != null && expenses != null ? income - expenses : null),
    );
  }
}

List<SeriesPoint> seriesFromData(dynamic data) {
  final map = mapFromData(data);
  final raw = firstOf(map, [
        'series',
        'points',
        'items',
        'results',
        'data',
        'by_category',
        'by_project',
        'categories',
        'projects',
      ]) ??
      data;
  if (raw is List) {
    return raw
        .whereType<Map>()
        .map((e) => SeriesPoint.fromJson(Map<String, dynamic>.from(e)))
        .toList(growable: false);
  }
  if (raw is Map) {
    return raw.entries
        .map((e) => SeriesPoint(
              label: e.key.toString(),
              value: doubleOrNull(e.value) ?? 0,
              date: parseApiDateTime(e.key),
            ))
        .toList(growable: false);
  }
  return const [];
}

// ---------------------------------------------------------------------------
// Horizons (feature 28), cadence (46), goal health (16), funding (16)
// ---------------------------------------------------------------------------

enum Horizon {
  inbox('inbox'),
  today('today'),
  evening('evening'),
  upcoming('upcoming'),
  anytime('anytime'),
  someday('someday'),
  logbook('logbook');

  const Horizon(this.wire);
  final String wire;

  static Horizon? fromWire(String? value) {
    for (final h in Horizon.values) {
      if (h.wire == value) return h;
    }
    return switch (value) {
      'this_evening' => Horizon.evening,
      'done' || 'completed' => Horizon.logbook,
      _ => null,
    };
  }

  /// Derive from status/dates when the backend has not stored one.
  static Horizon derive({
    required String status,
    DateTime? startDate,
    DateTime? dueDate,
    DateTime? now,
  }) {
    final today = now ?? DateTime.now();
    final day = DateTime(today.year, today.month, today.day);
    if (status == 'done' || status == 'cancelled') return Horizon.logbook;
    if (status == 'inbox') return Horizon.inbox;
    final due = dueDate == null
        ? null
        : DateTime(dueDate.year, dueDate.month, dueDate.day);
    final start = startDate == null
        ? null
        : DateTime(startDate.year, startDate.month, startDate.day);
    if (due != null && !due.isAfter(day)) return Horizon.today;
    if (start != null && start.isAfter(day)) return Horizon.upcoming;
    if (due != null && due.difference(day).inDays <= 7) {
      return Horizon.upcoming;
    }
    return Horizon.anytime;
  }
}

enum CadenceStatus { overdue, thisWeek, good, dormant }

CadenceStatus cadenceStatusFromWire(String? value) => switch (value) {
      'overdue' => CadenceStatus.overdue,
      'this_week' || 'due_soon' => CadenceStatus.thisWeek,
      'dormant' || 'stale' => CadenceStatus.dormant,
      _ => CadenceStatus.good,
    };

/// Derive cadence bucket from cadence_days / last_touch / next_due.
CadenceStatus deriveCadence({
  int? cadenceDays,
  DateTime? lastTouch,
  DateTime? nextDue,
  DateTime? now,
  bool archived = false,
}) {
  final today = now ?? DateTime.now();
  final day = DateTime(today.year, today.month, today.day);
  if (archived) return CadenceStatus.dormant;
  final due = nextDue ??
      (lastTouch != null && cadenceDays != null
          ? lastTouch.add(Duration(days: cadenceDays))
          : null);
  if (due == null) {
    // No cadence configured: dormant only when never touched.
    return lastTouch == null ? CadenceStatus.dormant : CadenceStatus.good;
  }
  final dueDay = DateTime(due.year, due.month, due.day);
  if (dueDay.isBefore(day)) {
    // Long past due with no touch in 3× cadence reads as dormant.
    if (cadenceDays != null &&
        lastTouch != null &&
        day.difference(lastTouch).inDays > cadenceDays * 3) {
      return CadenceStatus.dormant;
    }
    return CadenceStatus.overdue;
  }
  if (dueDay.difference(day).inDays <= 7) return CadenceStatus.thisWeek;
  return CadenceStatus.good;
}

enum GoalHealth { onTrack, atRisk, offTrack, done }

/// Health from progress vs elapsed time; explicit backend health wins
/// at the call site. [progress] is 0–1 (or 0–100, normalized here).
GoalHealth deriveGoalHealth({
  required String status,
  double? progress,
  DateTime? startDate,
  DateTime? targetDate,
  DateTime? now,
}) {
  if (status == 'completed' || status == 'done') return GoalHealth.done;
  if (status == 'cancelled' || status == 'abandoned') {
    return GoalHealth.offTrack;
  }
  var p = progress ?? 0;
  if (p > 1) p = p / 100;
  final today = now ?? DateTime.now();
  if (targetDate != null && targetDate.isBefore(today) && p < 1) {
    return GoalHealth.offTrack;
  }
  if (startDate != null && targetDate != null) {
    final total = targetDate.difference(startDate).inDays;
    if (total > 0) {
      final elapsed =
          (today.difference(startDate).inDays / total).clamp(0.0, 1.0);
      if (p + 0.25 < elapsed) return GoalHealth.offTrack;
      if (p + 0.1 < elapsed) return GoalHealth.atRisk;
      return GoalHealth.onTrack;
    }
  }
  return p >= 0.5 ? GoalHealth.onTrack : GoalHealth.atRisk;
}

enum FundingStatus { funded, partial, unfunded, overspent }

FundingStatus deriveFunding({
  double? spent,
  double? budget,
  double? funded,
  bool? isOverBudget,
}) {
  if (isOverBudget == true) return FundingStatus.overspent;
  if (budget != null && spent != null && budget > 0 && spent > budget) {
    return FundingStatus.overspent;
  }
  final target = budget;
  final have =
      funded ?? (target != null && spent != null ? target - spent : null);
  if (target == null || target <= 0 || have == null) {
    return FundingStatus.unfunded;
  }
  if (have >= target) return FundingStatus.funded;
  if (have > 0) return FundingStatus.partial;
  return FundingStatus.unfunded;
}

// ---------------------------------------------------------------------------
// Smart filters (feature 35) — saved boolean queries as chips
// ---------------------------------------------------------------------------

class SmartFilter {
  const SmartFilter({required this.key, required this.query});
  final String key;

  /// filter_json persisted inside a SavedView.
  final Map<String, dynamic> query;

  static const presets = <SmartFilter>[
    SmartFilter(key: 'next_actions', query: {'next_action': true}),
    SmartFilter(key: 'blocked', query: {'blocked': true}),
    SmartFilter(key: 'overdue', query: {'overdue': true}),
    SmartFilter(key: 'due_today', query: {'due': 'today'}),
    SmartFilter(key: 'high_priority', query: {'priority': 'high,urgent'}),
    SmartFilter(key: 'no_project', query: {'project': null}),
    SmartFilter(key: 'waiting', query: {'waiting_on': true}),
  ];
}

// ---------------------------------------------------------------------------
// Notes: PARA buckets (56) + templates (57)
// ---------------------------------------------------------------------------

enum ParaBucket {
  inbox('inbox'),
  projects('projects'),
  areas('areas'),
  resources('resources'),
  archives('archives');

  const ParaBucket(this.wire);
  final String wire;

  static ParaBucket fromWire(String? value) => ParaBucket.values
      .firstWhere((e) => e.wire == value, orElse: () => ParaBucket.inbox);
}

enum NoteTemplate { blank, meeting, book, decision, weeklyReview }

/// Markdown body scaffold for [template]; headings stay English-neutral
/// structure with Jalali date filled by the caller via [dateLabel].
String noteTemplateBody(NoteTemplate template, {String dateLabel = ''}) {
  final date = dateLabel.isEmpty ? '' : ' — $dateLabel';
  return switch (template) {
    NoteTemplate.blank => '',
    NoteTemplate.meeting =>
      '# Meeting$date\n\n## Attendees\n- \n\n## Decisions\n- \n\n## Action items\n- [ ] \n\n## Notes\n',
    NoteTemplate.book =>
      '# Book notes$date\n\n## Author / source\n\n## Key ideas\n- \n\n## Quotes\n> \n\n## My take\n',
    NoteTemplate.decision =>
      '# Decision$date\n\n## Context\n\n## Options\n1. \n2. \n\n## Decision\n\n## Consequences / review date\n',
    NoteTemplate.weeklyReview =>
      '# Weekly review$date\n\n## Wins\n- \n\n## Orphans & loose ends\n- \n\n## Next week: top 3\n1. \n2. \n3. \n\n## Notes\n',
  };
}

String noteTemplateTitle(NoteTemplate template, {String dateLabel = ''}) {
  final base = switch (template) {
    NoteTemplate.blank => '',
    NoteTemplate.meeting => 'Meeting',
    NoteTemplate.book => 'Book',
    NoteTemplate.decision => 'Decision',
    NoteTemplate.weeklyReview => 'Weekly review',
  };
  if (base.isEmpty) return '';
  return dateLabel.isEmpty ? base : '$base — $dateLabel';
}

// ---------------------------------------------------------------------------
// Habit cap / waitlist (feature 43)
// ---------------------------------------------------------------------------

const int defaultHabitCap = 7;

/// True when activating another habit would exceed [cap].
bool habitCapReached(int activeCount, {int cap = defaultHabitCap}) =>
    activeCount >= cap;

// ---------------------------------------------------------------------------
// Strict goal form (feature 40)
// ---------------------------------------------------------------------------

/// Returns error keys (empty = valid): outcome sentence + target date
/// required; when KR count is known it must be 2–5.
List<String> strictGoalErrors({
  required String outcome,
  DateTime? targetDate,
  int? keyResultCount,
}) {
  final errors = <String>[];
  if (outcome.trim().length < 8) errors.add('outcome');
  if (targetDate == null) errors.add('target_date');
  if (keyResultCount != null && (keyResultCount < 2 || keyResultCount > 5)) {
    errors.add('key_results');
  }
  return errors;
}

/// KR auto-source types (feature 12).
const List<String> krSourceTypes = [
  'habit_adherence',
  'envelope_balance',
  'tasks_completed',
  'project_completion',
  'note_pages',
];
