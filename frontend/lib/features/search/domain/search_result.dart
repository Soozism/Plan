import '../../../core/api/decode_helpers.dart';
import '../../../core/utils/parsing.dart';

/// BR-04: `GET /search/?q=&types=task,project,contact,note&page=&page_size=`
/// → `{groups:[{type,total,items:[{id,title,subtitle,url}]}]}`.
/// Also accepts a bare `{results:[...]}` / list, grouped client-side by
/// each item's `type`.
class SearchItem {
  const SearchItem({
    required this.id,
    required this.type,
    this.title = '',
    this.subtitle = '',
    this.url,
    this.score,
  });

  final String id;
  final String type;
  final String title;
  final String subtitle;
  final String? url;

  /// Backend relevance score when present (feature 65 ranking).
  final double? score;

  factory SearchItem.fromJson(Map<String, dynamic> json,
          {String fallbackType = ''}) =>
      SearchItem(
        id: (json['id'] ?? '').toString(),
        type: (firstOf(json, ['type', 'entity_type', 'kind']) ?? fallbackType)
            .toString(),
        title: (firstOf(json, ['title', 'name']) ?? '').toString(),
        subtitle: (firstOf(json, ['subtitle', 'description', 'snippet']) ?? '')
            .toString(),
        url: stringOrNull(firstOf(json, ['url', 'link', 'path'])),
        score: doubleOrNull(firstOf(json, ['score', 'rank', 'relevance'])),
      );

  /// In-app route for this hit: the backend `url` when it is an app path,
  /// otherwise derived from type+id.
  String? get route {
    final u = url;
    if (u != null && u.startsWith('/')) {
      // Strip an API prefix if the backend returned an API URL.
      final cleaned = u.replaceFirst(RegExp(r'^/api/v1'), '');
      return switch (type) {
        'note' => '/notes/$id',
        'project' => '/projects/$id',
        'contact' || 'person' => '/people/$id',
        'goal' => '/goals/$id',
        'task' => '/planner/tasks',
        'habit' => '/habits',
        'finance' || 'transaction' || 'budget' || 'account' => '/finance',
        'event' || 'calendar_event' => '/planner/calendar',
        'attachment' => '/notes',
        'interaction' => '/people',
        'area' => '/areas/$id',
        _ => cleaned,
      };
    }
    return switch (type) {
      'note' => '/notes/$id',
      'project' => '/projects/$id',
      'contact' || 'person' => '/people/$id',
      'goal' => '/goals/$id',
      'task' => '/planner/tasks',
      'habit' => '/habits',
      'finance' || 'transaction' || 'budget' || 'account' => '/finance',
      'event' || 'calendar_event' => '/planner/calendar',
      'attachment' => '/notes',
      'interaction' => '/people',
      'area' => '/areas/$id',
      _ => null,
    };
  }
}

class SearchGroup {
  const SearchGroup(
      {required this.type, required this.total, required this.items});

  final String type;
  final int total;
  final List<SearchItem> items;
}

class SearchResults {
  const SearchResults({this.groups = const []});

  final List<SearchGroup> groups;

  bool get isEmpty => groups.every((g) => g.items.isEmpty);

  /// Flat ranked view (65): backend score first, then exact/prefix
  /// title match against [query], then group order.
  List<SearchItem> ranked(String query) {
    final q = query.trim().toLowerCase();
    final items = [for (final g in groups) ...g.items];
    int boost(SearchItem item) {
      final title = item.title.toLowerCase();
      if (q.isEmpty) return 0;
      if (title == q) return 3;
      if (title.startsWith(q)) return 2;
      if (title.contains(q)) return 1;
      return 0;
    }

    items.sort((a, b) {
      final byScore = (b.score ?? 0).compareTo(a.score ?? 0);
      if (byScore != 0) return byScore;
      return boost(b).compareTo(boost(a));
    });
    return items;
  }

  int get total => groups.fold(0, (a, g) => a + g.total);

  factory SearchResults.fromData(dynamic data) {
    final map = data is Map
        ? Map<String, dynamic>.from(data)
        : const <String, dynamic>{};
    final rawGroups = map['groups'];
    if (rawGroups is List) {
      return SearchResults(
        groups: [
          for (final g in rawGroups.whereType<Map>())
            () {
              final gm = Map<String, dynamic>.from(g);
              final type = (gm['type'] ?? '').toString();
              final items = mapListFromData(gm['items'] ?? gm)
                  .map((e) => SearchItem.fromJson(e, fallbackType: type))
                  .toList(growable: false);
              return SearchGroup(
                type: type,
                total: intOrNull(gm['total']) ?? items.length,
                items: items,
              );
            }(),
        ],
      );
    }
    final items = mapListFromData(data).map(SearchItem.fromJson).toList();
    final byType = <String, List<SearchItem>>{};
    for (final item in items) {
      byType.putIfAbsent(item.type, () => []).add(item);
    }
    return SearchResults(
      groups: [
        for (final e in byType.entries)
          SearchGroup(type: e.key, total: e.value.length, items: e.value),
      ],
    );
  }
}
