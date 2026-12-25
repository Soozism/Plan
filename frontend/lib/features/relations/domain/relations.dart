import '../../../core/utils/parsing.dart';

/// Phase-1 relations domain: typed links, areas, tags, backlinks,
/// activity and rollups.
///
/// Every parser here is deliberately tolerant: the backend contract was
/// agreed in parallel, so list payloads may be a bare array or a paged
/// envelope (`items`/`results`/`data`), ids may be numbers, titles may
/// arrive under `title`/`name`/`display_name`, and optional objects
/// (`rollup`, embedded `area`) may be absent entirely.

Map<String, dynamic> asJsonMap(dynamic value) =>
    value is Map ? Map<String, dynamic>.from(value) : const {};

/// Bare list, or paged envelope, or single-key wrapper -> row maps.
List<Map<String, dynamic>> asJsonRows(dynamic value) {
  dynamic list = value;
  if (value is Map) {
    list = value['items'] ??
        value['results'] ??
        value['data'] ??
        value['entities'];
  }
  if (list is! List) return const [];
  return list
      .map(
        (e) => e is Map
            ? Map<String, dynamic>.from(e)
            : <String, dynamic>{'title': e.toString()},
      )
      .toList(growable: false);
}

String? _pickString(Map<String, dynamic> json, List<String> keys) {
  for (final k in keys) {
    final v = stringOrNull(json[k]);
    if (v != null) return v;
  }
  return null;
}

int? _pickInt(Map<String, dynamic> json, List<String> keys) {
  for (final k in keys) {
    final v = intOrNull(json[k]);
    if (v != null) return v;
  }
  return null;
}

double? _pickDouble(Map<String, dynamic> json, List<String> keys) {
  for (final k in keys) {
    final v = doubleOrNull(json[k]);
    if (v != null) return v;
  }
  return null;
}

/// Entity types understood by the picker / links API.
abstract final class EntityTypes {
  static const task = 'task';
  static const project = 'project';
  static const projectNode = 'project_node';
  static const goal = 'goal';
  static const habit = 'habit';
  static const contact = 'contact';
  static const note = 'note';
  static const event = 'event';
  static const transaction = 'transaction';
  static const account = 'account';
  static const budget = 'budget';
  static const envelope = 'envelope';
  static const area = 'area';
  static const tag = 'tag';

  static const pickerTypes = [task, project, goal, habit, contact, note, event];

  /// Normalizes backend aliases (`people`, `calendar_event`, `node`, …).
  static String normalize(String? raw) {
    final v = (raw ?? '').trim().toLowerCase();
    return switch (v) {
      'people' || 'person' || 'contacts' => contact,
      'calendar_event' || 'events' => event,
      'node' || 'projectnode' || 'project-node' => projectNode,
      'tasks' => task,
      'projects' => project,
      'goals' => goal,
      'habits' => habit,
      'notes' => note,
      'areas' => area,
      'tags' => tag,
      'transactions' => transaction,
      'accounts' || 'finance_account' => account,
      'budgets' => budget,
      'envelopes' => envelope,
      'boards' => 'board',
      'finance_categories' || 'finance_category' => 'finance_category',
      'milestones' => 'milestone',
      _ => v,
    };
  }

  /// In-app route for an entity, or null when it has no page of its own.
  static String? routeFor(String type, String id) {
    if (id.isEmpty) return null;
    return switch (normalize(type)) {
      project => '/projects/$id',
      goal => '/goals/$id',
      contact => '/people/$id',
      note => '/notes/$id',
      area => '/areas/$id',
      habit => '/habits',
      task => '/planner/tasks',
      event => '/planner/calendar',
      transaction || account || budget || envelope => '/finance',
      _ => null,
    };
  }
}

enum RelationType {
  belongsTo('belongs_to'),
  blocks('blocks'),
  related('related'),
  mentions('mentions'),
  waitingOn('waiting_on'),
  funds('funds'),
  serves('serves'),
  involves('involves');

  const RelationType(this.wire);
  final String wire;

  static RelationType fromWire(String? value) => RelationType.values.firstWhere(
        (e) => e.wire == value,
        orElse: () => RelationType.related,
      );
}

/// A lightweight reference to any entity (picker rows, link ends,
/// area/tag entity lists, project-overview sections).
class EntityRef {
  const EntityRef({
    required this.type,
    required this.id,
    required this.title,
    this.subtitle,
  });

  final String type;
  final String id;
  final String title;
  final String? subtitle;

  String get key => '$type:$id';

  factory EntityRef.fromJson(
    Map<String, dynamic> json, {
    String? fallbackType,
  }) =>
      EntityRef(
        type: EntityTypes.normalize(
          _pickString(json, ['type', 'entity_type', 'kind']) ?? fallbackType,
        ),
        id: _pickString(json, ['id', 'entity_id', 'pk']) ?? '',
        title:
            _pickString(json, ['title', 'name', 'display_name', 'label']) ?? '',
        subtitle: _pickString(json, [
          'subtitle',
          'status',
          'description',
          'detail',
        ]),
      );

  @override
  bool operator ==(Object other) => other is EntityRef && other.key == key;

  @override
  int get hashCode => key.hashCode;
}

/// One typed edge from `GET /relations/links/`.
class EntityLink {
  const EntityLink({
    required this.id,
    required this.relationType,
    required this.sourceType,
    required this.sourceId,
    required this.sourceTitle,
    required this.targetType,
    required this.targetId,
    required this.targetTitle,
    this.createdAt,
  });

  final String id;
  final RelationType relationType;
  final String sourceType;
  final String sourceId;
  final String sourceTitle;
  final String targetType;
  final String targetId;
  final String targetTitle;
  final DateTime? createdAt;

  factory EntityLink.fromJson(Map<String, dynamic> json) {
    final source = asJsonMap(json['source']);
    final target = asJsonMap(json['target']);
    return EntityLink(
      id: _pickString(json, ['id', 'pk']) ?? '',
      relationType: RelationType.fromWire(
        _pickString(json, ['relation_type', 'relation', 'type']),
      ),
      sourceType: EntityTypes.normalize(
        _pickString(json, ['source_type']) ??
            _pickString(source, ['type', 'entity_type']),
      ),
      sourceId:
          _pickString(json, ['source_id']) ?? _pickString(source, ['id']) ?? '',
      sourceTitle: _pickString(json, ['source_title', 'source_name']) ??
          _pickString(source, ['title', 'name']) ??
          '',
      targetType: EntityTypes.normalize(
        _pickString(json, ['target_type']) ??
            _pickString(target, ['type', 'entity_type']),
      ),
      targetId:
          _pickString(json, ['target_id']) ?? _pickString(target, ['id']) ?? '',
      targetTitle: _pickString(json, ['target_title', 'target_name']) ??
          _pickString(target, ['title', 'name']) ??
          '',
      createdAt: parseApiDateTime(json['created_at']),
    );
  }

  bool isOutgoingFrom(String type, String id) =>
      sourceType == EntityTypes.normalize(type) && sourceId == id;

  /// The end of the link that is not (`type`, `id`).
  EntityRef otherEnd(String type, String id) => isOutgoingFrom(type, id)
      ? EntityRef(type: targetType, id: targetId, title: targetTitle)
      : EntityRef(type: sourceType, id: sourceId, title: sourceTitle);
}

class LinksBundle {
  const LinksBundle({this.outgoing = const [], this.incoming = const []});

  final List<EntityLink> outgoing;
  final List<EntityLink> incoming;

  bool get isEmpty => outgoing.isEmpty && incoming.isEmpty;

  /// Accepts `{outgoing:[],incoming:[]}`, a bare list (split by
  /// direction relative to the queried entity), or a paged envelope.
  factory LinksBundle.fromJson(
    dynamic data, {
    required String type,
    required String id,
  }) {
    if (data is Map &&
        (data.containsKey('outgoing') || data.containsKey('incoming'))) {
      return LinksBundle(
        outgoing: asJsonRows(data['outgoing'])
            .map(EntityLink.fromJson)
            .toList(growable: false),
        incoming: asJsonRows(data['incoming'])
            .map(EntityLink.fromJson)
            .toList(growable: false),
      );
    }
    final all =
        asJsonRows(data).map(EntityLink.fromJson).toList(growable: false);
    return LinksBundle(
      outgoing:
          all.where((l) => l.isOutgoingFrom(type, id)).toList(growable: false),
      incoming:
          all.where((l) => !l.isOutgoingFrom(type, id)).toList(growable: false),
    );
  }
}

/// A `[[mention]]` pointing at the queried entity.
class Backlink {
  const Backlink({
    required this.sourceType,
    required this.sourceId,
    required this.sourceTitle,
    this.snippet = '',
    this.createdAt,
  });

  final String sourceType;
  final String sourceId;
  final String sourceTitle;
  final String snippet;
  final DateTime? createdAt;

  EntityRef get source =>
      EntityRef(type: sourceType, id: sourceId, title: sourceTitle);

  factory Backlink.fromJson(Map<String, dynamic> json) {
    final source = asJsonMap(json['source']);
    return Backlink(
      sourceType: EntityTypes.normalize(
        _pickString(json, ['source_type', 'entity_type', 'type']) ??
            _pickString(source, ['type', 'entity_type']),
      ),
      sourceId: _pickString(json, ['source_id', 'entity_id', 'id']) ??
          _pickString(source, ['id']) ??
          '',
      sourceTitle: _pickString(json, ['source_title', 'title', 'name']) ??
          _pickString(source, ['title', 'name']) ??
          '',
      snippet:
          _pickString(json, ['snippet', 'excerpt', 'context', 'detail']) ?? '',
      createdAt: parseApiDateTime(json['created_at']),
    );
  }
}

class ActivityItem {
  const ActivityItem({
    required this.id,
    required this.verb,
    required this.entityType,
    required this.entityId,
    required this.title,
    this.detail = '',
    this.createdAt,
  });

  final String id;
  final String verb;
  final String entityType;
  final String entityId;
  final String title;
  final String detail;
  final DateTime? createdAt;

  EntityRef get entity =>
      EntityRef(type: entityType, id: entityId, title: title);

  factory ActivityItem.fromJson(Map<String, dynamic> json) => ActivityItem(
        id: _pickString(json, ['id', 'pk']) ?? '',
        verb: _pickString(json, ['verb', 'action', 'event_type', 'type']) ?? '',
        entityType: EntityTypes.normalize(
          _pickString(json, ['entity_type', 'target_type']),
        ),
        entityId: _pickString(json, ['entity_id', 'target_id']) ?? '',
        title:
            _pickString(json, ['title', 'entity_title', 'name', 'summary']) ??
                '',
        detail: _pickString(json, ['detail', 'description', 'message']) ?? '',
        createdAt: parseApiDateTime(
          json['created_at'] ?? json['occurred_at'] ?? json['timestamp'],
        ),
      );
}

/// Computed cross-module rollup embedded in detail/list payloads.
/// Every field is optional; absence renders nothing.
class Rollup {
  const Rollup({
    this.progressPercent,
    this.tasksTotal,
    this.tasksDone,
    this.tasksInProgress,
    this.nodesTotal,
    this.nodesDone,
    this.milestonesTotal,
    this.milestonesDone,
    this.hoursLogged,
    this.spentAmount,
    this.budgetAmount,
    this.currencyCode,
    this.nextDeadline,
    this.krPercent,
    this.habitAdherencePercent,
    this.lastContactAt,
    this.openPromises,
    this.linkedCount,
    this.raw = const {},
  });

  /// Combined progress, 0–100.
  final double? progressPercent;
  final int? tasksTotal;
  final int? tasksDone;
  final int? tasksInProgress;
  final int? nodesTotal;
  final int? nodesDone;
  final int? milestonesTotal;
  final int? milestonesDone;
  final double? hoursLogged;

  /// Decimal strings (Rial by default) — never parsed to double for money.
  final String? spentAmount;
  final String? budgetAmount;
  final String? currencyCode;
  final DateTime? nextDeadline;
  final double? krPercent;
  final double? habitAdherencePercent;
  final DateTime? lastContactAt;
  final int? openPromises;
  final int? linkedCount;
  final Map<String, dynamic> raw;

  bool get hasAny =>
      progressPercent != null ||
      tasksTotal != null ||
      hoursLogged != null ||
      spentAmount != null ||
      nextDeadline != null ||
      krPercent != null ||
      habitAdherencePercent != null ||
      lastContactAt != null ||
      openPromises != null ||
      linkedCount != null;

  /// Done share of combined work (tasks+nodes+milestones), 0–1, when
  /// counts are known; otherwise derived from [progressPercent].
  double? get doneFraction {
    final total =
        (tasksTotal ?? 0) + (nodesTotal ?? 0) + (milestonesTotal ?? 0);
    if (total > 0) {
      final done = (tasksDone ?? 0) + (nodesDone ?? 0) + (milestonesDone ?? 0);
      return (done / total).clamp(0.0, 1.0).toDouble();
    }
    final p = progressPercent;
    return p == null ? null : (p / 100).clamp(0.0, 1.0).toDouble();
  }

  /// In-progress share (hatched segment), 0–1.
  double get inProgressFraction {
    final total =
        (tasksTotal ?? 0) + (nodesTotal ?? 0) + (milestonesTotal ?? 0);
    if (total <= 0 || tasksInProgress == null) return 0;
    return (tasksInProgress! / total).clamp(0.0, 1.0).toDouble();
  }

  static Rollup? fromJsonOrNull(dynamic value) {
    if (value is! Map || value.isEmpty) return null;
    final json = Map<String, dynamic>.from(value);
    double? percent(List<String> pctKeys, List<String> fracKeys) {
      final p = _pickDouble(json, pctKeys);
      if (p != null) return p.clamp(0, 100).toDouble();
      final f = _pickDouble(json, fracKeys);
      return f == null ? null : (f * 100).clamp(0, 100).toDouble();
    }

    final minutes = _pickDouble(json, [
      'time_minutes',
      'minutes_logged',
      'logged_minutes',
    ]);
    final rollup = Rollup(
      progressPercent: percent(
        [
          'progress_percent',
          'combined_progress',
          'overall_progress',
          'progress_percentage',
          'percent',
        ],
        ['progress_fraction', 'progress'],
      ),
      tasksTotal: _pickInt(json, ['tasks_total', 'task_total', 'total_tasks']),
      tasksDone: _pickInt(json, [
        'tasks_done',
        'tasks_completed',
        'completed_tasks',
        'done_tasks',
      ]),
      tasksInProgress: _pickInt(json, [
        'tasks_in_progress',
        'in_progress_tasks',
      ]),
      nodesTotal: _pickInt(json, ['nodes_total', 'total_nodes']),
      nodesDone: _pickInt(json, ['nodes_done', 'completed_nodes']),
      milestonesTotal: _pickInt(json, ['milestones_total', 'total_milestones']),
      milestonesDone: _pickInt(json, [
        'milestones_done',
        'completed_milestones',
      ]),
      hoursLogged: _pickDouble(json, [
            'hours_logged',
            'logged_hours',
            'hours',
            'time_hours',
          ]) ??
          (minutes == null ? null : minutes / 60),
      spentAmount: _pickString(json, [
        'spent',
        'spent_amount',
        'total_spent',
        'cost',
        'expense_total',
      ]),
      budgetAmount: _pickString(json, ['budget', 'budget_amount']),
      currencyCode: _pickString(json, [
        'currency',
        'currency_code',
        'budget_currency',
      ]),
      nextDeadline: parseApiDateTime(
        json['next_deadline'] ??
            json['next_due_date'] ??
            json['nearest_deadline'],
      ),
      krPercent: percent(
        ['kr_percent', 'key_result_percent', 'kr_progress_percent'],
        ['kr_progress', 'key_result_progress'],
      ),
      habitAdherencePercent: percent(
        [
          'habit_adherence_percent',
          'adherence_percent',
          'adherence_percentage',
        ],
        ['habit_adherence', 'adherence'],
      ),
      lastContactAt: parseApiDateTime(
        json['last_contact_at'] ?? json['last_interaction_at'],
      ),
      openPromises: _pickInt(json, [
        'open_promises',
        'promises_open',
        'waiting_count',
      ]),
      linkedCount: _pickInt(json, [
        'linked_count',
        'links_count',
        'related_count',
      ]),
      raw: json,
    );
    return rollup.hasAny ? rollup : null;
  }
}

/// Life area (core). Counts arrive either as a `counts`/`rollup`
/// object or as flat `*_count` fields.
class Area {
  const Area({
    required this.id,
    required this.name,
    this.color = '',
    this.icon = '',
    this.sortOrder = 0,
    this.archived = false,
    this.description = '',
    this.counts = const {},
    this.rollup,
    this.createdAt,
  });

  final String id;
  final String name;
  final String color;
  final String icon;
  final String description;
  final int sortOrder;
  final bool archived;
  final Map<String, int> counts;
  final Rollup? rollup;
  final DateTime? createdAt;

  int get totalCount => counts.values.fold(0, (a, b) => a + b);

  factory Area.fromJson(Map<String, dynamic> json) {
    final counts = <String, int>{};
    for (final key in ['counts', 'rollup_counts', 'entity_counts']) {
      final raw = json[key];
      if (raw is Map) {
        raw.forEach((k, v) {
          final n = intOrNull(v);
          if (n != null) counts[EntityTypes.normalize(k.toString())] = n;
        });
      }
    }
    for (final type in const [
      ...EntityTypes.pickerTypes,
      EntityTypes.transaction,
      EntityTypes.account,
      EntityTypes.budget,
      EntityTypes.envelope,
    ]) {
      final n = intOrNull(json['${type}_count'] ?? json['${type}s_count']);
      if (n != null) counts[type] = n;
    }
    return Area(
      id: _pickString(json, ['id', 'pk']) ?? '',
      name: _pickString(json, ['name', 'title']) ?? '',
      color: _pickString(json, ['color']) ?? '',
      icon: _pickString(json, ['icon']) ?? '',
      sortOrder: _pickInt(json, ['sort_order', 'order']) ?? 0,
      archived: boolOr(json['archived'] ?? json['is_archived']),
      description: _pickString(json, ['description']) ?? '',
      counts: counts,
      rollup: Rollup.fromJsonOrNull(json['rollup']),
      createdAt: parseApiDateTime(json['created_at']),
    );
  }

  Map<String, dynamic> toJson() => {
        'name': name.trim(),
        if (color.isNotEmpty) 'color': color,
        if (icon.isNotEmpty) 'icon': icon,
        'sort_order': sortOrder,
        'archived': archived,
        'description': description.trim(),
      };

  Area copyWith({
    String? name,
    String? color,
    String? icon,
    int? sortOrder,
    bool? archived,
    String? description,
  }) =>
      Area(
        id: id,
        name: name ?? this.name,
        color: color ?? this.color,
        icon: icon ?? this.icon,
        sortOrder: sortOrder ?? this.sortOrder,
        archived: archived ?? this.archived,
        description: description ?? this.description,
        counts: counts,
        rollup: rollup,
      );
}

/// Unified core tag.
class TagItem {
  const TagItem({
    required this.id,
    required this.name,
    this.color = '',
    this.kind = '',
    this.entityCount,
  });

  final String id;
  final String name;
  final String color;
  final String kind;
  final int? entityCount;

  factory TagItem.fromJson(Map<String, dynamic> json) => TagItem(
        id: _pickString(json, ['id', 'pk']) ?? '',
        name: _pickString(json, ['name', 'title', 'label']) ?? '',
        color: _pickString(json, ['color']) ?? '',
        kind: _pickString(json, ['kind', 'tag_type', 'type']) ?? '',
        entityCount: _pickInt(json, ['entity_count', 'count', 'usage_count']),
      );
}

class AttachmentItem {
  const AttachmentItem({
    required this.id,
    required this.name,
    this.url = '',
    this.sizeBytes,
    this.mimeType = '',
    this.createdAt,
  });

  final String id;
  final String name;
  final String url;
  final int? sizeBytes;
  final String mimeType;
  final DateTime? createdAt;

  factory AttachmentItem.fromJson(Map<String, dynamic> json) => AttachmentItem(
        id: _pickString(json, ['id', 'pk']) ?? '',
        name: _pickString(json, [
              'name',
              'filename',
              'file_name',
              'title',
              'original_name',
            ]) ??
            '',
        url: _pickString(json, ['url', 'file_url', 'download_url', 'file']) ??
            '',
        sizeBytes: _pickInt(json, ['size', 'size_bytes', 'file_size']),
        mimeType:
            _pickString(json, ['mime_type', 'content_type', 'type']) ?? '',
        createdAt: parseApiDateTime(json['created_at'] ?? json['uploaded_at']),
      );
}

/// One row inside a project-overview section.
class OverviewItem {
  const OverviewItem({
    required this.type,
    required this.id,
    required this.title,
    this.subtitle,
    this.status,
    this.amount,
    this.currencyCode,
    this.date,
  });

  final String type;
  final String id;
  final String title;
  final String? subtitle;
  final String? status;
  final String? amount;
  final String? currencyCode;
  final DateTime? date;

  EntityRef get ref =>
      EntityRef(type: type, id: id, title: title, subtitle: subtitle);

  factory OverviewItem.fromJson(
    Map<String, dynamic> json, {
    required String fallbackType,
  }) =>
      OverviewItem(
        type: EntityTypes.normalize(
          _pickString(json, ['type', 'entity_type']) ?? fallbackType,
        ),
        id: _pickString(json, ['id', 'entity_id']) ?? '',
        title: _pickString(
                json, ['title', 'name', 'display_name', 'description']) ??
            '',
        subtitle: _pickString(json, ['subtitle', 'detail']),
        status: _pickString(json, ['status']),
        amount: _pickString(json, ['amount', 'total', 'spent']),
        currencyCode: _pickString(json, ['currency', 'currency_code']),
        date: parseApiDateTime(
          json['due_date'] ??
              json['date'] ??
              json['target_date'] ??
              json['start'] ??
              json['created_at'],
        ),
      );
}

/// `GET /projects/projects/{id}/overview/` — every section optional.
class ProjectOverview {
  const ProjectOverview({
    this.tasks = const [],
    this.goals = const [],
    this.people = const [],
    this.notes = const [],
    this.attachments = const [],
    this.transactions = const [],
    this.budgets = const [],
    this.events = const [],
    this.habits = const [],
    this.moneySpent,
    this.moneyBudget,
    this.moneyIncome,
    this.moneyNet,
    this.moneyCurrency,
    this.moneyExpense,
    this.moneyRemaining,
    this.budgetUtilizationPercent,
    this.milestones = const [],
    this.tasksByStatus = const {},
    this.counts = const {},
    this.rollup,
  });

  final List<OverviewItem> tasks;
  final List<OverviewItem> goals;
  final List<OverviewItem> people;
  final List<OverviewItem> notes;
  final List<AttachmentItem> attachments;

  /// Hub finance tab: recent transactions + linked budgets.
  final List<OverviewItem> transactions;
  final List<OverviewItem> budgets;
  final List<OverviewItem> events;
  final List<OverviewItem> habits;
  final String? moneySpent;
  final String? moneyBudget;
  final String? moneyIncome;
  final String? moneyNet;
  final String? moneyCurrency;
  final String? moneyExpense;
  final String? moneyRemaining;
  final double? budgetUtilizationPercent;
  final List<OverviewItem> milestones;
  final Map<String, int> tasksByStatus;
  final Map<String, int> counts;
  final Rollup? rollup;

  bool get isEmpty =>
      tasks.isEmpty &&
      goals.isEmpty &&
      people.isEmpty &&
      notes.isEmpty &&
      attachments.isEmpty &&
      transactions.isEmpty &&
      moneySpent == null &&
      rollup == null;

  factory ProjectOverview.fromJson(dynamic data) {
    final json = asJsonMap(data);
    List<OverviewItem> section(List<String> keys, String type) {
      for (final k in keys) {
        if (json.containsKey(k)) {
          return asJsonRows(json[k])
              .map((row) => OverviewItem.fromJson(row, fallbackType: type))
              .toList(growable: false);
        }
      }
      return const [];
    }

    final money = asJsonMap(json['money'] ?? json['finance']);
    // Hub payloads may nest sections under `sections`/`hub`.
    final nested = asJsonMap(json['sections'] ?? json['hub']);
    List<OverviewItem> hubSection(List<String> keys, String type) {
      final direct = section(keys, type);
      if (direct.isNotEmpty) return direct;
      for (final k in keys) {
        if (nested.containsKey(k)) {
          return asJsonRows(nested[k])
              .map((row) => OverviewItem.fromJson(row, fallbackType: type))
              .toList(growable: false);
        }
      }
      return direct;
    }

    return ProjectOverview(
      tasks: hubSection(['tasks'], EntityTypes.task),
      goals: hubSection(['goals'], EntityTypes.goal),
      people:
          hubSection(['people', 'contacts', 'members'], EntityTypes.contact),
      notes: hubSection(['notes'], EntityTypes.note),
      transactions: () {
        final direct = hubSection(
            ['transactions', 'recent_transactions'], EntityTypes.transaction);
        if (direct.isNotEmpty) return direct;
        // Exact hub shape: transactions nest inside money/finance.
        for (final src in [money, asJsonMap(json['finance'])]) {
          for (final k in ['transactions', 'recent_transactions']) {
            if (src[k] is List) {
              return asJsonRows(src[k])
                  .map((row) => OverviewItem.fromJson(row,
                      fallbackType: EntityTypes.transaction))
                  .toList(growable: false);
            }
          }
        }
        return direct;
      }(),
      budgets: hubSection(['budgets'], EntityTypes.budget),
      events: hubSection(['events'], EntityTypes.event),
      habits: hubSection(['habits'], EntityTypes.habit),
      attachments: asJsonRows(json['attachments'])
          .map(AttachmentItem.fromJson)
          .toList(growable: false),
      moneySpent: _pickString(money, [
            'spent',
            'spent_amount',
            'expense',
            'total_spent',
            'expense_total',
          ]) ??
          _pickString(json, ['spent', 'spent_amount']),
      moneyBudget: _pickString(money, ['budget', 'budget_amount']) ??
          _pickString(json, ['budget', 'budget_amount']),
      moneyIncome: _pickString(money, [
            'income',
            'income_total',
            'total_income',
          ]) ??
          _pickString(json, ['income_total', 'total_income']),
      moneyNet: _pickString(money, ['net', 'net_amount', 'balance']) ??
          _pickString(json, ['net_amount']),
      moneyCurrency: _pickString(money, [
        'currency',
        'currency_code',
        'budget_currency',
      ]),
      moneyExpense: _pickString(money, ['expense', 'expenses', 'spent']),
      moneyRemaining: _pickString(money, ['remaining', 'budget_remaining']),
      budgetUtilizationPercent: _pickDouble(money, [
        'budget_utilization_percent',
        'budget_utilization',
      ]),
      milestones: hubSection(['milestones'], 'milestone'),
      tasksByStatus: _intMap(json['tasks_by_status'] ??
          asJsonMap(json['counts'])['tasks_by_status']),
      counts: _intMap(json['counts']),
      rollup: Rollup.fromJsonOrNull(json['rollup']),
    );
  }
}

Map<String, int> _intMap(dynamic value) {
  if (value is! Map) return const {};
  final out = <String, int>{};
  value.forEach((k, v) {
    final n = intOrNull(v);
    if (n != null) out[EntityTypes.normalize(k.toString())] = n;
  });
  return out;
}

/// Extracts `(areaId, areaName, areaColor)` from an entity payload
/// that may embed `area: {id,name,color}`, a bare `area` id, or
/// `area_id` (+ optional `area_name`/`area_color`).
(String?, String?, String?) areaFieldsFromJson(Map<String, dynamic> json) {
  final raw = json['area'];
  if (raw is Map) {
    final map = Map<String, dynamic>.from(raw);
    return (
      _pickString(map, ['id']) ?? _pickString(json, ['area_id']),
      _pickString(map, ['name', 'title']) ?? _pickString(json, ['area_name']),
      _pickString(map, ['color']) ?? _pickString(json, ['area_color']),
    );
  }
  return (
    stringOrNull(raw) ?? _pickString(json, ['area_id']),
    _pickString(json, ['area_name']),
    _pickString(json, ['area_color']),
  );
}

/// `GET /core/areas/{id}/aggregate/` — every entity type attached to
/// an area plus finance totals. All sections optional/tolerant: the
/// payload may nest under `sections`, use plural keys, or embed the
/// area itself. Finance amounts are decimal strings (Rial).
class AreaAggregate {
  const AreaAggregate({
    this.area,
    this.sections = const {},
    this.counts = const {},
    this.income,
    this.expense,
    this.balance,
    this.budget,
    this.envelopeTarget,
    this.envelopeBalance,
    this.currencyCode,
    this.rollup,
    this.dashboard,
  });

  final Area? area;

  /// Normalized entity type -> items (project/goal/task/habit/note/
  /// contact/event/transaction/account/budget/envelope).
  final Map<String, List<OverviewItem>> sections;
  final Map<String, int> counts;
  final String? income;
  final String? expense;
  final String? balance;
  final String? budget;
  final String? envelopeTarget;
  final String? envelopeBalance;
  final String? currencyCode;
  final Rollup? rollup;
  final AreaDashboard? dashboard;

  List<OverviewItem> of(String type) =>
      sections[EntityTypes.normalize(type)] ?? const [];

  bool get hasFinance =>
      income != null ||
      expense != null ||
      balance != null ||
      budget != null ||
      envelopeTarget != null ||
      envelopeBalance != null;

  factory AreaAggregate.fromJson(dynamic data) {
    final json = asJsonMap(data);
    // Exact backend shape: {area, counts{plural+singular},
    // entities{singular:[...]}, recent{plural:[...]},
    // finance{currency_code,income,expense,net,budget_total,
    // envelope_target_total,envelope_balance_total,
    // recent_transactions:[...]}, rollup}. Older tolerant shapes
    // (top-level plural sections / sections{}) still parse.
    final recent = asJsonMap(json['recent']);
    final entities = asJsonMap(json['entities']);
    final nested = asJsonMap(json['sections']);
    const typeKeys = <String, List<String>>{
      EntityTypes.project: ['projects', 'project'],
      EntityTypes.goal: ['goals', 'goal'],
      EntityTypes.task: ['tasks', 'task'],
      EntityTypes.habit: ['habits', 'habit'],
      EntityTypes.note: ['notes', 'note'],
      EntityTypes.contact: ['people', 'contacts', 'contact'],
      EntityTypes.event: ['events', 'event'],
      EntityTypes.transaction: ['transactions', 'transaction'],
      EntityTypes.account: ['accounts', 'account'],
      EntityTypes.budget: ['budgets', 'budget'],
      EntityTypes.envelope: ['envelopes', 'envelope'],
    };
    final finance = asJsonMap(json['finance'] ?? json['money']);
    final sections = <String, List<OverviewItem>>{};
    typeKeys.forEach((type, keys) {
      // Prefer recent (richest rows), then entities, then legacy.
      for (final source in [recent, entities, json, nested]) {
        var found = false;
        for (final k in keys) {
          if (source[k] is List) {
            sections[type] = asJsonRows(source[k])
                .map((row) => OverviewItem.fromJson(row, fallbackType: type))
                .toList(growable: false);
            found = true;
            break;
          }
        }
        if (found) return;
      }
    });
    if ((sections[EntityTypes.transaction] ?? const []).isEmpty &&
        finance['recent_transactions'] is List) {
      sections[EntityTypes.transaction] = asJsonRows(
              finance['recent_transactions'])
          .map((row) =>
              OverviewItem.fromJson(row, fallbackType: EntityTypes.transaction))
          .toList(growable: false);
    }
    final areaJson = asJsonMap(json['area']);
    final area = areaJson.isNotEmpty
        ? Area.fromJson(areaJson)
        : (json['name'] != null ? Area.fromJson(json) : null);
    String? pick(List<String> keys) =>
        _pickString(finance, keys) ?? _pickString(json, keys);
    // Backend counts are authoritative (recent is capped at 10);
    // plural+singular spellings normalize to one key.
    final counts = <String, int>{
      ...?area?.counts,
      ..._intMap(json['counts_by_type']),
      ..._intMap(json['counts']),
    };
    sections.forEach((type, items) {
      counts.putIfAbsent(type, () => items.length);
    });
    return AreaAggregate(
      area: area,
      sections: sections,
      counts: counts,
      income: pick(['income', 'income_total', 'total_income']),
      expense: pick(
          ['expense', 'expenses', 'expense_total', 'total_expense', 'spent']),
      balance: pick(['net', 'balance', 'net_amount']),
      budget: pick(['budget_total', 'budget', 'budget_amount']),
      envelopeTarget: pick(['envelope_target_total', 'envelope_target']),
      envelopeBalance: pick(['envelope_balance_total', 'envelope_balance']),
      currencyCode: pick(['currency_code', 'currency']),
      rollup: Rollup.fromJsonOrNull(json['rollup']),
      dashboard: AreaDashboard.fromJson(json['dashboard']),
    );
  }

  /// Fallback built from the older entities endpoint.
  factory AreaAggregate.fromEntities(Area? area, List<EntityRef> entities) {
    final sections = <String, List<OverviewItem>>{};
    for (final e in entities) {
      sections.putIfAbsent(e.type, () => []).add(OverviewItem(
            type: e.type,
            id: e.id,
            title: e.title,
            subtitle: e.subtitle,
          ));
    }
    return AreaAggregate(
      area: area,
      sections: sections,
      counts: {
        ...?area?.counts,
        for (final e in sections.entries) e.key: e.value.length,
      },
      rollup: area?.rollup,
    );
  }
}

/// One attention/next-action row from the area dashboard.
class AreaAttention {
  const AreaAttention({
    required this.kind,
    required this.severity,
    required this.entityType,
    required this.entityId,
    required this.title,
    this.date,
    this.value,
  });
  final String kind;
  final String severity;
  final String entityType;
  final String entityId;
  final String title;
  final DateTime? date;
  final num? value;

  factory AreaAttention.fromJson(Map<String, dynamic> json) => AreaAttention(
        kind: _pickString(json, ['kind']) ?? '',
        severity: _pickString(json, ['severity']) ?? 'low',
        entityType: EntityTypes.normalize(_pickString(json, ['entity_type'])),
        entityId: _pickString(json, ['entity_id']) ?? '',
        title: _pickString(json, ['title']) ?? '',
        date: parseApiDateTime(json['date']),
        value: json['value'] is num ? json['value'] as num : null,
      );
}

/// Rich Area-room dashboard (`dashboard` in the aggregate payload):
/// pulse with explained components, KPIs, attention, chart series and
/// enriched section rows. All values come from real backend rows.
class AreaDashboard {
  const AreaDashboard({
    this.pulseScore,
    this.pulseLabel,
    this.pulseComponents = const [],
    this.sharePercent,
    this.nextAction,
    this.attention = const [],
    this.kpis = const {},
    this.weekly = const [],
    this.financeMonths = const [],
    this.habitHeatmap = const [],
    this.distribution = const {},
    this.projects = const [],
    this.goals = const [],
    this.habits = const [],
    this.people = const [],
    this.events = const [],
    this.envelopes = const [],
    this.openTasks = const [],
    this.timeline = const [],
  });

  final int? pulseScore;
  final String? pulseLabel;

  /// (code, score 0-100, raw value) per pulse component.
  final List<(String, double, num?)> pulseComponents;
  final double? sharePercent;
  final AreaAttention? nextAction;
  final List<AreaAttention> attention;
  final Map<String, dynamic> kpis;

  /// (weekStart, activity, tasksCompleted) x12, Saturday weeks.
  final List<(DateTime, int, int)> weekly;

  /// (jalaliYear, jalaliMonth, income, expense) x6, Rial strings.
  final List<(int, int, String, String)> financeMonths;

  /// (date, count) x84 habit check-ins.
  final List<(DateTime, int)> habitHeatmap;
  final Map<String, int> distribution;
  final List<Map<String, dynamic>> projects;
  final List<Map<String, dynamic>> goals;
  final List<Map<String, dynamic>> habits;
  final List<Map<String, dynamic>> people;
  final List<Map<String, dynamic>> events;
  final List<Map<String, dynamic>> envelopes;
  final List<Map<String, dynamic>> openTasks;
  final List<ActivityItem> timeline;

  int kpiInt(String key) => intOrNull(kpis[key]) ?? 0;
  double? kpiDouble(String key) => doubleOrNull(kpis[key]);
  String? kpiString(String key) => stringOrNull(kpis[key]);

  static AreaDashboard? fromJson(dynamic value) {
    if (value is! Map || value.isEmpty) return null;
    final json = Map<String, dynamic>.from(value);
    final pulse = asJsonMap(json['pulse']);
    final charts = asJsonMap(json['charts']);
    final sections = asJsonMap(json['sections']);
    List<Map<String, dynamic>> rows(Map<String, dynamic> src, String key) =>
        asJsonRows(src[key]);
    return AreaDashboard(
      pulseScore: intOrNull(pulse['score']),
      pulseLabel: stringOrNull(pulse['label']),
      pulseComponents: [
        for (final r in asJsonRows(pulse['components']))
          (
            _pickString(r, ['code']) ?? '',
            _pickDouble(r, ['score']) ?? 0,
            r['value'] is num ? r['value'] as num : null,
          ),
      ],
      sharePercent: doubleOrNull(json['share_percent']),
      nextAction: json['next_action'] is Map
          ? AreaAttention.fromJson(asJsonMap(json['next_action']))
          : null,
      attention: [
        for (final r in asJsonRows(json['attention']))
          AreaAttention.fromJson(r),
      ],
      kpis: asJsonMap(json['kpis']),
      weekly: [
        for (final r in asJsonRows(charts['weekly']))
          if (parseApiDateTime(r['week_start']) != null)
            (
              parseApiDateTime(r['week_start'])!,
              intOrNull(r['activity']) ?? 0,
              intOrNull(r['tasks_completed']) ?? 0,
            ),
      ],
      financeMonths: [
        for (final r in asJsonRows(charts['finance_months']))
          (
            intOrNull(r['jalali_year']) ?? 0,
            intOrNull(r['jalali_month']) ?? 0,
            _pickString(r, ['income']) ?? '0',
            _pickString(r, ['expense']) ?? '0',
          ),
      ],
      habitHeatmap: [
        for (final r in asJsonRows(charts['habit_heatmap']))
          if (parseApiDateTime(r['date']) != null)
            (parseApiDateTime(r['date'])!, intOrNull(r['count']) ?? 0),
      ],
      distribution: _intMap(charts['distribution']),
      projects: rows(sections, 'projects'),
      goals: rows(sections, 'goals'),
      habits: rows(sections, 'habits'),
      people: rows(sections, 'people'),
      events: rows(sections, 'events'),
      envelopes: rows(sections, 'envelopes'),
      openTasks: rows(sections, 'tasks_open'),
      timeline: [
        for (final r in asJsonRows(json['timeline'])) ActivityItem.fromJson(r),
      ],
    );
  }
}
