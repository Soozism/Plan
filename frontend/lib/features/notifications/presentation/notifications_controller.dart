import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_result.dart';
import '../../../core/errors/app_error.dart';
import '../../auth/presentation/auth_controller.dart';
import '../data/notifications_repository.dart';
import '../domain/app_notification.dart';

T _unwrap<T>(ApiResult<T> res) => switch (res) {
      ApiSuccess(:final data) => data,
      ApiFailure(:final error) => throw error,
    };

/// Bell badge count. Errors render as no badge (never a fake count);
/// the list itself surfaces the error with retry.
final unreadNotificationCountProvider = FutureProvider<int>((ref) async {
  ref.watch(sessionEpochProvider);
  return _unwrap(await ref.read(notificationsRepositoryProvider).unreadCount());
});

class NotificationsController extends AsyncNotifier<List<AppNotification>> {
  bool _unreadOnly = false;

  bool get unreadOnly => _unreadOnly;

  @override
  Future<List<AppNotification>> build() async {
    ref.watch(sessionEpochProvider);
    return _fetch(_unreadOnly);
  }

  Future<List<AppNotification>> _fetch(bool unreadOnly) async {
    final data = _unwrap(
      await ref
          .read(notificationsRepositoryProvider)
          .list(unread: unreadOnly ? true : null),
    );
    return data.items;
  }

  Future<void> setUnreadOnly(bool value) async {
    _unreadOnly = value;
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => _fetch(value));
  }

  Future<void> refresh() async {
    state = await AsyncValue.guard(() => _fetch(_unreadOnly));
  }

  Future<AppError?> markRead(String id) async {
    final res = await ref.read(notificationsRepositoryProvider).markRead(id);
    if (res.errorOrNull != null) return res.errorOrNull;
    final current = state.value;
    if (current != null) {
      state = AsyncData([
        for (final n in current) n.id == id ? n.copyWith(isRead: true) : n,
      ]);
    }
    ref.invalidate(unreadNotificationCountProvider);
    return null;
  }

  Future<AppError?> markAllRead() async {
    final res = await ref.read(notificationsRepositoryProvider).markAllRead();
    if (res.errorOrNull != null) return res.errorOrNull;
    final current = state.value;
    if (current != null) {
      state = AsyncData([for (final n in current) n.copyWith(isRead: true)]);
    }
    ref.invalidate(unreadNotificationCountProvider);
    return null;
  }
}

final notificationsControllerProvider =
    AsyncNotifierProvider<NotificationsController, List<AppNotification>>(
  NotificationsController.new,
);
