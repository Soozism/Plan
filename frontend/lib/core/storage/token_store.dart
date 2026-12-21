import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Holds credentials for the API client.
///
/// - The access token lives in memory only, on every platform.
/// - Native: the refresh token is kept in the platform keystore/keychain.
/// - Web: no JS-reachable persistence. A page reload requires login until the
///   backend offers an HttpOnly refresh cookie (KI-010 / BR-13). This is a
///   deliberate trade-off, not an oversight.
abstract interface class TokenStore {
  String? get accessToken;
  Future<String?> readRefreshToken();
  Future<void> writeTokens({required String access, String? refresh});
  Future<void> setAccessOnly(String access);
  Future<void> clear();
}

class SecureTokenStore implements TokenStore {
  SecureTokenStore({FlutterSecureStorage? storage, bool? web})
      : _web = web ?? kIsWeb,
        _storage = storage ?? const FlutterSecureStorage();

  static const _kRefresh = 'personal_os.refresh_token';

  final FlutterSecureStorage _storage;
  final bool _web;
  String? _access;

  @override
  String? get accessToken => _access;

  @override
  Future<String?> readRefreshToken() async {
    if (_web) return null;
    return _storage.read(key: _kRefresh);
  }

  @override
  Future<void> writeTokens({required String access, String? refresh}) async {
    _access = access;
    if (!_web && refresh != null) {
      await _storage.write(key: _kRefresh, value: refresh);
    }
  }

  @override
  Future<void> setAccessOnly(String access) async {
    _access = access;
  }

  @override
  Future<void> clear() async {
    _access = null;
    if (!_web) await _storage.delete(key: _kRefresh);
  }
}

/// In-memory store for tests and ephemeral sessions.
class MemoryTokenStore implements TokenStore {
  String? _access;
  String? _refresh;

  @override
  String? get accessToken => _access;

  @override
  Future<String?> readRefreshToken() async => _refresh;

  @override
  Future<void> writeTokens({required String access, String? refresh}) async {
    _access = access;
    if (refresh != null) _refresh = refresh;
  }

  @override
  Future<void> setAccessOnly(String access) async => _access = access;

  @override
  Future<void> clear() async {
    _access = null;
    _refresh = null;
  }
}
