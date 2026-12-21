"""Finance domain value objects."""
from __future__ import annotations
from dataclasses import dataclass
from decimal import Decimal, ROUND_HALF_UP
from datetime import date, datetime
from typing import Self
from shared.domain.value_objects import Currency, Money
from shared.domain.entities import ValueObject
from modules.finance.domain.enums import AccountType, TransactionType, JournalEntryStatus


@dataclass(frozen=True, slots=True)
class ExchangeRate(ValueObject):
    """Exchange rate value object."""

    from_currency: Currency
    to_currency: Currency
    rate: Decimal
    provider: str = "manual"
    date: date = None

    def __post_init__(self):
        if self.date is None:
            object.__setattr__(self, "date", date.today())
        if not isinstance(self.rate, Decimal):
            object.__setattr__(self, "rate", Decimal(str(self.rate)))
        # Quantize to 6 decimal places for precision
        quantized = self.rate.quantize(Decimal("0.000001"), rounding=ROUND_HALF_UP)
        object.__setattr__(self, "rate", quantized)

    def convert(self, amount: Decimal) -> Decimal:
        """Convert amount using this exchange rate."""
        return (amount * self.rate).quantize(Decimal("0.01"), rounding=ROUND_HALF_UP)

    def inverse(self) -> ExchangeRate:
        """Get the inverse exchange rate."""
        if self.rate == 0:
            raise ValueError("Cannot invert zero exchange rate")
        inverse_rate = (Decimal("1") / self.rate).quantize(Decimal("0.000001"), rounding=ROUND_HALF_UP)
        return ExchangeRate(
            from_currency=self.to_currency,
            to_currency=self.from_currency,
            rate=inverse_rate,
            provider=self.provider,
            date=self.date,
        )

    def __str__(self) -> str:
        return f"1 {self.from_currency.code} = {self.rate} {self.to_currency.code}"


@dataclass(frozen=True, slots=True)
class AccountBalance(ValueObject):
    """Account balance with currency."""

    amount: Decimal
    currency: Currency
    as_of: datetime

    def __post_init__(self):
        if not isinstance(self.amount, Decimal):
            object.__setattr__(self, "amount", Decimal(str(self.amount)))

    def to_money(self) -> Money:
        return Money(amount=self.amount, currency=self.currency)

    def __str__(self) -> str:
        return self.to_money().__str__()


@dataclass(frozen=True, slots=True)
class JournalLine(ValueObject):
    """Journal entry line item."""

    account_id: str  # UUID as string
    debit: Decimal = Decimal("0")
    credit: Decimal = Decimal("0")
    description: str = ""

    def __post_init__(self):
        if not isinstance(self.debit, Decimal):
            object.__setattr__(self, "debit", Decimal(str(self.debit)))
        if not isinstance(self.credit, Decimal):
            object.__setattr__(self, "credit", Decimal(str(self.credit)))

    @property
    def is_debit(self) -> bool:
        return self.debit > 0

    @property
    def is_credit(self) -> bool:
        return self.credit > 0

    @property
    def net_amount(self) -> Decimal:
        return self.debit - self.credit

    def __str__(self) -> str:
        if self.is_debit:
            return f"Debit {self.debit} to {self.account_id}"
        return f"Credit {self.credit} to {self.account_id}"


@dataclass(frozen=True, slots=True)
class BudgetAmount(ValueObject):
    """Budget amount with period."""

    amount: Decimal
    currency: Currency
    period_start: date
    period_end: date

    def __post_init__(self):
        if not isinstance(self.amount, Decimal):
            object.__setattr__(self, "amount", Decimal(str(self.amount)))

    def to_money(self) -> Money:
        return Money(amount=self.amount, currency=self.currency)


@dataclass(frozen=True, slots=True)
class TransactionSummary(ValueObject):
    """Summary of transactions for reporting."""

    total_income: Money
    total_expenses: Money
    net_amount: Money
    transaction_count: int
    period_start: date
    period_end: date

    @property
    def is_surplus(self) -> bool:
        return self.net_amount.amount > 0

    @property
    def is_deficit(self) -> bool:
        return self.net_amount.amount < 0