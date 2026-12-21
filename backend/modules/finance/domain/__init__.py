"""Finance domain package."""

from modules.finance.domain.enums import (
    AccountType,
    TransactionType,
    JournalEntryStatus,
    TransactionCategory,
    BudgetPeriod,
    ExchangeRateProvider,
    RecurringTransactionStatus,
    ReconciliationStatus,
)

from modules.finance.domain.value_objects import (
    ExchangeRate,
    AccountBalance,
    JournalLine,
    BudgetAmount,
    TransactionSummary,
)

from modules.finance.domain.entities import (
    FinancialAccount,
    Payee,
    Category,
    JournalEntry,
    Transaction,
    ExchangeRateEntity,
    Budget,
    RecurringTransaction,
)

from modules.finance.domain.exceptions import (
    AccountNotFoundError,
    InsufficientFundsError,
    JournalEntryImbalanceError,
    ImmutableLedgerError,
    ExchangeRateError,
    ExchangeRateNotFoundError,
    BudgetExceededError,
    ReconciliationError,
    AccountNotEmptyError,
    CurrencyMismatchError,
    RecurringTransactionError,
    TransferError,
)

__all__ = [
    # Enums
    "AccountType",
    "TransactionType",
    "JournalEntryStatus",
    "TransactionCategory",
    "BudgetPeriod",
    "ExchangeRateProvider",
    "RecurringTransactionStatus",
    "ReconciliationStatus",
    # Value Objects
    "ExchangeRate",
    "AccountBalance",
    "JournalLine",
    "BudgetAmount",
    "TransactionSummary",
    # Entities
    "FinancialAccount",
    "Payee",
    "Category",
    "JournalEntry",
    "Transaction",
    "ExchangeRateEntity",
    "Budget",
    "RecurringTransaction",
    # Exceptions
    "AccountNotFoundError",
    "InsufficientFundsError",
    "JournalEntryImbalanceError",
    "ImmutableLedgerError",
    "ExchangeRateError",
    "ExchangeRateNotFoundError",
    "BudgetExceededError",
    "ReconciliationError",
    "AccountNotEmptyError",
    "CurrencyMismatchError",
    "RecurringTransactionError",
    "TransferError",
]