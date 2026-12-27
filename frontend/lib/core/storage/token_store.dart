import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
///
/// WebCrypto (`crypto.subtle`) only exists in secure contexts
/// (HTTPS or localhost). On a plain-HTTP origin the secure-storage
/// write throws or never completes, which used to hang login forever
/// after a successful 200 response. Every storage operation therefore
/// has a timeout and falls back to SharedPreferences (localStorage on
/// web) so the session still persists; on HTTPS the encrypted store
/// is used as before.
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
  static const _timeout = Duration(seconds: 3);

  final FlutterSecureStorage _storage;
  String? _access;

  /// True once the encrypted store has failed (e.g. insecure origin);
  /// from then on go straight to the fallback.
  bool _secureUnavailable = false;

  @override
  String? get accessToken => _access;

  Future<SharedPreferences> get _prefs => SharedPreferences.getInstance();

  @override
  Future<String?> readRefreshToken() async {
    if (!_secureUnavailable) {
      try {
        final value = await _storage.read(key: _kRefresh).timeout(_timeout);
        if (value != null) return value;
      } catch (_) {
        _secureUnavailable = true;
      }
    }
    return (await _prefs).getString(_kRefresh);
  }

  @override
  Future<void> writeTokens({required String access, String? refresh}) async {
    _access = access;
    // A null refresh means "backend did not rotate"; keep the stored
    // one. Callers establishing a brand-new session (login) clear the
    // store first so a previous account's token can never survive.
    if (refresh == null) return;
    if (!_secureUnavailable) {
      try {
        await _storage.write(key: _kRefresh, value: refresh).timeout(_timeout);
        return;
      } catch (_) {
        _secureUnavailable = true;
      }
    }
    await (await _prefs).setString(_kRefresh, refresh);
  }

  @override
  Future<void> setAccessOnly(String access) async {
    _access = access;
  }

  @override
  Future<void> clear() async {
    _access = null;
    if (!_secureUnavailable) {
      try {
        await _storage.delete(key: _kRefresh).timeout(_timeout);
      } catch (_) {
        _secureUnavailable = true;
      }
    }
    await (await _prefs).remove(_kRefresh);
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
