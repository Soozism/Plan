import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/api/api_result.dart';
import '../../../core/api/decode_helpers.dart';
import '../../../core/config/env.dart';
import '../../../core/di/providers.dart';
import '../domain/attachment.dart';

final attachmentsRepositoryProvider = Provider<AttachmentsRepository>(
  (ref) => AttachmentsRepository(ref.watch(apiClientProvider)),
);

class AttachmentsRepository {
  AttachmentsRepository(this._api);
  final ApiClient _api;

  Future<ApiResult<List<Attachment>>> listFor({
    required String entityType,
    required String entityId,
  }) =>
      _api.get<List<Attachment>>(
        ApiPaths.attachments,
        query: {
          'entity_type': entityType,
          'entity_id': entityId,
          'page_size': maxPageSize,
        },
        decode: (data) => mapListFromData(data)
            .map(Attachment.fromJson)
            .toList(growable: false),
      );

  Future<ApiResult<Attachment>> upload({
    required String entityType,
    required String entityId,
    required List<int> bytes,
    required String fileName,
  }) =>
      _api.postMultipart<Attachment>(
        ApiPaths.attachments,
        fileBytes: bytes,
        fileName: fileName,
        fields: {'entity_type': entityType, 'entity_id': entityId},
        decode: (d) => Attachment.fromJson(mapFromData(d)),
      );

  /// `GET /attachments/{id}/download/` (owner-only, needs the bearer
  /// token — an external browser launch would 401).
  Future<ApiResult<List<int>>> download(String id) =>
      _api.getBytes('${ApiPaths.attachments}$id/download/');

  Future<ApiResult<void>> delete(String id) =>
      _api.delete<void>('${ApiPaths.attachments}$id/', decode: (_) {});
}
