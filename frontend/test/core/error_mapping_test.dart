import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:personal_os/core/api/api_client.dart';
import 'package:personal_os/core/errors/app_error.dart';

DioException _httpError(int status, dynamic body, {Map<String, dynamic>? headers}) {
  final options = RequestOptions(path: '/x');
  return DioException.badResponse(
    statusCode: status,
    requestOptions: options,
    response: Response<dynamic>(
      requestOptions: options,
      statusCode: status,
      data: body,
      headers: Headers.fromMap({
        if (headers != null) ...headers,
      }),
    ),
  );
}

void main() {
  group('mapDioException', () {
    test('timeouts and missing responses', () {
      expect(
        mapDioException(DioException(
          requestOptions: RequestOptions(path: '/x'),
          type: DioExceptionType.receiveTimeout,
        )),
        isA<TimeoutError>(),
      );
      expect(
        mapDioException(DioException(
          requestOptions: RequestOptions(path: '/x'),
          type: DioExceptionType.connectionError,
        )),
        isA<NetworkError>(),
      );
    });

    test('shape A envelope parses code, message, request id and field errors', () {
      final error = mapDioException(_httpError(400, {
        'error': {
          'code': 'VALIDATION_ERROR',
          'message': 'Request validation failed',
          'details': {
            'email': ['Enter a valid email.'],
          },
          'request_id': 'req-123',
        },
      }));
      expect(error, isA<ValidationError>());
      final validation = error as ValidationError;
      expect(validation.fieldErrors['email'], ['Enter a valid email.']);
      expect(validation.requestId, 'req-123');
    });

    test('shape B bare string is a business rule error on 400', () {
      final error = mapDioException(_httpError(400, {
        'error': 'start and end query parameters are required',
      }));
      expect(error, isA<BackendBusinessError>());
      expect((error as BackendBusinessError).reason, contains('start and end'));
    });

    test('shape C detail string is honoured', () {
      final error = mapDioException(_httpError(403, {'detail': 'Not allowed.'}));
      expect(error, isA<ForbiddenError>());
      expect((error as ForbiddenError).reason, 'Not allowed.');
    });

    test('status mapping', () {
      expect(mapDioException(_httpError(401, {})), isA<UnauthorizedError>());
      expect(mapDioException(_httpError(404, {})), isA<NotFoundError>());
      expect(mapDioException(_httpError(500, {})), isA<ServerError>());
      expect(mapDioException(_httpError(503, {})), isA<ServerError>());
    });

    test('429 carries retry-after', () {
      final error = mapDioException(
        _httpError(429, {}, headers: {
          'retry-after': ['30'],
        }),
      );
      expect(error, isA<RateLimitError>());
      expect((error as RateLimitError).retryAfter, const Duration(seconds: 30));
    });

    test('conflict with a domain code becomes a business error', () {
      final plain = mapDioException(_httpError(409, {}));
      expect(plain, isA<ConflictError>());

      final domain = mapDioException(_httpError(409, {
        'error': {
          'code': 'INSUFFICIENT_FUNDS',
          'message': 'Account has insufficient funds.',
        },
      }));
      expect(domain, isA<BackendBusinessError>());
      expect((domain as BackendBusinessError).code, 'INSUFFICIENT_FUNDS');
    });

    test('header request id is used when body has none', () {
      final error = mapDioException(
        _httpError(500, {}, headers: {
          'x-request-id': ['hdr-9'],
        }),
      );
      expect(error.requestId, 'hdr-9');
    });
  });
}
