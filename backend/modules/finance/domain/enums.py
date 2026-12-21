"""Finance domain enums."""
from __future__ import annotations
from enum import Enum


class AccountType(Enum):
    """Financial account types."""

    CHECKING = "checking"
    SAVINGS = "savings"
    CREDIT_CARD = "credit_card"
    INVESTMENT = "investment"
    LOAN = "loan"
    CASH = "cash"
    CRYPTO = "crypto"
    OTHER = "other"

    @property
    def label(self) -> str:
        labels = {
            "checking": "Checking",
            "savings": "Savings",
            "credit_card": "Credit Card",
            "investment": "Investment",
            "loan": "Loan",
            "cash": "Cash",
            "crypto": "Cryptocurrency",
            "other": "Other",
        }
        return labels.get(self.value, self.value.title())

    @classmethod
    def choices(cls):
        return [(e.value, e.label) for e in cls]

    @classmethod
    def values(cls):
        return [e.value for e in cls]


class TransactionType(Enum):
    """Transaction types for double-entry accounting."""

    DEBIT = "debit"
    CREDIT = "credit"

    @property
    def label(self) -> str:
        return self.value.title()

    @classmethod
    def choices(cls):
        return [(e.value, e.label) for e in cls]


class JournalEntryStatus(Enum):
    """Journal entry status."""

    DRAFT = "draft"
    POSTED = "posted"
    REVERSED = "reversed"
    VOIDED = "voided"

    @property
    def label(self) -> str:
        return self.value.title()

    @classmethod
    def choices(cls):
        return [(e.value, e.label) for e in cls]


class TransactionCategory(Enum):
    """Transaction categories."""

    INCOME = "income"
    EXPENSE = "expense"
    TRANSFER = "transfer"

    @property
    def label(self) -> str:
        return self.value.title()

    @classmethod
    def choices(cls):
        return [(e.value, e.label) for e in cls]


class BudgetPeriod(Enum):
    """Budget period types."""

    WEEKLY = "weekly"
    MONTHLY = "monthly"
    QUARTERLY = "quarterly"
    YEARLY = "yearly"
    CUSTOM = "custom"

    @property
    def label(self) -> str:
        return self.value.title()

    @classmethod
    def choices(cls):
        return [(e.value, e.label) for e in cls]


class ExchangeRateProvider(Enum):
    """Exchange rate provider."""

    MANUAL = "manual"
    FIXER = "fixer"
    EXCHANGERATE_API = "exchangerate_api"
    OPEN_EXCHANGE_RATES = "open_exchange_rates"
    CUSTOM = "custom"

    @property
    def label(self) -> str:
        labels = {
            "manual": "Manual",
            "fixer": "Fixer.io",
            "exchangerate_api": "ExchangeRate-API",
            "open_exchange_rates": "Open Exchange Rates",
            "custom": "Custom",
        }
        return labels.get(self.value, self.value.title())

    @classmethod
    def choices(cls):
        return [(e.value, e.label) for e in cls]


class RecurringTransactionStatus(Enum):
    """Recurring transaction status."""

    ACTIVE = "active"
    PAUSED = "paused"
    COMPLETED = "completed"
    CANCELLED = "cancelled"

    @property
    def label(self) -> str:
        return self.value.title()

    @classmethod
    def choices(cls):
        return [(e.value, e.label) for e in cls]


class ReconciliationStatus(Enum):
    """Reconciliation status."""

    UNRECONCILED = "unreconciled"
    RECONCILED = "reconciled"
    PARTIAL = "partial"

    @property
    def label(self) -> str:
        return self.value.title()

    @classmethod
    def choices(cls):
        return [(e.value, e.label) for e in cls]