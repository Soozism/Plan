import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:personal_os/core/api/api_client.dart';
import 'package:personal_os/core/config/env.dart';
import 'package:personal_os/core/storage/token_store.dart';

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

void main() {
  test('401 refreshes once for concurrent requests, rotates token and retries', () async {
    final tokens = MemoryTokenStore();
    await tokens.writeTokens(access: 'expired', refresh: 'r1');

    var refreshCalls = 0;
    final refreshDio = Dio(BaseOptions(baseUrl: 'http://test/api/v1'));
    refreshDio.httpClientAdapter = _FakeAdapter((options) async {
      refreshCalls++;
      expect(options.uri.path, '/api/v1/identity/auth/token/refresh/');
      expect((options.data as Map)['refresh'], 'r1');
      await Future<void>.delayed(const Duration(milliseconds: 10));
      return _json({'access': 'fresh', 'refresh': 'r2'});
    });

    var apiCalls = 0;
    final mainDio = Dio(BaseOptions(baseUrl: 'http://test/api/v1'));
    mainDio.httpClientAdapter = _FakeAdapter((options) async {
      apiCalls++;
      final auth = options.headers['Authorization'];
      if (auth == 'Bearer fresh') return _json({'ok': true});
      return _json({'detail': 'expired'}, status: 401);
    });

    final api = ApiClient.create(
      tokens: tokens,
      onSessionExpired: () async {},
      dio: mainDio,
      refreshDio: refreshDio,
      baseUrl: 'http://test/api/v1',
    );

    final results = await Future.wait([
      api.get<bool>('/things/1/', decode: (d) => (d as Map)['ok'] == true),
      api.get<bool>('/things/2/', decode: (d) => (d as Map)['ok'] == true),
    ]);

    expect(results.every((r) => r.dataOrNull == true), isTrue);
    expect(refreshCalls, 1, reason: 'single-flight refresh');
    expect(apiCalls, 4, reason: 'two initial 401s + two retries');
    expect(tokens.accessToken, 'fresh');
    expect(await tokens.readRefreshToken(), 'r2');
  });

  test('failed refresh clears tokens, signals expiry and marks error expired', () async {
    final tokens = MemoryTokenStore();
    await tokens.writeTokens(access: 'expired', refresh: 'bad');
    var expiredSignalled = 0;

    final refreshDio = Dio(BaseOptions(baseUrl: 'http://test/api/v1'));
    refreshDio.httpClientAdapter = _FakeAdapter((options) async => _json({'detail': 'invalid'}, status: 401));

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
    expect(result.errorOrNull?.userMessageKey, 'sessionExpired');
    expect(expiredSignalled, 1);
    expect(tokens.accessToken, isNull);
    expect(await tokens.readRefreshToken(), isNull);
  });

  test('public auth paths are sent without bearer header and never refresh', () async {
    final tokens = MemoryTokenStore();
    await tokens.writeTokens(access: 'should-not-be-attached');

    String? seenAuth;
    final mainDio = Dio(BaseOptions(baseUrl: 'http://test/api/v1'));
    mainDio.httpClientAdapter = _FakeAdapter((options) async {
      seenAuth = options.headers['Authorization'] as String?;
      return _json({'detail': 'Invalid credentials'}, status: 401);
    });

    final api = ApiClient.create(
      tokens: tokens,
      onSessionExpired: () async {},
      dio: mainDio,
      baseUrl: 'http://test/api/v1',
    );

    final result = await api.post<Map<String, dynamic>>(
      ApiPaths.login,
      body: {'email': 'a@b.c', 'password': 'x'},
      decode: (d) => Map<String, dynamic>.from(d as Map),
    );

    expect(seenAuth, isNull);
    expect(result.isFailure, isTrue);
    expect(result.errorOrNull?.userMessageKey, 'unauthorized');
  });
}
