import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_result.dart';
import '../../../core/errors/app_error.dart';
import '../../auth/domain/app_user.dart';
import '../../auth/presentation/auth_controller.dart';
import '../data/settings_repository.dart';
import '../domain/user_settings.dart';

final settingsProvider =
    AsyncNotifierProvider<SettingsController, UserSettings>(
        SettingsController.new);

class SettingsController extends AsyncNotifier<UserSettings> {
  @override
  Future<UserSettings> build() async {
    ref.watch(sessionEpochProvider);
    return _fetch();
  }

  Future<UserSettings> _fetch() async {
    final res = await ref.read(settingsRepositoryProvider).getSettings();
    switch (res) {
      case ApiSuccess(:final data):
        return data;
      case ApiFailure(:final error):
        throw error;
    }
  }

  Future<void> refresh() async {
    state = await AsyncValue.guard(_fetch);
  }

  void set(UserSettings value) => state = AsyncData(value);
}

final profileProvider = FutureProvider.autoDispose<AppUser>((ref) async {
  ref.watch(sessionEpochProvider);
  final res = await ref.read(settingsRepositoryProvider).getProfile();
  switch (res) {
    case ApiSuccess(:final data):
      return data;
    case ApiFailure(:final error):
      throw error;
  }
});

final sessionsProvider =
    FutureProvider.autoDispose<List<UserSessionInfo>>((ref) async {
  ref.watch(sessionEpochProvider);
  final res = await ref.read(settingsRepositoryProvider).listSessions();
  switch (res) {
    case ApiSuccess(:final data):
      return data;
    case ApiFailure(:final error):
      throw error;
  }
});

/// Saves only the changed keys and adopts the server's canonical response.
Future<AppError?> saveSettings(
    WidgetRef ref, Map<String, dynamic> patch) async {
  if (patch.isEmpty) {
    return null;
  }
  final res = await ref.read(settingsRepositoryProvider).updateSettings(patch);
  switch (res) {
    case ApiSuccess(:final data):
      ref.read(settingsProvider.notifier).set(data);
      return null;
    case ApiFailure(:final error):
      return error;
  }
}

Future<AppError?> saveProfile(WidgetRef ref, Map<String, dynamic> patch) async {
  if (patch.isEmpty) {
    return null;
  }
  final res = await ref.read(settingsRepositoryProvider).updateProfile(patch);
  switch (res) {
    case ApiSuccess(:final data):
      ref.read(authControllerProvider.notifier).updateUser(data);
      ref.invalidate(profileProvider);
      return null;
    case ApiFailure(:final error):
      return error;
  }
}

Future<AppError?> changePassword(
  WidgetRef ref, {
  required String currentPassword,
  required String newPassword,
  required String newPasswordConfirm,
}) async {
  final res = await ref.read(settingsRepositoryProvider).changePassword(
        currentPassword: currentPassword,
        newPassword: newPassword,
        newPasswordConfirm: newPasswordConfirm,
      );
  return res.errorOrNull;
}

Future<AppError?> revokeAllSessions(WidgetRef ref) async {
  final res = await ref.read(settingsRepositoryProvider).revokeAllSessions();
  switch (res) {
    case ApiSuccess():
      ref.invalidate(sessionsProvider);
      return null;
    case ApiFailure(:final error):
      return error;
  }
}

Future<AppError?> revokeSession(WidgetRef ref, String id) async {
  final res = await ref.read(settingsRepositoryProvider).revokeSession(id);
  switch (res) {
    case ApiSuccess():
      ref.invalidate(sessionsProvider);
      return null;
    case ApiFailure(:final error):
      return error;
  }
}

final tokensProvider =
    FutureProvider.autoDispose<List<PersonalAccessTokenInfo>>((ref) async {
  ref.watch(sessionEpochProvider);
  final res = await ref.read(settingsRepositoryProvider).listTokens();
  switch (res) {
    case ApiSuccess(:final data):
      return data;
    case ApiFailure(:final error):
      throw error;
  }
});

Future<(PersonalAccessTokenInfo?, AppError?)> createToken(
  WidgetRef ref, {
  required String name,
  required bool canWrite,
  int? expiresInDays,
}) async {
  final res = await ref.read(settingsRepositoryProvider).createToken(
        name: name,
        canWrite: canWrite,
        expiresInDays: expiresInDays,
      );
  switch (res) {
    case ApiSuccess(:final data):
      ref.invalidate(tokensProvider);
      return (data, null);
    case ApiFailure(:final error):
      return (null, error);
  }
}

Future<AppError?> revokeToken(WidgetRef ref, String id) async {
  final res = await ref.read(settingsRepositoryProvider).revokeToken(id);
  switch (res) {
    case ApiSuccess():
      ref.invalidate(tokensProvider);
      return null;
    case ApiFailure(:final error):
      return error;
  }
}
