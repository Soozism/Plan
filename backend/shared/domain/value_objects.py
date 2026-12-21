"""
Value objects for Personal OS.
"""
from __future__ import annotations
import re
from dataclasses import dataclass
from decimal import Decimal, ROUND_HALF_UP
from datetime import datetime, timezone as dt_timezone
from typing import Self
import pytz
from shared.domain.entities import ValueObject


@dataclass(frozen=True, slots=True)
class Currency(ValueObject):
    """Currency value object."""
    code: str
    name: str
    symbol: str
    decimal_places: int = 2
    is_active: bool = True

    def __post_init__(self):
        if not self.code or len(self.code) != 3:
            raise ValueError("Currency code must be 3 characters")
        object.__setattr__(self, "code", self.code.upper())

    def format_amount(self, amount: Decimal) -> str:
        """Format amount with currency symbol."""
        quantized = amount.quantize(Decimal("0.01"))
        return f"{self.symbol}{quantized:,.{self.decimal_places}f}"

    @classmethod
    def USD(cls) -> Self:
        return cls(code="USD", name="US Dollar", symbol="$", decimal_places=2)

    @classmethod
    def EUR(cls) -> Self:
        return cls(code="EUR", name="Euro", symbol="€", decimal_places=2)

    @classmethod
    def IRR(cls) -> Self:
        return cls(code="IRR", name="Iranian Rial", symbol="﷼", decimal_places=0)

    @classmethod
    def GBP(cls) -> Self:
        return cls(code="GBP", name="British Pound", symbol="£", decimal_places=2)

    @classmethod
    def AED(cls) -> Self:
        return cls(code="AED", name="UAE Dirham", symbol="د.إ", decimal_places=2)


@dataclass(frozen=True, slots=True)
class Money(ValueObject):
    """Money value object with currency."""
    amount: Decimal
    currency: Currency

    def __post_init__(self):
        if not isinstance(self.amount, Decimal):
            object.__setattr__(self, "amount", Decimal(str(self.amount)))
        # Quantize to currency decimal places
        quantized = self.amount.quantize(
            Decimal("0.01") if self.currency.decimal_places >= 2 else Decimal("1"),
            rounding=ROUND_HALF_UP
        )
        object.__setattr__(self, "amount", quantized)

    def __add__(self, other: Money) -> Money:
        if not isinstance(other, Money):
            return NotImplemented
        if self.currency.code != other.currency.code:
            raise ValueError("Cannot add money with different currencies")
        return Money(amount=self.amount + other.amount, currency=self.currency)

    def __sub__(self, other: Money) -> Money:
        if not isinstance(other, Money):
            return NotImplemented
        if self.currency.code != other.currency.code:
            raise ValueError("Cannot subtract money with different currencies")
        return Money(amount=self.amount - other.amount, currency=self.currency)

    def __mul__(self, multiplier: Decimal | int | float) -> Money:
        return Money(amount=self.amount * Decimal(str(multiplier)), currency=self.currency)

    def __truediv__(self, divisor: Decimal | int | float) -> Money:
        return Money(amount=self.amount / Decimal(str(divisor)), currency=self.currency)

    def __lt__(self, other: Money) -> bool:
        if not isinstance(other, Money):
            return NotImplemented
        if self.currency.code != other.currency.code:
            raise ValueError("Cannot compare money with different currencies")
        return self.amount < other.amount

    def __le__(self, other: Money) -> bool:
        return self < other or self == other

    def __gt__(self, other: Money) -> bool:
        if not isinstance(other, Money):
            return NotImplemented
        if self.currency.code != other.currency.code:
            raise ValueError("Cannot compare money with different currencies")
        return self.amount > other.amount

    def __ge__(self, other: Money) -> bool:
        return self > other or self == other

    def is_zero(self) -> bool:
        return self.amount == 0

    def is_positive(self) -> bool:
        return self.amount > 0

    def is_negative(self) -> bool:
        return self.amount < 0

    def abs(self) -> Money:
        return Money(amount=abs(self.amount), currency=self.currency)

    def negate(self) -> Money:
        return Money(amount=-self.amount, currency=self.currency)

    def convert(self, target_currency: Currency, exchange_rate: Decimal) -> Money:
        """Convert to another currency using exchange rate."""
        if self.currency.code == target_currency.code:
            return self
        converted_amount = (self.amount * exchange_rate).quantize(
            Decimal("0.01") if target_currency.decimal_places >= 2 else Decimal("1"),
            rounding=ROUND_HALF_UP
        )
        return Money(amount=converted_amount, currency=target_currency)

    def __str__(self) -> str:
        return self.currency.format_amount(self.amount)

    def __repr__(self) -> str:
        return f"Money(amount={self.amount}, currency={self.currency.code})"


@dataclass(frozen=True, slots=True)
class Timezone(ValueObject):
    """Timezone value object using IANA identifiers."""
    name: str

    def __post_init__(self):
        if self.name not in pytz.all_timezones:
            raise ValueError(f"Invalid timezone: {self.name}")
        object.__setattr__(self, "name", self.name)

    @property
    def tzinfo(self) -> dt_timezone:
        return pytz.timezone(self.name)

    def localize(self, dt: datetime) -> datetime:
        """Localize naive datetime to this timezone."""
        return self.tzinfo.localize(dt)

    def normalize(self, dt: datetime) -> datetime:
        """Normalize aware datetime to this timezone."""
        if dt.tzinfo is None:
            return self.localize(dt)
        return dt.astimezone(self.tzinfo)

    def get_date_range(self, date) -> tuple[datetime, datetime]:
        """Get UTC datetime range for a date in this timezone."""
        start = self.localize(datetime.combine(date, datetime.min.time()))
        end = self.localize(datetime.combine(date, datetime.max.time()))
        return start.astimezone(dt_timezone.utc), end.astimezone(dt_timezone.utc)

    @classmethod
    def UTC(cls) -> Self:
        return cls(name="UTC")

    def __str__(self) -> str:
        return self.name


@dataclass(frozen=True, slots=True)
class Email(ValueObject):
    """Email value object with validation."""
    value: str

    _EMAIL_REGEX = re.compile(r"^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$")

    def __post_init__(self):
        value = self.value.strip().lower()
        if not self._EMAIL_REGEX.match(value):
            raise ValueError(f"Invalid email: {value}")
        object.__setattr__(self, "value", value)

    def __str__(self) -> str:
        return self.value


@dataclass(frozen=True, slots=True)
class PhoneNumber(ValueObject):
    """Phone number value object."""
    value: str
    country_code: str = "US"

    def __post_init__(self):
        # Basic normalization - strip non-digits except +
        cleaned = re.sub(r"[^\d+]", "", self.value)
        if not cleaned.startswith("+"):
            cleaned = f"+{cleaned}"
        object.__setattr__(self, "value", cleaned)

    def __str__(self) -> str:
        return self.value
