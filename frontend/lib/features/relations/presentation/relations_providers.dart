import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_result.dart';
import '../../auth/presentation/auth_controller.dart';
import '../data/relations_repository.dart';
import '../domain/relations.dart';

export '../data/relations_repository.dart' show relationsRepositoryProvider;

/// (entityType, entityId) key for per-entity providers.
typedef EntityKey = (String type, String id);

Future<T> _unwrap<T>(Future<ApiResult<T>> future) async {
  final res = await future;
  return switch (res) {
    ApiSuccess<T>(:final data) => data,
    ApiFailure<T>(:final error) => throw error,
  };
}

final linksProvider = FutureProvider.autoDispose.family<LinksBundle, EntityKey>(
  (ref, key) {
    ref.watch(sessionEpochProvider);
    return _unwrap(
      ref.read(relationsRepositoryProvider).links(type: key.$1, id: key.$2),
    );
  },
);

final backlinksProvider =
    FutureProvider.autoDispose.family<List<Backlink>, EntityKey>((ref, key) {
  ref.watch(sessionEpochProvider);
  return _unwrap(
    ref.read(relationsRepositoryProvider).backlinks(type: key.$1, id: key.$2),
  );
});

/// Null key = global activity feed.
final activityProvider = FutureProvider.autoDispose
    .family<List<ActivityItem>, EntityKey?>((ref, key) {
  ref.watch(sessionEpochProvider);
  return _unwrap(
    ref.read(relationsRepositoryProvider).activity(type: key?.$1, id: key?.$2),
  );
});

final areasProvider = FutureProvider.autoDispose<List<Area>>((ref) {
  ref.watch(sessionEpochProvider);
  return _unwrap(ref.read(relationsRepositoryProvider).listAreas());
});

final areaProvider = FutureProvider.autoDispose.family<Area, String>((ref, id) {
  ref.watch(sessionEpochProvider);
  return _unwrap(ref.read(relationsRepositoryProvider).getArea(id));
});

/// Linked entities for an area; an absent endpoint degrades to an
/// empty list so the detail page still shows rollup counts.
final areaEntitiesProvider =
    FutureProvider.autoDispose.family<List<EntityRef>, String>((ref, id) async {
  ref.watch(sessionEpochProvider);
  final res = await ref.read(relationsRepositoryProvider).areaEntities(id);
  return res.dataOrNull ?? const [];
});

final tagsProvider = FutureProvider.autoDispose<List<TagItem>>((ref) {
  ref.watch(sessionEpochProvider);
  return _unwrap(ref.read(relationsRepositoryProvider).listTags());
});

final attachmentsProvider = FutureProvider.autoDispose
    .family<List<AttachmentItem>, EntityKey>((ref, key) {
  ref.watch(sessionEpochProvider);
  return _unwrap(
    ref
        .read(relationsRepositoryProvider)
        .listAttachments(type: key.$1, id: key.$2),
  );
});

/// Project aggregate; failure degrades to null (sections hidden)
/// rather than breaking the whole detail page.
final projectOverviewProvider = FutureProvider.autoDispose
    .family<ProjectOverview?, String>((ref, projectId) async {
  ref.watch(sessionEpochProvider);
  final res = await ref.read(relationsRepositoryProvider).projectHub(projectId);
  return res.dataOrNull;
});

/// Area detail aggregate; failure degrades to null (page falls back
/// to counts + linked entities).
final areaAggregateProvider = FutureProvider.autoDispose
    .family<AreaAggregate?, String>((ref, areaId) async {
  ref.watch(sessionEpochProvider);
  final res = await ref.read(relationsRepositoryProvider).areaAggregate(areaId);
  return res.dataOrNull;
});

/// Selected area for the finance lists (accounts/transactions/
/// budgets/envelopes); null = all areas. Requests carry `?area=`.
class FinanceAreaFilter extends Notifier<String?> {
  @override
  String? build() => null;

  void set(String? areaId) => state = areaId;
}

final financeAreaFilterProvider =
    NotifierProvider<FinanceAreaFilter, String?>(FinanceAreaFilter.new);
