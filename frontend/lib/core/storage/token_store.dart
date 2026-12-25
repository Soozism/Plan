import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Holds credentials for the API client.
///
/// - The access token lives in memory only, on every platform; it is
///   re-minted from the refresh token at bootstrap.
/// - The refresh token is persisted on every platform, including web,
///   so a page reload restores the session instead of logging the user
///   out. Native uses the platform keystore/keychain. Web uses
///   `flutter_secure_storage`'s encrypted local storage
///   (`useSessionStorage: false` — session storage would be dropped
///   when the tab closes and must not be used here). The stored value
///   is encrypted with a non-extractable WebCrypto key kept in
///   IndexedDB, so it is not readable as plaintext from localStorage,
///   though like any JS-reachable storage it is not a substitute for
///   an HttpOnly cookie if the backend ever offers one.
abstract interface class TokenStore {
  String? get accessToken;
  Future<String?> readRefreshToken();
  Future<void> writeTokens({required String access, String? refresh});
  Future<void> setAccessOnly(String access);
  Future<void> clear();
}

class SecureTokenStore implements TokenStore {
  SecureTokenStore({FlutterSecureStorage? storage})
      : _storage = storage ??
            const FlutterSecureStorage(
              webOptions: WebOptions(useSessionStorage: false),
            );

  static const _kRefresh = 'personal_os.refresh_token';

  final FlutterSecureStorage _storage;
  String? _access;

  @override
  String? get accessToken => _access;

  @override
  Future<String?> readRefreshToken() => _storage.read(key: _kRefresh);

  @override
  Future<void> writeTokens({required String access, String? refresh}) async {
    _access = access;
    // A null refresh means "backend did not rotate"; keep the stored
    // one. Callers establishing a brand-new session (login) clear the
    // store first so a previous account's token can never survive.
    if (refresh != null) {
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
    await _storage.delete(key: _kRefresh);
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
