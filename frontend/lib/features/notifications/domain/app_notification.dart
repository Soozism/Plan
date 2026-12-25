import '../../../core/api/decode_helpers.dart';
import '../../../core/utils/parsing.dart';

/// BR-06 notification. Aliases: `body|message`, `is_read|read`,
/// `url|link|target_url`, unread count `{unread_count|count|unread}`.
class AppNotification {
  const AppNotification({
    required this.id,
    this.title = '',
    this.body = '',
    this.kind = '',
    this.isRead = false,
    this.url,
    this.createdAt,
  });

  final String id;
  final String title;
  final String body;
  final String kind;
  final bool isRead;
  final String? url;
  final DateTime? createdAt;

  AppNotification copyWith({bool? isRead}) => AppNotification(
        id: id,
        title: title,
        body: body,
        kind: kind,
        isRead: isRead ?? this.isRead,
        url: url,
        createdAt: createdAt,
      );

  factory AppNotification.fromJson(Map<String, dynamic> json) =>
      AppNotification(
        id: (json['id'] ?? '').toString(),
        title: (json['title'] ?? '').toString(),
        body: (firstOf(json, ['body', 'message', 'text']) ?? '').toString(),
        kind: (firstOf(json, ['kind', 'type', 'category']) ?? '').toString(),
        isRead: boolOr(firstOf(json, ['is_read', 'read'])) ||
            json['read_at'] != null,
        url: stringOrNull(firstOf(json, ['url', 'link', 'target_url'])),
        createdAt: parseApiDateTime(json['created_at']),
      );

  static int unreadCountFromJson(dynamic data) {
    if (data is num) return data.toInt();
    final map = mapFromData(data);
    return intOrNull(
            firstOf(map, ['unread_count', 'count', 'unread', 'total'])) ??
        0;
  }
}
