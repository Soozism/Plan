import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/api/api_client.dart';
import '../../../core/api/api_result.dart';
import '../../../core/config/env.dart';
import '../../../core/errors/app_error.dart';
import '../../../core/storage/token_store.dart';
import '../domain/app_user.dart';

class LoginResult {
  const LoginResult({required this.user});
  final AppUser user;
}

/// Thin data gateway for identity endpoints (API_INTEGRATION.md §3).
class AuthRepository {
  AuthRepository(this._api, this._tokens);

  final ApiClient _api;
  final TokenStore _tokens;

  Future<ApiResult<LoginResult>> login(
      {required String email, required String password}) async {
    String? access;
    String? refresh;
    final res = await _api.post<LoginResult>(
      ApiPaths.login,
      body: {'email': email.trim(), 'password': password},
      decode: (data) {
        final map = Map<String, dynamic>.from(data as Map);
        access = map['access'] as String?;
        refresh = map['refresh'] as String?;
        return LoginResult(
          user: AppUser.fromJson(Map<String, dynamic>.from(map['user'] as Map)),
        );
      },
    );
    if (res is ApiSuccess<LoginResult>) {
      if (access == null) {
        return const ApiFailure(UnauthorizedError());
      }
      // Tokens are persisted only after a successful, fully parsed login.
      // Clear first: a login response without a refresh token must not
      // leave a previous account's stored refresh token behind, or the
      // next reload would restore the wrong user.
      await _tokens.clear();
      await _tokens.writeTokens(access: access!, refresh: refresh);
      await _cacheUser(res.data.user);
    }
    return res;
  }

  static const _kCachedUser = 'personal_os.cached_user';

  Future<void> _cacheUser(AppUser user) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        _kCachedUser, jsonEncode(user.toJson()..['id'] = user.id));
  }

  Future<AppUser?> _readCachedUser() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_kCachedUser);
    if (raw == null) return null;
    try {
      return AppUser.fromJson(
          Map<String, dynamic>.from(jsonDecode(raw) as Map));
    } catch (_) {
      return null;
    }
  }

  Future<void> _clearCache() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kCachedUser);
  }

  /// Drops the cached profile. Called on logout and on session expiry so
  /// the next account never restores the previous user's profile.
  Future<void> clearProfileCache() => _clearCache();

  /// Refreshes the cached profile after a profile edit, so a later
  /// [restoreSession] does not resurrect the stale copy.
  Future<void> cacheUser(AppUser user) => _cacheUser(user);

  /// Restores a session from the stored refresh token (rotation applies).
  /// Works on web too: the refresh token is persisted there as well, so
  /// a page reload lands back in the app instead of on the login page.
  Future<ApiResult<AppUser>> restoreSession() async {
    final refresh = await _tokens.readRefreshToken();
    if (refresh == null) return const ApiFailure(UnauthorizedError());
    String? access;
    String? newRefresh;
    final refreshed = await _api.post<bool>(
      ApiPaths.refresh,
      body: {'refresh': refresh},
      decode: (data) {
        final map = Map<String, dynamic>.from(data as Map);
        access = map['access'] as String?;
        newRefresh = map['refresh'] as String?;
        return access != null;
      },
    );
    if (refreshed is ApiFailure<bool>) {
      final error = refreshed.error;
      // Only an auth rejection proves the stored refresh token is dead.
      // A transient failure (offline, timeout, 5xx) must not destroy a
      // still-valid session: keep the token so the next reload can
      // restore it, and surface the real error instead of "expired".
      if (error is UnauthorizedError || error is ForbiddenError) {
        await _tokens.clear();
        await _clearCache();
        return const ApiFailure(UnauthorizedError(expired: true));
      }
      return ApiFailure(error);
    }
    if (access == null) {
      return const ApiFailure(UnknownError());
    }
    await _tokens.writeTokens(access: access!, refresh: newRefresh);
    final cached = await _readCachedUser();
    if (cached != null) return ApiSuccess(cached);
    final me = await fetchMe();
    if (me is ApiSuccess<AppUser>) await _cacheUser(me.data);
    return me;
  }

  Future<ApiResult<AppUser>> register({
    required String email,
    required String password,
    required String passwordConfirm,
    String? firstName,
    String? lastName,
  }) =>
      _api.post<AppUser>(
        ApiPaths.register,
        body: {
          'email': email.trim(),
          'password': password,
          'password_confirm': passwordConfirm,
          if (firstName != null && firstName.isNotEmpty)
            'first_name': firstName,
          if (lastName != null && lastName.isNotEmpty) 'last_name': lastName,
        },
        decode: (d) => AppUser.fromJson(Map<String, dynamic>.from(d as Map)),
      );

  Future<ApiResult<AppUser>> verifyEmail(String token) => _api.post<AppUser>(
        ApiPaths.verifyEmail,
        body: {'token': token},
        decode: (d) => AppUser.fromJson(Map<String, dynamic>.from(d as Map)),
      );

  Future<ApiResult<String>> requestPasswordReset(String email) =>
      _api.post<String>(
        ApiPaths.passwordReset,
        body: {'email': email.trim()},
        decode: (d) => ((d as Map)['message'] ?? '').toString(),
      );

  Future<ApiResult<AppUser>> confirmPasswordReset({
    required String token,
    required String newPassword,
    required String newPasswordConfirm,
  }) =>
      _api.post<AppUser>(
        ApiPaths.passwordResetConfirm,
        body: {
          'token': token,
          'new_password': newPassword,
          'new_password_confirm': newPasswordConfirm,
        },
        decode: (d) => AppUser.fromJson(Map<String, dynamic>.from(d as Map)),
      );

  /// `GET /identity/me/` — the caller's own profile; no pk segment.
  Future<ApiResult<AppUser>> fetchMe() => _api.get<AppUser>(
        ApiPaths.me,
        decode: (d) => AppUser.fromJson(Map<String, dynamic>.from(d as Map)),
      );

  Future<void> logout() async {
    final refresh = await _tokens.readRefreshToken();
    if (refresh != null) {
      try {
        await _api.post<void>(
          ApiPaths.tokenBlacklist,
          body: {'refresh': refresh},
          decode: (_) {},
        );
      } catch (_) {
        // Best-effort revoke; local logout proceeds regardless.
      }
    }
    await _tokens.clear();
    await _clearCache();
  }
}
