"""
Money utilities for Personal OS.
"""
from decimal import Decimal, ROUND_HALF_UP
from shared.domain.value_objects import Money, Currency


def quantize_money(amount: Decimal, currency: Currency) -> Decimal:
    """Quantize amount to currency decimal places."""
    if currency.decimal_places == 0:
        quantizer = Decimal("1")
    else:
        quantizer = Decimal("0.1") ** currency.decimal_places
    return amount.quantize(quantizer, rounding=ROUND_HALF_UP)


def convert_currency(amount: Decimal, from_currency: Currency, to_currency: Currency, rate: Decimal) -> Decimal:
    """Convert amount between currencies."""
    if from_currency.code == to_currency.code:
        return quantize_money(amount, to_currency)
    converted = amount * rate
    return quantize_money(converted, to_currency)


def calculate_exchange_rate(from_amount: Decimal, to_amount: Decimal) -> Decimal:
    """Calculate exchange rate from amounts."""
    if from_amount == 0:
        raise ValueError("Cannot calculate rate with zero from_amount")
    return (to_amount / from_amount).quantize(Decimal("0.000001"), rounding=ROUND_HALF_UP)


def sum_money(money_list: list[Money]) -> Money:
    """Sum a list of Money objects (must be same currency)."""
    if not money_list:
        raise ValueError("Cannot sum empty list")
    currency = money_list[0].currency
    total = sum((m.amount for m in money_list), Decimal("0"))
    return Money(amount=total, currency=currency)


def validate_journal_balance(lines: list[dict]) -> bool:
    """Validate that journal lines balance in functional currency."""
    total_debit = sum(
        Decimal(str(line["functional_debit"])) for line in lines
    )
    total_credit = sum(
        Decimal(str(line["functional_credit"])) for line in lines
    )
    return total_debit == total_credit
