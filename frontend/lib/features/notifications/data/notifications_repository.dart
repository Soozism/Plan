import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/api/api_result.dart';
import '../../../core/api/decode_helpers.dart';
import '../../../core/config/env.dart';
import '../../../core/di/providers.dart';
import '../domain/app_notification.dart';

final notificationsRepositoryProvider = Provider<NotificationsRepository>(
  (ref) => NotificationsRepository(ref.watch(apiClientProvider)),
);

/// BR-06: `GET /notifications/?unread=`, `POST /notifications/{id}/read/`,
/// `POST /notifications/read-all/`, `GET /notifications/unread_count/`.
/// Notifications are created server-side only (no POST create).
class NotificationsRepository {
  NotificationsRepository(this._api);
  final ApiClient _api;

  Future<ApiResult<Paged<AppNotification>>> list({bool? unread}) {
    return fetchAllPages<AppNotification>(
      (p) => _api.get<Paged<AppNotification>>(
        ApiPaths.notifications,
        query: {
          if (unread != null) 'unread': unread,
          'page': p,
          'page_size': maxPageSize,
        },
        decode: (data) =>
            pagedFromData<AppNotification>(data, AppNotification.fromJson),
      ),
    );
  }

  Future<ApiResult<int>> unreadCount() => _api.get<int>(
        ApiPaths.notificationsUnreadCount,
        decode: AppNotification.unreadCountFromJson,
      );

  Future<ApiResult<void>> markRead(String id) => _api.post<void>(
        '${ApiPaths.notifications}$id/read/',
        decode: (_) {},
      );

  Future<ApiResult<void>> markAllRead() => _api.post<void>(
        ApiPaths.notificationsReadAll,
        decode: (_) {},
      );
}
