import '../../../core/api/decode_helpers.dart';
import '../../boards/domain/boards.dart';
import '../../../core/utils/parsing.dart';

/// BR-07 dashboard + BR-10 insights payloads, as implemented by the
/// backend (`modules/analytics/application/services.py`):
///
/// Dashboard: `{date, tasks:{due_today[],due_today_count,overdue[],
/// overdue_count,completed_today_count,counts_by_status},
/// events_today[], time_allocation:{scheduled_minutes,tracked_minutes,
/// by_project:[{project_id,project_name,minutes}]},
/// projects:{counts_by_status,active[]}, goals:{counts_by_status,
/// active:[{…,progress:{completed,total,percentage}}]},
/// habits:{active_count,due_today_count,completed_today_count,
/// top_streaks[]}, finance:{functional_currency,period_start,period_end,
/// accounts_by_currency:[{currency_code,total_balance,account_count}],
/// cash_flow_by_currency:[{currency_code,income,expenses,net}]},
/// notifications:{unread_count}}`
///
/// Insights: `{from,to,currency_code,series:[{date,tasks_created,
/// tasks_completed,habit_completions,tracked_minutes,income,expenses,
/// net,currency_code}],summary:{…},spending_by_category:[{category,
/// total,currency_code}],projects,goals,habits,finance}`
///
/// Money is decimal strings grouped by currency; never converted.
class DashboardItem {
  const DashboardItem({
    this.id = '',
    this.title = '',
    this.subtitle = '',
    this.at,
    this.progress,
    this.done = false,
  });

  final String id;
  final String title;
  final String subtitle;
  final DateTime? at;

  /// Percentage 0–100 (goal `progress.percentage`).
  final double? progress;
  final bool done;

  factory DashboardItem.fromJson(Map<String, dynamic> json) {
    final rawProgress = json['progress'];
    return DashboardItem(
      id: (firstOf(json, ['id', 'habit_id']) ?? '').toString(),
      title: (firstOf(json, ['title', 'name', 'label']) ?? '').toString(),
      subtitle:
          (firstOf(json, ['subtitle', 'status', 'category']) ?? '').toString(),
      at: parseApiDateTime(
        firstOf(json, [
          'start',
          'start_at',
          'due_date',
          'due_at',
          'target_date',
          'date',
          'scheduled_at',
        ]),
      ),
      progress: rawProgress is Map
          ? doubleOrNull(rawProgress['percentage'])
          : doubleOrNull(
              firstOf(json, ['progress', 'percentage', 'completion_rate'])),
      done: boolOr(firstOf(json, ['is_done', 'done', 'completed'])) ||
          json['status'] == 'done' ||
          json['status'] == 'completed',
    );
  }
}

/// One money figure with its own currency (backend groups by currency).
class MoneyMetric {
  const MoneyMetric({required this.label, required this.amount, this.currency});

  final String label;

  /// Decimal string verbatim.
  final String amount;
  final String? currency;
}

class DashboardSection {
  const DashboardSection({
    this.items = const [],
    this.total,
    this.done,
    this.metrics = const {},
    this.moneyMetrics = const [],
  });

  final List<DashboardItem> items;
  final int? total;
  final int? done;

  /// Scalar metrics verbatim.
  final Map<String, String> metrics;
  final List<MoneyMetric> moneyMetrics;

  bool get isEmpty =>
      items.isEmpty && total == null && metrics.isEmpty && moneyMetrics.isEmpty;
}

List<DashboardItem> _items(dynamic raw) => raw is List
    ? raw
        .whereType<Map>()
        .map((e) => DashboardItem.fromJson(Map<String, dynamic>.from(e)))
        .toList(growable: false)
    : const [];

Map<String, String> _scalarMetrics(Map<String, dynamic> map) {
  final metrics = <String, String>{};
  map.forEach((k, v) {
    if (v is num || (v is String && double.tryParse(v) != null)) {
      metrics[k] = v.toString();
    }
  });
  // Flatten counts_by_status: {in_progress: 2} -> metric per status.
  final counts = map['counts_by_status'];
  if (counts is Map) {
    counts.forEach((k, v) {
      if (v is num) metrics['$k'] = v.toString();
    });
  }
  return metrics;
}

int? _countsTotal(Map<String, dynamic> map) {
  final counts = map['counts_by_status'];
  if (counts is Map) {
    var sum = 0;
    var any = false;
    counts.forEach((_, v) {
      if (v is num) {
        sum += v.toInt();
        any = true;
      }
    });
    if (any) return sum;
  }
  return null;
}

DashboardSection _section(dynamic raw) {
  if (raw is List) return DashboardSection(items: _items(raw));
  if (raw is Map) {
    final map = Map<String, dynamic>.from(raw);
    final items = _items(firstOf(map, [
      'items',
      'active',
      'top_streaks',
      'due_today',
      'results',
      'data',
    ]));
    return DashboardSection(
      items: items,
      total: intOrNull(firstOf(map, [
            'total',
            'count',
            'due_today_count',
            'active_count',
          ])) ??
          _countsTotal(map),
      done: intOrNull(firstOf(map, [
        'done',
        'completed',
        'completed_today_count',
        'completed_today',
        'done_count',
      ])),
      metrics: _scalarMetrics(map),
    );
  }
  return const DashboardSection();
}

/// Finance snapshot: balances + cash flow, per currency.
DashboardSection _financeSection(dynamic raw) {
  if (raw is! Map) return _section(raw);
  final map = Map<String, dynamic>.from(raw);
  final money = <MoneyMetric>[];
  final accounts = map['accounts_by_currency'];
  if (accounts is List) {
    for (final row in accounts.whereType<Map>()) {
      final r = Map<String, dynamic>.from(row);
      if (r['total_balance'] != null) {
        money.add(MoneyMetric(
          label: 'total_balance',
          amount: r['total_balance'].toString(),
          currency: stringOrNull(r['currency_code']),
        ));
      }
    }
  }
  final cashFlow = map['cash_flow_by_currency'];
  if (cashFlow is List) {
    for (final row in cashFlow.whereType<Map>()) {
      final r = Map<String, dynamic>.from(row);
      for (final key in ['income', 'expenses', 'net']) {
        if (r[key] != null) {
          money.add(MoneyMetric(
            label: key,
            amount: r[key].toString(),
            currency: stringOrNull(r['currency_code']),
          ));
        }
      }
    }
  }
  if (money.isEmpty) return _section(raw);
  return DashboardSection(moneyMetrics: money);
}

class TimeAllocationSlice {
  const TimeAllocationSlice({this.label = '', this.minutes, this.percentage});

  final String label;
  final int? minutes;
  final double? percentage;

  factory TimeAllocationSlice.fromJson(Map<String, dynamic> json) {
    final hours = doubleOrNull(json['hours']);
    return TimeAllocationSlice(
      label: (firstOf(json,
                  ['project_name', 'label', 'category', 'name', 'title']) ??
              '')
          .toString(),
      minutes: intOrNull(firstOf(json, ['minutes', 'duration_minutes'])) ??
          parseApiDurationMinutes(json['duration']) ??
          (hours == null ? null : (hours * 60).round()),
      percentage:
          doubleOrNull(firstOf(json, ['percentage', 'percent', 'share'])),
    );
  }
}

List<TimeAllocationSlice> _timeAllocation(dynamic raw) {
  if (raw is List) {
    return raw
        .whereType<Map>()
        .map((e) => TimeAllocationSlice.fromJson(Map<String, dynamic>.from(e)))
        .toList(growable: false);
  }
  if (raw is Map) {
    final map = Map<String, dynamic>.from(raw);
    final slices = <TimeAllocationSlice>[];
    final byProject = map['by_project'];
    if (byProject is List) {
      slices.addAll(byProject.whereType<Map>().map(
          (e) => TimeAllocationSlice.fromJson(Map<String, dynamic>.from(e))));
    }
    // Scheduled/tracked totals as their own slices when present.
    for (final key in ['scheduled_minutes', 'tracked_minutes']) {
      final minutes = intOrNull(map[key]);
      if (minutes != null && minutes > 0) {
        slices.add(TimeAllocationSlice(label: key, minutes: minutes));
      }
    }
    return slices;
  }
  return const [];
}

class DashboardData {
  const DashboardData({
    this.date,
    this.todayTasks = const DashboardSection(),
    this.todayEvents = const DashboardSection(),
    this.timeAllocation = const [],
    this.projects = const DashboardSection(),
    this.goals = const DashboardSection(),
    this.habits = const DashboardSection(),
    this.finance = const DashboardSection(),
    this.financeCurrency,
    this.unreadNotifications,
    this.home = const DashboardHome(),
  });

  final DateTime? date;
  final DashboardSection todayTasks;
  final DashboardSection todayEvents;
  final List<TimeAllocationSlice> timeAllocation;
  final DashboardSection projects;
  final DashboardSection goals;
  final DashboardSection habits;
  final DashboardSection finance;
  final String? financeCurrency;
  final int? unreadNotifications;

  /// Phase-2 KPI cards + linked views parsed from the same payload
  /// (`kpis[]`, `linked_views`), with legacy-section KPI fallback.
  final DashboardHome home;

  bool get isEmpty =>
      todayTasks.isEmpty &&
      todayEvents.isEmpty &&
      timeAllocation.isEmpty &&
      projects.isEmpty &&
      goals.isEmpty &&
      habits.isEmpty &&
      finance.isEmpty;

  factory DashboardData.fromData(dynamic data) {
    final map = mapFromData(data);
    final financeRaw = firstOf(map, ['finance', 'finance_snapshot', 'money']);
    final Map<String, dynamic> financeMap =
        financeRaw is Map ? Map<String, dynamic>.from(financeRaw) : const {};
    final notifications = map['notifications'];
    return DashboardData(
      date: parseApiDateTime(map['date']),
      todayTasks:
          _section(firstOf(map, ['tasks', 'today_tasks', 'tasks_today'])),
      todayEvents: _section(
          firstOf(map, ['events_today', 'today_events', 'events', 'schedule'])),
      timeAllocation: _timeAllocation(
          firstOf(map, ['time_allocation', 'time', 'allocation'])),
      projects: _section(
          firstOf(map, ['projects', 'active_projects', 'project_summary'])),
      goals: _section(firstOf(map, ['goals', 'goal_summary', 'goals_summary'])),
      habits:
          _section(firstOf(map, ['habits', 'habit_summary', 'habits_summary'])),
      finance: _financeSection(financeRaw),
      financeCurrency: stringOrNull(
        firstOf(
            financeMap, ['functional_currency', 'currency', 'currency_code']),
      ),
      unreadNotifications: notifications is Map
          ? intOrNull(notifications['unread_count'])
          : null,
      home: DashboardHome.fromData(data),
    );
  }
}

class InsightPoint {
  const InsightPoint({this.label = '', this.date, this.value});

  final String label;
  final DateTime? date;

  /// Decimal string kept verbatim (money-safe).
  final String? value;

  factory InsightPoint.fromJson(Map<String, dynamic> json) => InsightPoint(
        label:
            (firstOf(json, ['label', 'period', 'name', 'category', 'date']) ??
                    '')
                .toString(),
        date: parseApiDateTime(firstOf(json, ['date', 'period_start', 'day'])),
        value: firstOf(json, ['value', 'amount', 'total', 'count'])?.toString(),
      );
}

class InsightSection {
  const InsightSection({
    required this.key,
    this.title = '',
    this.metrics = const {},
    this.points = const [],
    this.currency,
    this.moneyMetrics = const [],
  });

  final String key;
  final String title;
  final Map<String, String> metrics;
  final List<InsightPoint> points;
  final String? currency;
  final List<MoneyMetric> moneyMetrics;

  bool get isEmpty => metrics.isEmpty && points.isEmpty && moneyMetrics.isEmpty;
}

class InsightsData {
  const InsightsData(
      {this.sections = const [], this.from, this.to, this.currency});

  final List<InsightSection> sections;
  final DateTime? from;
  final DateTime? to;
  final String? currency;

  bool get isEmpty => sections.every((s) => s.isEmpty);

  factory InsightsData.fromData(dynamic data) {
    final map = mapFromData(data);
    final currency = stringOrNull(map['currency_code']);
    final sections = <InsightSection>[];

    // Daily series: one section per metric family.
    final rawSeries = map['series'];
    if (rawSeries is List && rawSeries.isNotEmpty) {
      final rows = rawSeries
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList(growable: false);
      List<InsightPoint> pointsFor(String field) => [
            for (final row in rows)
              if (row[field] != null)
                InsightPoint(
                  label: (row['date'] ?? '').toString(),
                  date: parseApiDateTime(row['date']),
                  value: row[field].toString(),
                ),
          ];
      void addSeries(String key, String field, {String? sectionCurrency}) {
        final points = pointsFor(field);
        if (points.isNotEmpty) {
          sections.add(InsightSection(
            key: key,
            points: points,
            currency: sectionCurrency,
          ));
        }
      }

      addSeries('tasks_completed', 'tasks_completed');
      addSeries('habit_completions', 'habit_completions');
      addSeries('tracked_minutes', 'tracked_minutes');
      addSeries('net', 'net', sectionCurrency: currency);
    }

    // Summary scalars (income/expenses/net are functional-currency money).
    final summary = map['summary'];
    if (summary is Map) {
      final metrics = _scalarMetrics(Map<String, dynamic>.from(summary));
      if (metrics.isNotEmpty) {
        sections.add(InsightSection(
          key: 'summary',
          metrics: metrics,
          currency: currency,
        ));
      }
    }

    // Spending by category.
    final spending = map['spending_by_category'];
    if (spending is List && spending.isNotEmpty) {
      sections.add(InsightSection(
        key: 'spending_by_category',
        currency: currency,
        points: spending
            .whereType<Map>()
            .map((e) => InsightPoint.fromJson(Map<String, dynamic>.from(e)))
            .toList(growable: false),
      ));
    }

    // Project/goal/habit/finance summaries (same shapes as dashboard).
    for (final key in ['projects', 'goals', 'habits']) {
      final section = _section(map[key]);
      if (!section.isEmpty) {
        sections.add(InsightSection(
          key: key,
          metrics: {
            if (section.total != null) 'total': '${section.total}',
            if (section.done != null) 'done': '${section.done}',
            ...section.metrics,
          },
          points: [
            for (final item in section.items)
              InsightPoint(
                label: item.title,
                date: item.at,
                value: item.progress?.toStringAsFixed(0),
              ),
          ],
        ));
      }
    }
    final finance = _financeSection(map['finance']);
    if (!finance.isEmpty) {
      sections.add(InsightSection(
        key: 'finance',
        currency: currency,
        metrics: finance.metrics,
        moneyMetrics: finance.moneyMetrics,
      ));
    }

    // Generic fallback for any other section-map shape.
    if (sections.isEmpty) {
      for (final entry in map.entries) {
        if (const {'from', 'to', 'currency_code'}.contains(entry.key)) continue;
        if (entry.value is Map) {
          final metrics =
              _scalarMetrics(Map<String, dynamic>.from(entry.value as Map));
          if (metrics.isNotEmpty) {
            sections.add(InsightSection(
              key: entry.key,
              metrics: metrics,
              currency: currency,
            ));
          }
        } else if (entry.value is List) {
          final points = (entry.value as List)
              .whereType<Map>()
              .map((e) => InsightPoint.fromJson(Map<String, dynamic>.from(e)))
              .toList(growable: false);
          if (points.isNotEmpty) {
            sections.add(InsightSection(key: entry.key, points: points));
          }
        }
      }
    }

    return InsightsData(
      sections: sections.where((s) => !s.isEmpty).toList(growable: false),
      from: parseApiDateTime(firstOf(map, ['from', 'start_date', 'date_from'])),
      to: parseApiDateTime(firstOf(map, ['to', 'end_date', 'date_to'])),
      currency: currency,
    );
  }
}
