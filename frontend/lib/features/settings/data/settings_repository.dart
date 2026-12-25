import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/api/api_result.dart';
import '../../../core/config/env.dart';
import '../../../core/di/providers.dart';
import '../../auth/domain/app_user.dart';
import '../domain/user_settings.dart';

/// Core settings has no singleton route: `GET/PATCH /core/settings/{pk}/`
/// ignores the pk and always returns the caller's settings, so the nil
/// UUID is safe there. The profile uses the real `GET/PATCH
/// /identity/me/` route and needs no pk segment.
const _nilId = '00000000-0000-0000-0000-000000000000';

final settingsRepositoryProvider = Provider<SettingsRepository>(
  (ref) => SettingsRepository(ref.watch(apiClientProvider)),
);

UserSettings _settings(dynamic d) =>
    UserSettings.fromJson(Map<String, dynamic>.from(d as Map));
AppUser _user(dynamic d) =>
    AppUser.fromJson(Map<String, dynamic>.from(d as Map));
String _message(dynamic d) => d is Map ? (d['message'] ?? '').toString() : '';

/// Settings, profile and security endpoints (identity + core).
class SettingsRepository {
  SettingsRepository(this._api);

  final ApiClient _api;

  String get _settingsPath => '${ApiPaths.settings}$_nilId/';
  String get _profilePath => ApiPaths.me;

  Future<ApiResult<UserSettings>> getSettings() => _api.get<UserSettings>(
        _settingsPath,
        decode: _settings,
      );

  Future<ApiResult<UserSettings>> updateSettings(Map<String, dynamic> patch) =>
      _api.patch<UserSettings>(_settingsPath, body: patch, decode: _settings);

  Future<ApiResult<AppUser>> getProfile() => _api.get<AppUser>(
        _profilePath,
        decode: _user,
      );

  Future<ApiResult<AppUser>> updateProfile(Map<String, dynamic> patch) =>
      _api.patch<AppUser>(_profilePath, body: patch, decode: _user);

  Future<ApiResult<String>> changePassword({
    required String currentPassword,
    required String newPassword,
    required String newPasswordConfirm,
  }) =>
      _api.post<String>(
        ApiPaths.changePassword,
        body: {
          'current_password': currentPassword,
          'new_password': newPassword,
          'new_password_confirm': newPasswordConfirm,
        },
        decode: _message,
      );

  Future<ApiResult<List<UserSessionInfo>>> listSessions() =>
      _api.get<List<UserSessionInfo>>(
        ApiPaths.mySessions,
        decode: (d) => parseList<UserSessionInfo>(d, UserSessionInfo.fromJson),
      );

  /// Revokes every session except the current one (backend semantics).
  Future<ApiResult<String>> revokeAllSessions() => _api.delete<String>(
        ApiPaths.revokeAllSessions,
        decode: _message,
      );

  Future<ApiResult<void>> revokeSession(String id) => _api.delete<void>(
        '${ApiPaths.sessions}$id/',
        decode: (_) {},
      );

  Future<ApiResult<List<PersonalAccessTokenInfo>>> listTokens() =>
      _api.get<List<PersonalAccessTokenInfo>>(
        ApiPaths.personalAccessTokens,
        decode: (d) =>
            parseList<PersonalAccessTokenInfo>(d, PersonalAccessTokenInfo.fromJson),
      );

  /// The response carries the plaintext token exactly once.
  Future<ApiResult<PersonalAccessTokenInfo>> createToken({
    required String name,
    required bool canWrite,
    int? expiresInDays,
  }) =>
      _api.post<PersonalAccessTokenInfo>(
        ApiPaths.personalAccessTokens,
        body: {
          'name': name,
          'scopes': canWrite ? ['read', 'write'] : ['read'],
          if (expiresInDays != null) 'expires_in_days': expiresInDays,
        },
        decode: (d) => PersonalAccessTokenInfo.fromJson(
            Map<String, dynamic>.from(d as Map)),
      );

  Future<ApiResult<void>> revokeToken(String id) => _api.delete<void>(
        '${ApiPaths.personalAccessTokens}$id/',
        decode: (_) {},
      );
}
