import '../../../core/api/decode_helpers.dart';
import '../../../core/utils/parsing.dart';

/// Attachment on an entity (`/attachments/`). Assumed wire shape:
/// `{id, entity_type, entity_id, file_name|name, url|file_url|file,
/// content_type, size_bytes|size, created_at}`; upload is multipart
/// `file` + `entity_type` + `entity_id`.
class Attachment {
  const Attachment({
    required this.id,
    this.entityType = '',
    this.entityId = '',
    this.fileName = '',
    this.url,
    this.contentType,
    this.sizeBytes,
    this.createdAt,
  });

  final String id;
  final String entityType;
  final String entityId;
  final String fileName;
  final String? url;
  final String? contentType;
  final int? sizeBytes;
  final DateTime? createdAt;

  factory Attachment.fromJson(Map<String, dynamic> json) => Attachment(
        id: (json['id'] ?? '').toString(),
        entityType: (firstOf(
                    json, ['entity_type', 'owner_type', 'content_type_name']) ??
                '')
            .toString(),
        entityId: (firstOf(json, ['entity_id', 'owner_id', 'object_id']) ?? '')
            .toString(),
        fileName:
            (firstOf(json, ['file_name', 'name', 'filename', 'title']) ?? '')
                .toString(),
        url: stringOrNull(
            firstOf(json, ['url', 'file_url', 'file', 'download_url'])),
        contentType: stringOrNull(firstOf(json, ['content_type', 'mime_type'])),
        sizeBytes:
            intOrNull(firstOf(json, ['size_bytes', 'size', 'file_size'])),
        createdAt: parseApiDateTime(json['created_at']),
      );
}
