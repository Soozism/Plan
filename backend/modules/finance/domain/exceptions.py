"""Finance domain exceptions."""
from __future__ import annotations
from shared.domain.exceptions import (
    ValidationError,
    NotFoundError,
    ConflictError,
    BusinessRuleError,
    FinancialError,
)


class AccountNotFoundError(NotFoundError):
    """Financial account not found."""

    def __init__(self, account_id: str | None = None):
        message = f"Account not found{f': {account_id}' if account_id else ''}"
        super().__init__(message)
        self.account_id = account_id


class InsufficientFundsError(FinancialError):
    """Insufficient funds for transaction."""

    def __init__(self, account_id: str, available: str, required: str):
        message = f"Insufficient funds in account {account_id}: available {available}, required {required}"
        super().__init__(message)
        self.account_id = account_id
        self.available = available
        self.required = required


class JournalEntryImbalanceError(FinancialError):
    """Journal entry debits and credits don't balance."""

    def __init__(self, debits: str, credits: str):
        message = f"Journal entry imbalance: debits={debits}, credits={credits}"
        super().__init__(message)
        self.debits = debits
        self.credits = credits


class ImmutableLedgerError(FinancialError):
    """Attempt to modify posted financial record."""

    def __init__(self, operation: str, record_type: str, record_id: str):
        message = f"Cannot {operation} {record_type} {record_id}: financial records are immutable"
        super().__init__(message)
        self.operation = operation
        self.record_type = record_type
        self.record_id = record_id


class ExchangeRateError(FinancialError):
    """Exchange rate related error."""

    def __init__(self, message: str, from_currency: str = "", to_currency: str = ""):
        super().__init__(message)
        self.from_currency = from_currency
        self.to_currency = to_currency


class ExchangeRateNotFoundError(ExchangeRateError):
    """Exchange rate not found for currency pair."""

    def __init__(self, from_currency: str, to_currency: str, date: str | None = None):
        msg = f"Exchange rate not found: {from_currency} -> {to_currency}"
        if date:
            msg += f" for date {date}"
        super().__init__(msg, from_currency, to_currency)


class BudgetExceededError(BusinessRuleError):
    """Budget limit exceeded."""

    def __init__(self, budget_id: str, spent: str, limit: str):
        message = f"Budget {budget_id} exceeded: spent {spent} of {limit}"
        super().__init__(message)
        self.budget_id = budget_id
        self.spent = spent
        self.limit = limit


class ReconciliationError(FinancialError):
    """Reconciliation related error."""

    def __init__(self, message: str, transaction_id: str | None = None):
        super().__init__(message)
        self.transaction_id = transaction_id


class AccountNotEmptyError(BusinessRuleError):
    """Account has non-zero balance."""

    def __init__(self, account_id: str, balance: str):
        message = f"Account {account_id} has balance {balance}, must be zero to delete"
        super().__init__(message)
        self.account_id = account_id
        self.balance = balance


class CurrencyMismatchError(FinancialError):
    """Currency mismatch in operation."""

    def __init__(self, expected: str, actual: str, operation: str):
        message = f"Currency mismatch in {operation}: expected {expected}, got {actual}"
        super().__init__(message)
        self.expected = expected
        self.actual = actual
        self.operation = operation


class RecurringTransactionError(BusinessRuleError):
    """Recurring transaction error."""

    def __init__(self, message: str, recurring_id: str | None = None):
        super().__init__(message)
        self.recurring_id = recurring_id


class TransferError(FinancialError):
    """Transfer operation error."""

    def __init__(self, message: str, from_account: str = "", to_account: str = ""):
        super().__init__(message)
        self.from_account = from_account
        self.to_account = to_account