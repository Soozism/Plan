import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:personal_os/core/api/api_client.dart';
import 'package:personal_os/core/storage/token_store.dart';
import 'package:personal_os/features/auth/data/auth_repository.dart';
import 'package:personal_os/features/auth/domain/app_user.dart';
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

ResponseBody _json(Object body, {int status = 200}) => ResponseBody.fromString(
      jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );

const _cachedUserKey = 'personal_os.cached_user';
const _user = AppUser(id: 'u-1', email: 'ada@example.com', firstName: 'Ada');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MemoryTokenStore tokens;
  late List<String> requestedPaths;
  late AuthRepository repo;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    tokens = MemoryTokenStore();
    await tokens.writeTokens(access: 'access', refresh: 'refresh');
    requestedPaths = [];
    final dio = Dio(BaseOptions(baseUrl: 'http://test/api/v1'));
    dio.httpClientAdapter = _FakeAdapter((options) async {
      requestedPaths.add(options.uri.path);
      if (options.uri.path.endsWith('/identity/me/')) {
        return _json({'id': 'u-1', 'email': 'ada@example.com', 'first_name': 'Ada'});
      }
      return _json({'detail': 'ok'});
    });
    final api = ApiClient.create(
      tokens: tokens,
      onSessionExpired: () async {},
      dio: dio,
      baseUrl: 'http://test/api/v1',
    );
    repo = AuthRepository(api, tokens);
  });

  test('fetchMe uses GET /identity/me/ with no pk segment', () async {
    final result = await repo.fetchMe();
    expect(result.isSuccess, isTrue);
    expect(result.dataOrNull?.email, 'ada@example.com');
    expect(requestedPaths, ['/api/v1/identity/me/']);
  });

  test('logout clears tokens and the cached profile', () async {
    await repo.cacheUser(_user);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(_cachedUserKey), isNotNull);

    await repo.logout();

    expect(tokens.accessToken, isNull);
    expect(await tokens.readRefreshToken(), isNull);
    expect(prefs.getString(_cachedUserKey), isNull);
  });

  test('clearProfileCache drops the cached profile (session expiry)', () async {
    await repo.cacheUser(_user);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(_cachedUserKey), isNotNull);

    await repo.clearProfileCache();

    expect(prefs.getString(_cachedUserKey), isNull);
  });
}
