import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_result.dart';
import '../../../core/di/providers.dart';
import '../../../core/errors/app_error.dart';
import '../data/auth_repository.dart';
import '../domain/app_user.dart';

sealed class AuthState {
  const AuthState();
}

final class AuthUnknown extends AuthState {
  const AuthUnknown();
}

final class AuthAuthenticated extends AuthState {
  const AuthAuthenticated(this.user);
  final AppUser user;
}

final class AuthUnauthenticated extends AuthState {
  const AuthUnauthenticated({this.expired = false});
  final bool expired;
}

/// Owns the session lifecycle: bootstrap → authenticated | unauthenticated.
/// The router redirects from this state; screens never check tokens directly.
class AuthController extends Notifier<AuthState> {
  @override
  AuthState build() => const AuthUnknown();

  AuthRepository get _repo => ref.read(authRepositoryProvider);

  Future<void>? _bootstrapping;

  /// Bumped whenever the session is established or dropped outside
  /// bootstrap, so a slow restore can never overwrite a fresher
  /// login/logout that happened while it was in flight.
  int _generation = 0;

  Future<void> bootstrap() {
    // Single-flight: two concurrent restores would both present the
    // same refresh token; with rotation the second one is rejected
    // and would clear the token the first one just stored.
    return _bootstrapping ??=
        _bootstrap().whenComplete(() => _bootstrapping = null);
  }

  Future<void> _bootstrap() async {
    final generation = _generation;
    state = const AuthUnknown();
    final result = await _repo.restoreSession();
    if (generation != _generation) return;
    switch (result) {
      case ApiSuccess(:final data):
        state = AuthAuthenticated(data);
      case ApiFailure(:final error):
        // "Expired" only when a stored session was actually rejected;
        // a first run with no token (or a transient failure) is a
        // plain signed-out state, not an expiry.
        state = AuthUnauthenticated(
          expired: error is UnauthorizedError && error.expired,
        );
    }
  }

  Future<AppError?> login(
      {required String email, required String password}) async {
    final result = await _repo.login(email: email, password: password);
    switch (result) {
      case ApiSuccess(:final data):
        _generation++;
        state = AuthAuthenticated(data.user);
        return null;
      case ApiFailure(:final error):
        return error;
    }
  }

  Future<ApiResult<AppUser>> register({
    required String email,
    required String password,
    required String passwordConfirm,
    String? firstName,
    String? lastName,
  }) =>
      _repo.register(
        email: email,
        password: password,
        passwordConfirm: passwordConfirm,
        firstName: firstName,
        lastName: lastName,
      );

  Future<ApiResult<String>> requestPasswordReset(String email) =>
      _repo.requestPasswordReset(email);

  Future<ApiResult<AppUser>> confirmPasswordReset({
    required String token,
    required String newPassword,
    required String newPasswordConfirm,
  }) =>
      _repo.confirmPasswordReset(
        token: token,
        newPassword: newPassword,
        newPasswordConfirm: newPasswordConfirm,
      );

  Future<AppUser?> verifyEmail(String token) async {
    final res = await _repo.verifyEmail(token);
    if (res is ApiSuccess<AppUser>) {
      if (state is AuthAuthenticated) state = AuthAuthenticated(res.data);
      return res.data;
    }
    return null;
  }

  /// Keeps the in-memory account identity in sync after a profile edit,
  /// and refreshes the cached profile restoreSession would otherwise reuse.
  void updateUser(AppUser user) {
    if (state is AuthAuthenticated) {
      state = AuthAuthenticated(user);
      unawaited(_repo.cacheUser(user));
    }
  }

  Future<void> logout() async {
    await _repo.logout();
    _dropSession(expired: false);
  }

  /// Called by the API interceptor when refresh fails. The interceptor
  /// already cleared the tokens; the cached profile must go too, or the
  /// next login/restore could surface the previous user's profile.
  Future<void> onSessionExpired() async {
    await _repo.clearProfileCache();
    if (state is AuthUnauthenticated) return;
    _dropSession(expired: true);
  }

  void _dropSession({required bool expired}) {
    _generation++;
    state = AuthUnauthenticated(expired: expired);
    ref.read(sessionEpochProvider.notifier).bump();
  }
}

/// Bumps on every session drop so session-scoped caches refetch for the next user.
class SessionEpoch extends Notifier<int> {
  @override
  int build() => 0;
  void bump() => state = state + 1;
}

final authControllerProvider =
    NotifierProvider<AuthController, AuthState>(AuthController.new);
final sessionEpochProvider =
    NotifierProvider<SessionEpoch, int>(SessionEpoch.new);
