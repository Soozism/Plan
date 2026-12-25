/// Structured frontend error model. Everything the UI shows comes from here,
/// never from a raw exception or a Dio response.
sealed class AppError {
  const AppError({this.code, this.requestId, this.details});

  final String? code;
  final String? requestId;
  final Map<String, dynamic>? details;

  String get userMessageKey;
}

final class NetworkError extends AppError {
  const NetworkError({super.requestId});
  @override
  String get userMessageKey => 'networkUnavailable';
}

final class TimeoutError extends AppError {
  const TimeoutError({super.requestId});
  @override
  String get userMessageKey => 'timeout';
}

final class UnauthorizedError extends AppError {
  const UnauthorizedError({this.expired = false, super.requestId});
  final bool expired;
  @override
  String get userMessageKey => expired ? 'sessionExpired' : 'unauthorized';
}

final class ForbiddenError extends AppError {
  const ForbiddenError({this.reason, super.requestId});
  final String? reason;
  @override
  String get userMessageKey => 'forbidden';
}

final class NotFoundError extends AppError {
  const NotFoundError({this.resource, super.requestId});
  final String? resource;
  @override
  String get userMessageKey => 'notFound';
}

final class ValidationError extends AppError {
  const ValidationError(
      {required this.fieldErrors, super.details, super.requestId})
      : super(code: 'VALIDATION_ERROR');
  final Map<String, List<String>> fieldErrors;

  List<String> get allMessages =>
      fieldErrors.values.expand((e) => e).toList(growable: false);

  @override
  String get userMessageKey => 'validationFailed';
}

final class ConflictError extends AppError {
  const ConflictError({this.reason, super.code, super.requestId});
  final String? reason;
  @override
  String get userMessageKey => 'conflict';
}

final class RateLimitError extends AppError {
  const RateLimitError({this.retryAfter, super.requestId});
  final Duration? retryAfter;
  @override
  String get userMessageKey => 'rateLimited';
}

final class ServerError extends AppError {
  const ServerError({super.requestId});
  @override
  String get userMessageKey => 'serverError';
}

/// A domain/business rule rejection from the backend (e.g. INSUFFICIENT_FUNDS,
/// IMMUTABLE_LEDGER). `reason` is the backend's human message.
final class BackendBusinessError extends AppError {
  const BackendBusinessError(
      {required this.reason, super.code, super.requestId, super.details});
  final String reason;
  @override
  String get userMessageKey => 'businessRule';
}

/// The endpoint is not implemented by the backend yet (module is a stub).
final class BackendUnavailableError extends AppError {
  const BackendUnavailableError({this.capability, super.requestId});
  final String? capability;
  @override
  String get userMessageKey => 'backendUnavailable';
}

final class UnknownError extends AppError {
  const UnknownError();
  @override
  String get userMessageKey => 'unexpected';
}

/// Field-level errors for forms; empty map when not a validation error.
extension AppErrorFields on AppError {
  Map<String, List<String>> get fieldErrors => this is ValidationError
      ? (this as ValidationError).fieldErrors
      : const {};
}
