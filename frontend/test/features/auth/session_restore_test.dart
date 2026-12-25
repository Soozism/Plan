import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show ThemeMode;
import 'package:mocktail/mocktail.dart';
import 'package:personal_os/app/router/app_router.dart';
import 'package:personal_os/core/api/api_client.dart';
import 'package:personal_os/core/di/preferences.dart';
import 'package:personal_os/core/di/providers.dart';
import 'package:personal_os/core/storage/token_store.dart';
import 'package:personal_os/features/auth/data/auth_repository.dart';
import 'package:personal_os/features/auth/domain/app_user.dart';
import 'package:personal_os/features/auth/presentation/auth_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeAdapter implements HttpClientAdapter {
  _FakeAdapter(this.handler);
  final Future<ResponseBody> Function(RequestOptions options) handler;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) =>
      handler(options);

  @override
  void close({bool force = false}) {}
}

class _MockSecureStorage extends Mock implements FlutterSecureStorage {}

ResponseBody _json(Object body, {int status = 200}) => ResponseBody.fromString(
      jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );

const _userJson = {'id': 'u-1', 'email': 'ada@example.com', 'first_name': 'Ada'};

/// A fresh container + API client over a pre-seeded [tokens] store:
/// exactly what a web page reload constructs.
ProviderContainer _reloadContainer(
  MemoryTokenStore tokens,
  Future<ResponseBody> Function(RequestOptions options) handler,
) {
  final dio = Dio(BaseOptions(baseUrl: 'http://test/api/v1'));
  dio.httpClientAdapter = _FakeAdapter(handler);
  final api = ApiClient.create(
    tokens: tokens,
    onSessionExpired: () async {},
    dio: dio,
    baseUrl: 'http://test/api/v1',
  );
  return ProviderContainer(overrides: [
    tokenStoreProvider.overrideWithValue(tokens),
    apiClientProvider.overrideWithValue(api),
  ]);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('SecureTokenStore persists the refresh token (no web carve-out)', () async {
    final storage = _MockSecureStorage();
    final backing = <String, String>{};
    when(() => storage.read(key: any(named: 'key')))
        .thenAnswer((inv) async => backing[inv.namedArguments[#key] as String]);
    when(() => storage.write(key: any(named: 'key'), value: any(named: 'value'))).thenAnswer((inv) async {
      backing[inv.namedArguments[#key] as String] = inv.namedArguments[#value] as String;
    });
    when(() => storage.delete(key: any(named: 'key'))).thenAnswer((inv) async {
      backing.remove(inv.namedArguments[#key] as String);
    });

    final store = SecureTokenStore(storage: storage);
    await store.writeTokens(access: 'a1', refresh: 'r1');
    expect(backing.values, contains('r1'));

    // A new store instance (page reload) reads the persisted token.
    final reloaded = SecureTokenStore(storage: storage);
    expect(await reloaded.readRefreshToken(), 'r1');
    expect(reloaded.accessToken, isNull, reason: 'access token stays memory-only');

    await reloaded.clear();
    expect(await SecureTokenStore(storage: storage).readRefreshToken(), isNull);
  });

  test('reload restore: pre-seeded storage -> authenticated, no login redirect', () async {
    final tokens = MemoryTokenStore();
    await tokens.writeTokens(access: 'stale', refresh: 'r1');
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      'personal_os.cached_user',
      jsonEncode(const AppUser(id: 'u-1', email: 'ada@example.com', firstName: 'Ada').toJson()..['id'] = 'u-1'),
    );

    var refreshCalls = 0;
    final container = _reloadContainer(tokens, (options) async {
      if (options.uri.path.endsWith('/identity/auth/token/refresh/')) {
        refreshCalls++;
        expect((options.data as Map)['refresh'], 'r1');
        return _json({'access': 'a2', 'refresh': 'r2'});
      }
      return _json(_userJson);
    });
    addTearDown(container.dispose);

    // While restoring, the router holds on splash and remembers the
    // deep link instead of bouncing to /login.
    expect(container.read(authControllerProvider), isA<AuthUnknown>());
    final splash = authRedirect(
      container.read(authControllerProvider),
      Uri.parse('/projects/p-9'),
    );
    expect(splash, '/splash?from=%2Fprojects%2Fp-9');

    await container.read(authControllerProvider.notifier).bootstrap();

    final auth = container.read(authControllerProvider);
    expect(auth, isA<AuthAuthenticated>());
    expect((auth as AuthAuthenticated).user.email, 'ada@example.com');
    expect(refreshCalls, 1);
    expect(await tokens.readRefreshToken(), 'r2', reason: 'rotated token stored');
    expect(tokens.accessToken, 'a2');
    // Lands back on the deep link, never on /login.
    expect(authRedirect(auth, Uri.parse(splash!)), '/projects/p-9');
  });

  test('concurrent bootstrap is single-flight (rotation cannot self-invalidate)', () async {
    final tokens = MemoryTokenStore();
    await tokens.writeTokens(access: 'stale', refresh: 'r1');
    var refreshCalls = 0;
    final container = _reloadContainer(tokens, (options) async {
      if (options.uri.path.endsWith('/identity/me/')) return _json(_userJson);
      refreshCalls++;
      await Future<void>.delayed(const Duration(milliseconds: 20));
      return _json({'access': 'a2', 'refresh': 'r2'});
    });
    addTearDown(container.dispose);

    final notifier = container.read(authControllerProvider.notifier);
    await Future.wait([notifier.bootstrap(), notifier.bootstrap(), notifier.bootstrap()]);

    expect(refreshCalls, 1);
    expect(container.read(authControllerProvider), isA<AuthAuthenticated>());
    expect(await tokens.readRefreshToken(), 'r2');
  });

  test('transient refresh failure at bootstrap keeps the stored session', () async {
    final tokens = MemoryTokenStore();
    await tokens.writeTokens(access: 'stale', refresh: 'r1');
    var fail = true;
    final container = _reloadContainer(tokens, (options) async {
      if (fail) return _json({'detail': 'boom'}, status: 500);
      return _json({'access': 'a2', 'refresh': 'r2'});
    });
    addTearDown(container.dispose);

    await container.read(authControllerProvider.notifier).bootstrap();
    final auth = container.read(authControllerProvider);
    expect(auth, isA<AuthUnauthenticated>());
    expect((auth as AuthUnauthenticated).expired, isFalse);
    expect(await tokens.readRefreshToken(), 'r1', reason: 'token survives a 5xx');

    // Next reload (backend back) restores without a manual login.
    fail = false;
    final container2 = _reloadContainer(tokens, (options) async {
      if (options.uri.path.endsWith('/identity/me/')) return _json(_userJson);
      return _json({'access': 'a3', 'refresh': 'r3'});
    });
    addTearDown(container2.dispose);
    await container2.read(authControllerProvider.notifier).bootstrap();
    expect(container2.read(authControllerProvider), isA<AuthAuthenticated>());
  });

  test('rejected refresh token clears storage and reports expiry', () async {
    final tokens = MemoryTokenStore();
    await tokens.writeTokens(access: 'stale', refresh: 'dead');
    final container = _reloadContainer(
      tokens,
      (options) async => _json({'detail': 'invalid'}, status: 401),
    );
    addTearDown(container.dispose);

    await container.read(authControllerProvider.notifier).bootstrap();
    final auth = container.read(authControllerProvider);
    expect(auth, isA<AuthUnauthenticated>());
    expect((auth as AuthUnauthenticated).expired, isTrue);
    expect(await tokens.readRefreshToken(), isNull);
  });

  test('first run with no stored token is signed out, not expired', () async {
    final tokens = MemoryTokenStore();
    final container = _reloadContainer(tokens, (options) async => _json(_userJson));
    addTearDown(container.dispose);

    await container.read(authControllerProvider.notifier).bootstrap();
    final auth = container.read(authControllerProvider);
    expect(auth, isA<AuthUnauthenticated>());
    expect((auth as AuthUnauthenticated).expired, isFalse);
  });

  test('login without a refresh token clears a previous account token', () async {
    final tokens = MemoryTokenStore();
    await tokens.writeTokens(access: 'old', refresh: 'previous-user-refresh');
    final dio = Dio(BaseOptions(baseUrl: 'http://test/api/v1'));
    dio.httpClientAdapter = _FakeAdapter(
      (options) async => _json({'access': 'a1', 'user': _userJson}),
    );
    final repo = AuthRepository(
      ApiClient.create(
        tokens: tokens,
        onSessionExpired: () async {},
        dio: dio,
        baseUrl: 'http://test/api/v1',
      ),
      tokens,
    );

    final result = await repo.login(email: 'ada@example.com', password: 'secret123');
    expect(result.isSuccess, isTrue);
    expect(tokens.accessToken, 'a1');
    expect(await tokens.readRefreshToken(), isNull);
  });

  test('interceptor: transient refresh failure keeps tokens and session', () async {
    final tokens = MemoryTokenStore();
    await tokens.writeTokens(access: 'expired', refresh: 'r1');
    var expiredSignalled = 0;

    final refreshDio = Dio(BaseOptions(baseUrl: 'http://test/api/v1'));
    refreshDio.httpClientAdapter = _FakeAdapter((options) async => _json({'detail': 'boom'}, status: 503));
    final mainDio = Dio(BaseOptions(baseUrl: 'http://test/api/v1'));
    mainDio.httpClientAdapter = _FakeAdapter((options) async => _json({'detail': 'expired'}, status: 401));

    final api = ApiClient.create(
      tokens: tokens,
      onSessionExpired: () async => expiredSignalled++,
      dio: mainDio,
      refreshDio: refreshDio,
      baseUrl: 'http://test/api/v1',
    );

    final result = await api.get<int>('/things/', decode: (_) => 1);
    expect(result.isFailure, isTrue);
    expect(expiredSignalled, 0);
    expect(await tokens.readRefreshToken(), 'r1');
  });

  group('authRedirect', () {
    const user = AppUser(id: 'u-1', email: 'ada@example.com');
    const signedIn = AuthAuthenticated(user);
    const signedOut = AuthUnauthenticated();

    test('verify-email is reachable signed out and signed in', () {
      final uri = Uri.parse('/verify-email?token=abc');
      expect(authRedirect(signedOut, uri), isNull);
      expect(authRedirect(signedIn, uri), isNull);
      // Through splash (reload on the emailed link) it is preserved.
      final splash = authRedirect(const AuthUnknown(), uri)!;
      expect(authRedirect(signedOut, Uri.parse(splash)), '/verify-email?token=abc');
      expect(authRedirect(signedIn, Uri.parse(splash)), '/verify-email?token=abc');
    });

    test('reset-password link survives splash while signed out', () {
      final uri = Uri.parse('/reset-password?token=abc');
      final splash = authRedirect(const AuthUnknown(), uri)!;
      expect(authRedirect(signedOut, Uri.parse(splash)), '/reset-password?token=abc');
      expect(authRedirect(signedOut, uri), isNull);
    });

    test('deep link is carried through login', () {
      final login = authRedirect(signedOut, Uri.parse('/people/c-1'))!;
      expect(login, '/login?from=%2Fpeople%2Fc-1');
      expect(authRedirect(signedOut, Uri.parse(login)), isNull);
      expect(authRedirect(signedIn, Uri.parse(login)), '/people/c-1');
    });

    test('unsafe or looping from targets fall back to overview', () {
      expect(
        authRedirect(signedIn, Uri.parse('/login?from=https%3A%2F%2Fevil.example')),
        '/overview',
      );
      expect(authRedirect(signedIn, Uri.parse('/splash?from=%2Flogin')), '/overview');
      expect(authRedirect(signedIn, Uri.parse('/splash')), '/overview');
      expect(authRedirect(signedIn, Uri.parse('/projects')), isNull);
      expect(authRedirect(signedOut, Uri.parse('/')), '/login');
    });
  });

  test('locale/theme preferences survive a reload (fresh container)', () async {
    final first = ProviderContainer();
    await first.read(prefsProvider.future);
    await first.read(prefsProvider.notifier).setLocale('fa');
    await first.read(prefsProvider.notifier).setThemeMode(ThemeMode.dark);
    first.dispose();

    final second = ProviderContainer();
    addTearDown(second.dispose);
    final prefs = await second.read(prefsProvider.future);
    expect(prefs.localeCode, 'fa');
    expect(prefs.themeMode, ThemeMode.dark);
  });
}
