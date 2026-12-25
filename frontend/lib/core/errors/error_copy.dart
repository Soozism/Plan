import '../../../app/localization/generated/app_localizations.dart';
import 'app_error.dart';

/// Maps every [AppError] to a localized, human message. UI never shows raw
/// exception text; backend business messages are the only exception because
/// they are authored as user-facing copy by the domain layer.
String localizedErrorMessage(AppLocalizations l10n, AppError error) {
  return switch (error) {
    NetworkError() => l10n.errorNetworkUnavailable,
    TimeoutError() => l10n.errorTimeout,
    UnauthorizedError(:final expired) =>
      expired ? l10n.errorSessionExpired : l10n.errorUnauthorized,
    ForbiddenError() => l10n.errorForbidden,
    NotFoundError() => l10n.errorNotFound,
    ValidationError() => l10n.errorValidationFailed,
    ConflictError() => l10n.errorConflict,
    RateLimitError() => l10n.errorRateLimited,
    ServerError() => l10n.errorServer,
    BackendBusinessError(:final reason) => reason,
    BackendUnavailableError() => l10n.errorBackendUnavailable,
    UnknownError() => l10n.errorUnexpected,
  };
}

/// Short code shown next to the message for support ("Error code ...").
String errorCodeOf(AppError error) {
  return switch (error) {
    ValidationError() => 'VALIDATION_ERROR',
    BackendBusinessError(:final code) => code ?? 'BUSINESS_RULE',
    UnauthorizedError() => 'UNAUTHORIZED',
    ForbiddenError() => 'FORBIDDEN',
    NotFoundError() => 'NOT_FOUND',
    ConflictError() => 'CONFLICT',
    RateLimitError() => 'RATE_LIMITED',
    ServerError() => 'SERVER_ERROR',
    TimeoutError() => 'TIMEOUT',
    NetworkError() => 'NETWORK',
    BackendUnavailableError() => 'BACKEND_UNAVAILABLE',
    UnknownError() => 'UNKNOWN',
  };
}
