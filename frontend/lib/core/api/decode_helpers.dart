import 'api_result.dart';

/// Tolerant decoders for the BR-04..BR-10 modules. The contract fixes the
/// paths and the headline shapes; these helpers additionally accept the
/// envelope variants the rest of the backend already emits (bare list,
/// `{items|results|data: [...]}` with `total`/`count`, `{data: {...}}`)
/// so a shape drift degrades to parsed data instead of a crash.

Map<String, dynamic> mapFromData(dynamic data) {
  if (data is Map) {
    final inner = data['data'];
    if (inner is Map && data.length <= 3 && !data.containsKey('id')) {
      return Map<String, dynamic>.from(inner);
    }
    return Map<String, dynamic>.from(data);
  }
  return const {};
}

List<Map<String, dynamic>> mapListFromData(dynamic data) {
  final raw = switch (data) {
    List() => data,
    Map() => data['items'] ?? data['results'] ?? data['data'] ?? const [],
    _ => const [],
  };
  if (raw is! List) return const [];
  return raw
      .whereType<Map>()
      .map((e) => Map<String, dynamic>.from(e))
      .toList(growable: false);
}

Paged<T> pagedFromData<T>(
    dynamic data, T Function(Map<String, dynamic>) parse) {
  final items = mapListFromData(data).map(parse).toList(growable: false);
  if (data is! Map) {
    return Paged<T>(
      items: items,
      total: items.length,
      page: 1,
      pageSize: items.isEmpty ? maxPageSize : items.length,
      totalPages: 1,
      hasNext: false,
      hasPrevious: false,
    );
  }
  final total = (data['total'] as num?)?.toInt() ??
      (data['count'] as num?)?.toInt() ??
      items.length;
  final page = (data['page'] as num?)?.toInt() ?? 1;
  final pageSize = (data['page_size'] as num?)?.toInt() ??
      (items.isEmpty ? maxPageSize : items.length);
  final hasNext = data['has_next'] as bool? ??
      (data['next'] != null) || (pageSize > 0 && page * pageSize < total);
  return Paged<T>(
    items: items,
    total: total,
    page: page,
    pageSize: pageSize,
    totalPages: (data['total_pages'] as num?)?.toInt() ??
        (pageSize == 0 ? 0 : (total / pageSize).ceil()),
    hasNext: hasNext,
    hasPrevious:
        data['has_previous'] as bool? ?? (data['previous'] != null || page > 1),
  );
}

/// First non-null of [keys] in [json] (wire-name aliases).
dynamic firstOf(Map<String, dynamic> json, List<String> keys) {
  for (final k in keys) {
    if (json[k] != null) return json[k];
  }
  return null;
}
