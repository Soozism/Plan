import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/api/api_result.dart';
import '../../../core/config/env.dart';
import '../../../core/di/providers.dart';
import '../domain/relations.dart';

final relationsRepositoryProvider = Provider<RelationsRepository>(
  (ref) => RelationsRepository(ref.watch(apiClientProvider)),
);

/// Phase-1 relations API. Paths live in [ApiPaths]; payloads are
/// parsed tolerantly (see domain/relations.dart) so a contract shift
/// is reconciled here, not in widgets.
///
/// The client is nullable only so widget tests can subclass with a
/// fake (`super(null)` + overridden methods).
class RelationsRepository {
  RelationsRepository(this._api);

  final ApiClient? _api;

  ApiClient get _client => _api!;

  // Links --------------------------------------------------------------------

  Future<ApiResult<LinksBundle>> links({
    required String type,
    required String id,
  }) =>
      _client.get<LinksBundle>(
        ApiPaths.relationsLinks,
        query: {'entity_type': type, 'entity_id': id},
        decode: (data) => LinksBundle.fromJson(data, type: type, id: id),
      );

  Future<ApiResult<EntityLink>> createLink({
    required String sourceType,
    required String sourceId,
    required String targetType,
    required String targetId,
    required RelationType relationType,
  }) =>
      _client.post<EntityLink>(
        ApiPaths.relationsLinks,
        body: {
          'source_type': sourceType,
          'source_id': sourceId,
          'target_type': targetType,
          'target_id': targetId,
          'relation_type': relationType.wire,
        },
        decode: (data) => EntityLink.fromJson(asJsonMap(data)),
      );

  Future<ApiResult<void>> deleteLink(String linkId) => _client.delete<void>(
        '${ApiPaths.relationsLinks}$linkId/',
        decode: (_) {},
      );

  // Picker search --------------------------------------------------------------

  Future<ApiResult<List<EntityRef>>> searchEntities({
    String query = '',
    List<String> types = EntityTypes.pickerTypes,
  }) =>
      _client.get<List<EntityRef>>(
        ApiPaths.relationsEntities,
        query: {
          if (query.trim().isNotEmpty) 'q': query.trim(),
          if (types.isNotEmpty) 'types': types.join(','),
        },
        decode: (data) => asJsonRows(data)
            .map(EntityRef.fromJson)
            .where((e) => e.id.isNotEmpty)
            .toList(growable: false),
      );

  // Backlinks + activity -------------------------------------------------------

  Future<ApiResult<List<Backlink>>> backlinks({
    required String type,
    required String id,
  }) =>
      _client.get<List<Backlink>>(
        ApiPaths.relationsBacklinks,
        query: {'entity_type': type, 'entity_id': id},
        decode: (data) =>
            asJsonRows(data).map(Backlink.fromJson).toList(growable: false),
      );

  /// Per-entity timeline, or the global feed when type/id are null.
  Future<ApiResult<List<ActivityItem>>> activity({String? type, String? id}) =>
      _client.get<List<ActivityItem>>(
        ApiPaths.relationsActivity,
        query: {
          if (type != null) 'entity_type': type,
          if (id != null) 'entity_id': id,
        },
        decode: (data) =>
            asJsonRows(data).map(ActivityItem.fromJson).toList(growable: false),
      );

  // Areas ----------------------------------------------------------------------

  Future<ApiResult<List<Area>>> listAreas() => _client.get<List<Area>>(
        ApiPaths.areas,
        decode: (data) =>
            asJsonRows(data).map(Area.fromJson).toList(growable: false),
      );

  Future<ApiResult<Area>> getArea(String id) => _client.get<Area>(
        '${ApiPaths.areas}$id/',
        decode: (data) => Area.fromJson(asJsonMap(data)),
      );

  Future<ApiResult<Area>> createArea(Area draft) => _client.post<Area>(
        ApiPaths.areas,
        body: draft.toJson(),
        decode: (data) => Area.fromJson(asJsonMap(data)),
      );

  Future<ApiResult<Area>> updateArea(String id, Map<String, dynamic> patch) =>
      _client.patch<Area>(
        '${ApiPaths.areas}$id/',
        body: patch,
        decode: (data) => Area.fromJson(asJsonMap(data)),
      );

  Future<ApiResult<void>> deleteArea(String id) =>
      _client.delete<void>('${ApiPaths.areas}$id/', decode: (_) {});

  /// Entities linked to an area. Tries the nested endpoint; the
  /// caller treats failure as "counts only" (contract may embed
  /// entities in the area payload instead — see [embeddedEntities]).
  Future<ApiResult<List<EntityRef>>> areaEntities(String areaId) =>
      _client.get<List<EntityRef>>(
        '${ApiPaths.areas}$areaId/entities/',
        decode: (data) => _entityRows(data),
      );

  // Tags -----------------------------------------------------------------------

  Future<ApiResult<List<TagItem>>> listTags() => _client.get<List<TagItem>>(
        ApiPaths.tags,
        decode: (data) =>
            asJsonRows(data).map(TagItem.fromJson).toList(growable: false),
      );

  Future<ApiResult<TagItem>> createTag(String name, {String color = ''}) =>
      _client.post<TagItem>(
        ApiPaths.tags,
        body: {'name': name.trim(), if (color.isNotEmpty) 'color': color},
        decode: (data) => TagItem.fromJson(asJsonMap(data)),
      );

  Future<ApiResult<List<EntityRef>>> tagEntities(String tagId) =>
      _client.get<List<EntityRef>>(
        '${ApiPaths.tags}$tagId/entities/',
        decode: (data) => _entityRows(data),
      );

  // Attachments (feature 13) ---------------------------------------------------

  Future<ApiResult<List<AttachmentItem>>> listAttachments({
    required String type,
    required String id,
  }) =>
      _client.get<List<AttachmentItem>>(
        ApiPaths.attachments,
        query: {'entity_type': type, 'entity_id': id},
        decode: (data) => asJsonRows(data)
            .map(AttachmentItem.fromJson)
            .toList(growable: false),
      );

  Future<ApiResult<void>> deleteAttachment(String attachmentId) => _client
      .delete<void>('${ApiPaths.attachments}$attachmentId/', decode: (_) {});

  // Project aggregate (feature 38) ---------------------------------------------

  Future<ApiResult<ProjectOverview>> projectOverview(String projectId) =>
      _client.get<ProjectOverview>(
        '${ApiPaths.projects}$projectId/overview/',
        decode: ProjectOverview.fromJson,
      );

  /// Area aggregate (`GET /core/areas/{id}/aggregate/`). Falls back
  /// to area detail + entities when the aggregate endpoint is not
  /// available yet, so the detail page never breaks on contract lag.
  Future<ApiResult<AreaAggregate>> areaAggregate(String areaId) async {
    if (_api != null) {
      final res = await _client.get<AreaAggregate>(
        ApiPaths.areaAggregate(areaId),
        decode: AreaAggregate.fromJson,
      );
      if (res.dataOrNull != null) return res;
    }
    final area = (await getArea(areaId)).dataOrNull;
    final entities = (await areaEntities(areaId)).dataOrNull ?? const [];
    if (area == null && entities.isEmpty) {
      // Surface the area fetch failure shape via an empty aggregate
      // only when nothing at all is known; caller still has the
      // area provider for the hard error.
      return ApiSuccess(AreaAggregate.fromEntities(null, entities));
    }
    return ApiSuccess(AreaAggregate.fromEntities(area, entities));
  }

  /// Project hub (`GET /projects/projects/{id}/hub/`), falling back
  /// to the older overview aggregate.
  Future<ApiResult<ProjectOverview>> projectHub(String projectId) async {
    if (_api != null) {
      final res = await _client.get<ProjectOverview>(
        ApiPaths.projectHub(projectId),
        decode: ProjectOverview.fromJson,
      );
      if (res.dataOrNull != null) return res;
    }
    return projectOverview(projectId);
  }
}

/// Rows that may be grouped by type: `{tasks:[...], goals:[...]}` or
/// a flat list of refs.
List<EntityRef> _entityRows(dynamic data) {
  if (data is Map &&
      !data.containsKey('items') &&
      !data.containsKey('results')) {
    final out = <EntityRef>[];
    data.forEach((key, value) {
      if (value is List) {
        final type = EntityTypes.normalize(key.toString());
        out.addAll(
          asJsonRows(value)
              .map((row) => EntityRef.fromJson(row, fallbackType: type)),
        );
      }
    });
    if (out.isNotEmpty) return out;
  }
  return asJsonRows(data).map(EntityRef.fromJson).toList(growable: false);
}

/// Entities embedded in an area/tag detail payload, when present.
List<EntityRef> embeddedEntities(dynamic data) =>
    _entityRows(asJsonMap(data)['entities']);
