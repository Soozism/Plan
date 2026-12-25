import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../config/env.dart';
import '../errors/app_error.dart';
import '../storage/token_store.dart';
import 'api_result.dart';

typedef Json = Map<String, dynamic>;

/// Endpoints that never carry a bearer token and never trigger a refresh.
const _publicPaths = {
  ApiPaths.login,
  ApiPaths.register,
  ApiPaths.refresh,
  ApiPaths.verifyEmail,
  ApiPaths.passwordReset,
  ApiPaths.passwordResetConfirm,
};

/// Owns token attachment, single-flight refresh with rotation, and session
/// expiry signalling. Never logs headers or tokens.
class AuthInterceptor extends Interceptor {
  AuthInterceptor({
    required Dio client,
    required TokenStore tokens,
    required Dio refreshDio,
    required String apiRoot,
    required Future<void> Function() onSessionExpired,
  })  : _client = client,
        _tokens = tokens,
        _refreshDio = refreshDio,
        _apiRoot = apiRoot,
        _onSessionExpired = onSessionExpired;

  final Dio _client;
  final TokenStore _tokens;
  final Dio _refreshDio;
  final String _apiRoot;
  final Future<void> Function() _onSessionExpired;
  Future<_RefreshOutcome>? _refreshing;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    final token = _tokens.accessToken;
    if (token != null && !_publicPaths.contains(options.path)) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    options.headers.putIfAbsent('Accept', () => 'application/json');
    handler.next(options);
  }

  @override
  Future<void> onError(
      DioException err, ErrorInterceptorHandler handler) async {
    final options = err.requestOptions;
    final isAuthFailure = err.response?.statusCode == 401;
    final alreadyRetried = options.extra['retried'] == true;

    if (!isAuthFailure ||
        alreadyRetried ||
        _publicPaths.contains(options.path)) {
      handler.next(err);
      return;
    }

    final outcome = await _refreshOnce();
    final newAccess = outcome.access;
    if (newAccess == null) {
      if (!outcome.tokenRejected) {
        // Transient refresh failure (offline, timeout, 5xx): the stored
        // refresh token may still be valid, so do not clear it and do
        // not expire the session. Fail this request with the original
        // 401; the next request retries the refresh.
        handler.next(err);
        return;
      }
      await _tokens.clear();
      await _onSessionExpired();
      handler.next(err.copyWith(error: const UnauthorizedError(expired: true)));
      return;
    }

    try {
      // Replay through the origin client so the request keeps its base URL and
      // interceptor chain; the token store now holds the refreshed access token.
      final retryOptions = options.copyWith(
        headers: Map<String, dynamic>.from(options.headers)
          ..['Authorization'] = 'Bearer $newAccess',
        extra: {...options.extra, 'retried': true},
      );
      final response = await _client.fetch<dynamic>(retryOptions);
      handler.resolve(response);
    } on DioException catch (e) {
      handler.next(e);
    }
  }

  /// Concurrent 401s await the same refresh. Rotation means the new refresh
  /// token replaces the old one immediately.
  Future<_RefreshOutcome> _refreshOnce() {
    return _refreshing ??= _doRefresh().whenComplete(() => _refreshing = null);
  }

  Future<_RefreshOutcome> _doRefresh() async {
    final refresh = await _tokens.readRefreshToken();
    // No stored token: nothing to restore, the session is simply over.
    if (refresh == null) return const _RefreshOutcome.rejected();
    try {
      final res = await _refreshDio.post<dynamic>(
        '$_apiRoot${ApiPaths.refresh}',
        data: {'refresh': refresh},
        options: Options(headers: {'Accept': 'application/json'}),
      );
      final data = res.data;
      if (data is! Map || data['access'] is! String) {
        return const _RefreshOutcome.transient();
      }
      final newAccess = data['access'] as String;
      final newRefresh = data['refresh'] as String?;
      await _tokens.writeTokens(access: newAccess, refresh: newRefresh);
      return _RefreshOutcome.ok(newAccess);
    } on DioException catch (e) {
      final status = e.response?.statusCode;
      // 401/403 proves the refresh token is dead (expired, revoked or
      // already rotated away). Anything else may succeed on retry.
      if (status == 401 || status == 403) {
        return const _RefreshOutcome.rejected();
      }
      return const _RefreshOutcome.transient();
    }
  }
}

/// Result of a token refresh attempt. [tokenRejected] distinguishes a
/// definitively dead refresh token (clear it, expire the session) from
/// a transient failure (keep it, retry on the next request).
class _RefreshOutcome {
  const _RefreshOutcome.ok(this.access) : tokenRejected = false;
  const _RefreshOutcome.rejected()
      : access = null,
        tokenRejected = true;
  const _RefreshOutcome.transient()
      : access = null,
        tokenRejected = false;

  final String? access;
  final bool tokenRejected;
}

/// The single HTTP gateway. Every feature repository goes through this class.
class ApiClient {
  ApiClient._(this._dio, this._tokens);

  factory ApiClient.create({
    required TokenStore tokens,
    required Future<void> Function() onSessionExpired,
    Dio? dio,
    Dio? refreshDio,
    String? baseUrl,
  }) {
    final root = baseUrl ?? Env.apiRoot;
    final refresh = refreshDio ??
        Dio(
          BaseOptions(
            baseUrl: root,
            connectTimeout: const Duration(seconds: 12),
            receiveTimeout: const Duration(seconds: 20),
            sendTimeout: const Duration(seconds: 20),
            contentType: Headers.jsonContentType,
          ),
        );
    final mainDio = dio ??
        Dio(
          BaseOptions(
            baseUrl: root,
            connectTimeout: const Duration(seconds: 12),
            receiveTimeout: const Duration(seconds: 30),
            sendTimeout: const Duration(seconds: 30),
            contentType: Headers.jsonContentType,
          ),
        );
    mainDio.interceptors.add(
      AuthInterceptor(
        client: mainDio,
        tokens: tokens,
        refreshDio: refresh,
        apiRoot: root,
        onSessionExpired: onSessionExpired,
      ),
    );
    if (!kReleaseMode) {
      mainDio.interceptors.add(
        LogInterceptor(
          request: false,
          requestHeader: false,
          requestBody: false,
          responseHeader: false,
          responseBody: false,
          error: false,
          logPrint: (o) => debugPrint('[api] $o'),
        ),
      );
    }
    return ApiClient._(mainDio, tokens);
  }

  final Dio _dio;
  final TokenStore _tokens;

  Dio get raw => _dio;

  Future<ApiResult<T>> get<T>(
    String path, {
    Map<String, dynamic>? query,
    required T Function(dynamic data) decode,
    CancelToken? cancelToken,
  }) =>
      _send(
          () => _dio.get<dynamic>(path,
              queryParameters: _clean(query), cancelToken: cancelToken),
          decode);

  Future<ApiResult<T>> post<T>(
    String path, {
    Object? body,
    Map<String, dynamic>? query,
    required T Function(dynamic data) decode,
    CancelToken? cancelToken,
  }) =>
      _send(
          () => _dio.post<dynamic>(path,
              data: body,
              queryParameters: _clean(query),
              cancelToken: cancelToken),
          decode);

  Future<ApiResult<T>> patch<T>(
    String path, {
    Object? body,
    required T Function(dynamic data) decode,
  }) =>
      _send(() => _dio.patch<dynamic>(path, data: body), decode);

  Future<ApiResult<T>> put<T>(
    String path, {
    Object? body,
    required T Function(dynamic data) decode,
  }) =>
      _send(() => _dio.put<dynamic>(path, data: body), decode);

  /// Multipart upload (voice transcription, attachments). [fields] are
  /// plain form fields; the file part is sent as [fileField].
  Future<ApiResult<T>> postMultipart<T>(
    String path, {
    required List<int> fileBytes,
    required String fileName,
    String fileField = 'file',
    Map<String, dynamic> fields = const {},
    required T Function(dynamic data) decode,
  }) =>
      _send(
        () => _dio.post<dynamic>(
          path,
          data: FormData.fromMap({
            ...fields,
            fileField: MultipartFile.fromBytes(fileBytes, filename: fileName),
          }),
          options: Options(contentType: Headers.multipartFormDataContentType),
        ),
        decode,
      );

  /// Authenticated binary download (attachment files, data export).
  /// The bearer token rides along via [AuthInterceptor]; never use a
  /// bare public URL for owner data.
  Future<ApiResult<List<int>>> getBytes(String path,
          {Map<String, dynamic>? query}) =>
      _send(
        () => _dio.get<dynamic>(
          path,
          queryParameters: _clean(query),
          options: Options(responseType: ResponseType.bytes),
        ),
        (data) => data is List<int> ? data : <int>[],
      );

  Future<ApiResult<T>> delete<T>(
    String path, {
    Map<String, dynamic>? query,
    required T Function(dynamic data) decode,
  }) =>
      _send(() => _dio.delete<dynamic>(path, queryParameters: _clean(query)),
          decode);

  Future<ApiResult<T>> _send<T>(
    Future<Response<dynamic>> Function() request,
    T Function(dynamic data) decode,
  ) async {
    try {
      final res = await request();
      return ApiSuccess<T>(decode(res.data), statusCode: res.statusCode ?? 200);
    } on DioException catch (e) {
      return ApiFailure<T>(mapDioException(e));
    } catch (_) {
      return ApiFailure<T>(const UnknownError());
    }
  }

  /// Drops null query values so they never reach the wire as `"null"`.
  Map<String, dynamic>? _clean(Map<String, dynamic>? q) {
    if (q == null) return null;
    final out = <String, dynamic>{};
    q.forEach((k, v) {
      if (v != null) out[k] = v;
    });
    return out;
  }

  void resetForLogout() {
    _dio.close(force: true);
  }

  @visibleForTesting
  TokenStore get tokens => _tokens;
}

/// Maps every backend failure shape (API_INTEGRATION.md §2.1) to [AppError].
AppError mapDioException(DioException e) {
  final res = e.response;
  if (e.type == DioExceptionType.connectionTimeout ||
      e.type == DioExceptionType.sendTimeout ||
      e.type == DioExceptionType.receiveTimeout) {
    return const TimeoutError();
  }
  if (res == null) return const NetworkError();

  final status = res.statusCode ?? 0;
  final headerRequestId = res.headers.value('x-request-id');

  String? code;
  String? message;
  Map<String, dynamic>? details;
  String? requestId = headerRequestId;

  final data = res.data;
  if (data is Map) {
    final err = data['error'];
    if (err is Map) {
      code = err['code'] as String?;
      message = err['message'] as String?;
      requestId = (err['request_id'] as String?) ?? requestId;
      if (err['details'] is Map) {
        details = Map<String, dynamic>.from(err['details'] as Map);
      }
    } else if (err is String) {
      message = err;
    } else if (data['detail'] is String) {
      message = data['detail'] as String;
    }
  }

  if (status == 401) {
    return UnauthorizedError(
        expired: e.error is UnauthorizedError, requestId: requestId);
  }
  if (status == 403) {
    return ForbiddenError(reason: message, requestId: requestId);
  }
  if (status == 404) {
    return NotFoundError(requestId: requestId);
  }
  if (status == 429) {
    return RateLimitError(retryAfter: _retryAfter(res), requestId: requestId);
  }
  if (status >= 500) {
    return ServerError(requestId: requestId);
  }

  final fieldErrors = _fieldErrors(details);
  if (status == 400 || status == 422) {
    if (fieldErrors.isNotEmpty) {
      return ValidationError(
          fieldErrors: fieldErrors, details: details, requestId: requestId);
    }
    return BackendBusinessError(
      reason: message ?? 'The request was rejected.',
      code: code,
      requestId: requestId,
      details: details,
    );
  }
  if (status == 409) {
    if (message != null && code != null && code != 'CONFLICT') {
      return BackendBusinessError(
          reason: message, code: code, requestId: requestId, details: details);
    }
    return ConflictError(reason: message, code: code, requestId: requestId);
  }
  if (message != null) {
    return BackendBusinessError(
        reason: message, code: code, requestId: requestId, details: details);
  }
  return const UnknownError();
}

Map<String, List<String>> _fieldErrors(Map<String, dynamic>? details) {
  if (details == null) return const {};
  final out = <String, List<String>>{};
  details.forEach((key, value) {
    if (value is List) {
      out[key] = value.map((e) => e.toString()).toList();
    } else if (value is String) {
      out[key] = [value];
    } else if (value is Map) {
      out[key] = [value['message']?.toString() ?? value.toString()];
    }
  });
  return out;
}

Duration? _retryAfter(Response<dynamic>? res) {
  final raw = res?.headers.value('retry-after');
  if (raw == null) return null;
  final seconds = int.tryParse(raw);
  return seconds == null ? null : Duration(seconds: seconds);
}

@visibleForTesting
ApiClient testApiClient(Dio dio, TokenStore tokens) => ApiClient._(dio, tokens);
