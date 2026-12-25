"""
Domain exceptions for Personal OS.
"""


class DomainError(Exception):
    """Base domain exception."""
    code: str = "DOMAIN_ERROR"
    message: str = "A domain error occurred"
    http_status: int = 400

    def __init__(self, message: str | None = None, **kwargs):
        self.message = message or self.message
        self.details = kwargs
        super().__init__(self.message)

    def to_dict(self) -> dict:
        return {
            "code": self.code,
            "message": self.message,
            "details": self.details,
        }


class ValidationError(DomainError):
    """Validation error."""
    code = "VALIDATION_ERROR"
    message = "Validation failed"


class NotFoundError(DomainError):
    """Resource not found."""
    code = "NOT_FOUND"
    message = "Resource not found"
    http_status = 404


class ConflictError(DomainError):
    """Resource conflict."""
    code = "CONFLICT"
    message = "Resource conflict"
    http_status = 409


class PermissionError(DomainError):
    """Permission denied."""
    code = "PERMISSION_DENIED"
    message = "Permission denied"
    http_status = 403


class BusinessRuleError(DomainError):
    """Business rule violation."""
    code = "BUSINESS_RULE_VIOLATION"
    message = "Business rule violation"


class ConcurrencyError(DomainError):
    """Concurrency conflict (optimistic locking)."""
    code = "CONCURRENCY_ERROR"
    message = "Resource was modified by another process"
    http_status = 409


class AuthenticationError(DomainError):
    """Authentication failed."""
    code = "AUTHENTICATION_ERROR"
    message = "Authentication failed"
    http_status = 401


class AuthorizationError(DomainError):
    """Authorization failed."""
    code = "AUTHORIZATION_ERROR"
    message = "Authorization failed"
    http_status = 403


class IdempotencyError(DomainError):
    """Idempotency key conflict."""
    code = "IDEMPOTENCY_ERROR"
    message = "Duplicate request detected"
    http_status = 409


class FinancialError(DomainError):
    """Financial operation error."""
    code = "FINANCIAL_ERROR"
    message = "Financial operation failed"


class LedgerImbalanceError(FinancialError):
    """Journal entry does not balance."""
    code = "LEDGER_IMBALANCE"
    message = "Journal entry debits and credits do not balance"


class ImmutableLedgerError(FinancialError):
    """Attempt to modify posted ledger entry."""
    code = "IMMUTABLE_LEDGER"
    message = "Posted ledger entries cannot be modified"


class InsufficientFundsError(FinancialError):
    """Insufficient funds for transaction."""
    code = "INSUFFICIENT_FUNDS"
    message = "Insufficient funds"


class ExchangeRateError(FinancialError):
    """Exchange rate error."""
    code = "EXCHANGE_RATE_ERROR"
    message = "Exchange rate not available"


class AIPolicyError(DomainError):
    """AI policy violation."""
    code = "AI_POLICY_VIOLATION"
    message = "AI operation not permitted"


class ApprovalRequiredError(DomainError):
    """Approval required for operation."""
    code = "APPROVAL_REQUIRED"
    message = "This operation requires approval"


class ApprovalExpiredError(DomainError):
    """Approval has expired."""
    code = "APPROVAL_EXPIRED"
    message = "Approval has expired"


class ApprovalInvalidError(DomainError):
    """Approval is invalid (payload changed)."""
    code = "APPROVAL_INVALID"
    message = "Approval is no longer valid"


class RecurrenceError(DomainError):
    """Recurrence calculation error."""
    code = "RECURRENCE_ERROR"
    message = "Recurrence calculation failed"


class CircularDependencyError(DomainError):
    """Circular dependency detected."""
    code = "CIRCULAR_DEPENDENCY"
    message = "Circular dependency detected"


class InvalidTransitionError(DomainError):
    """Invalid state transition."""
    code = "INVALID_TRANSITION"
    message = "Invalid state transition"
