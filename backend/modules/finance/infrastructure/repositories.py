"""Finance infrastructure repositories."""
from __future__ import annotations
from decimal import Decimal
from datetime import date, datetime
from typing import Optional, List
import uuid
from django.db import models
from django.db.models import Sum, Q
from django.utils import timezone
from shared.database.repositories import BaseRepository
from modules.finance.infrastructure.models import (
    FinancialAccount,
    Payee,
    Category,
    JournalEntry,
    JournalEntryLine,
    Transaction,
    ExchangeRate,
    Budget,
    RecurringTransaction,
    Reconciliation,
)
from modules.finance.domain.enums import (
    TransactionCategory,
    JournalEntryStatus,
    RecurringTransactionStatus,
)


class FinancialAccountRepository(BaseRepository):
    """Financial account repository."""

    model = FinancialAccount

    def for_owner(self, owner, include_deleted: bool = False):
        qs = super().for_owner(owner, include_deleted)
        return qs.select_related("owner")

    def get_by_id(self, account_id: uuid.UUID, owner_id: uuid.UUID = None) -> Optional[FinancialAccount]:
        qs = self.model.objects.filter(is_deleted=False, id=account_id)
        if owner_id:
            qs = qs.filter(owner_id=owner_id)
        return qs.first()

    def get_active_for_owner(self, owner_id: uuid.UUID) -> List[FinancialAccount]:
        return list(self.for_owner(owner_id).filter(is_active=True, is_deleted=False))

    def get_by_currency(self, owner_id: uuid.UUID, currency_code: str) -> List[FinancialAccount]:
        return list(self.for_owner(owner_id).filter(currency_code=currency_code, is_active=True))

    def get_total_balance(self, owner_id: uuid.UUID, currency_code: str = None) -> Decimal:
        qs = self.for_owner(owner_id).filter(is_active=True, is_deleted=False)
        if currency_code:
            qs = qs.filter(currency_code=currency_code)
        result = qs.aggregate(total=Sum("current_balance"))
        return result["total"] or Decimal("0")


class PayeeRepository(BaseRepository):
    """Payee repository."""

    model = Payee

    def for_owner(self, owner, include_deleted: bool = False):
        qs = super().for_owner(owner, include_deleted)
        return qs

    def get_by_id(self, payee_id: uuid.UUID, owner_id: uuid.UUID = None) -> Optional[Payee]:
        qs = self.model.objects.filter(is_deleted=False, id=payee_id)
        if owner_id:
            qs = qs.filter(owner_id=owner_id)
        return qs.first()

    def search(self, owner_id: uuid.UUID, query: str) -> List[Payee]:
        return list(
            self.for_owner(owner_id).filter(
                Q(name__icontains=query) | Q(email__icontains=query),
                is_active=True,
            )[:20]
        )


class CategoryRepository(BaseRepository):
    """Category repository."""

    model = Category

    def for_owner(self, owner, include_deleted: bool = False):
        qs = super().for_owner(owner, include_deleted)
        return qs.select_related("parent")

    def get_by_id(self, category_id: uuid.UUID, owner_id: uuid.UUID = None) -> Optional[Category]:
        qs = self.model.objects.filter(is_deleted=False, id=category_id)
        if owner_id:
            qs = qs.filter(owner_id=owner_id)
        return qs.first()

    def get_root_categories(self, owner_id: uuid.UUID) -> List[Category]:
        return list(self.for_owner(owner_id).filter(parent__isnull=True, is_active=True))

    def get_by_type(self, owner_id: uuid.UUID, category_type: str) -> List[Category]:
        return list(self.for_owner(owner_id).filter(category_type=category_type, is_active=True))


class JournalEntryRepository(BaseRepository):
    """Journal entry repository."""

    model = JournalEntry

    def for_owner(self, owner, include_deleted: bool = False):
        qs = super().for_owner(owner, include_deleted)
        return qs.prefetch_related("lines__account")

    def get_by_id(self, entry_id: uuid.UUID, owner_id: uuid.UUID = None) -> Optional[JournalEntry]:
        qs = self.for_owner(owner_id).filter(id=entry_id)
        return qs.first()

    def get_by_number(self, entry_number: str, owner_id: uuid.UUID = None) -> Optional[JournalEntry]:
        qs = self.model.objects.filter(entry_number=entry_number)
        if owner_id:
            qs = qs.filter(owner_id=owner_id)
        return qs.first()

    def get_posted_for_period(
        self, owner_id: uuid.UUID, start_date: date, end_date: date
    ) -> List[JournalEntry]:
        return list(
            self.for_owner(owner_id).filter(
                status=JournalEntryStatus.POSTED.value,
                date__gte=start_date,
                date__lte=end_date,
            )
        )

    def get_draft_entries(self, owner_id: uuid.UUID) -> List[JournalEntry]:
        return list(
            self.for_owner(owner_id).filter(status=JournalEntryStatus.DRAFT.value)
        )

    def get_unposted_entries(self, owner_id: uuid.UUID) -> List[JournalEntry]:
        return list(
            self.for_owner(owner_id).filter(status__in=[JournalEntryStatus.DRAFT.value])
        )


class JournalEntryLineRepository(BaseRepository):
    """Journal entry line repository."""

    model = JournalEntryLine

    def for_owner(self, owner, include_deleted: bool = False):
        qs = super().for_owner(owner, include_deleted)
        return qs.select_related("account", "journal_entry")

    def get_for_entry(self, entry_id: uuid.UUID) -> List[JournalEntryLine]:
        return list(self.model.objects.filter(journal_entry_id=entry_id, is_deleted=False).select_related("account"))

    def get_account_balance(
        self, owner_id: uuid.UUID, account_id: uuid.UUID, as_of: date = None
    ) -> Decimal:
        qs = self.for_owner(owner_id).filter(account_id=account_id, journal_entry__status=JournalEntryStatus.POSTED.value)
        if as_of:
            qs = qs.filter(journal_entry__date__lte=as_of)
        debits = qs.aggregate(total=Sum("debit"))["total"] or Decimal("0")
        credits = qs.aggregate(total=Sum("credit"))["total"] or Decimal("0")
        return debits - credits


class TransactionRepository(BaseRepository):
    """Transaction repository."""

    model = Transaction

    def for_owner(self, owner, include_deleted: bool = False):
        qs = super().for_owner(owner, include_deleted)
        return qs.select_related("account", "category", "payee", "journal_entry")

    def get_by_id(self, txn_id: uuid.UUID, owner_id: uuid.UUID = None) -> Optional[Transaction]:
        qs = self.model.objects.filter(is_deleted=False, id=txn_id)
        if owner_id:
            qs = qs.filter(owner_id=owner_id)
        return qs.first()

    def get_for_account(self, account_id: uuid.UUID, owner_id: uuid.UUID = None) -> List[Transaction]:
        qs = self.model.objects.filter(account_id=account_id)
        if owner_id:
            qs = qs.filter(owner_id=owner_id)
        return list(qs.order_by("-date", "-created_at"))

    def get_for_period(
        self,
        owner_id: uuid.UUID,
        start_date: date,
        end_date: date,
        category_id: uuid.UUID = None,
        transaction_type: str = None,
    ) -> List[Transaction]:
        qs = self.for_owner(owner_id).filter(date__gte=start_date, date__lte=end_date)
        if category_id:
            qs = qs.filter(category_id=category_id)
        if transaction_type:
            qs = qs.filter(transaction_type=getattr(transaction_type, "value", transaction_type))
        return list(qs.order_by("-date", "-created_at"))

    def get_unreconciled(self, owner_id: uuid.UUID, account_id: uuid.UUID = None) -> List[Transaction]:
        qs = self.for_owner(owner_id).filter(is_reconciled=False)
        if account_id:
            qs = qs.filter(account_id=account_id)
        return list(qs.order_by("date"))

    def get_totals_for_period(
        self, owner_id: uuid.UUID, start_date: date, end_date: date,
        account_id: uuid.UUID = None, category_id: uuid.UUID = None,
    ) -> dict:
        qs = self.for_owner(owner_id).filter(date__gte=start_date, date__lte=end_date)
        if account_id:
            qs = qs.filter(account_id=account_id)
        if category_id:
            qs = qs.filter(category_id=category_id)
        income = qs.filter(transaction_type=TransactionCategory.INCOME.value).aggregate(total=Sum("amount"))["total"] or Decimal("0")
        expenses = qs.filter(transaction_type=TransactionCategory.EXPENSE.value).aggregate(total=Sum("amount"))["total"] or Decimal("0")
        transfers = qs.filter(transaction_type=TransactionCategory.TRANSFER.value).aggregate(total=Sum("amount"))["total"] or Decimal("0")
        return {
            "income": income,
            "expenses": expenses,
            "transfers": transfers,
            "net": income - expenses,
        }


class ExchangeRateRepository(BaseRepository):
    """Exchange rate repository."""

    model = ExchangeRate

    def for_owner(self, owner, include_deleted: bool = False):
        qs = super().for_owner(owner, include_deleted)
        return qs

    def get_by_id(self, rate_id: uuid.UUID, owner_id: uuid.UUID = None) -> Optional[ExchangeRate]:
        qs = self.model.objects.filter(is_deleted=False, id=rate_id)
        if owner_id:
            qs = qs.filter(owner_id=owner_id)
        return qs.first()

    def get_latest_rate(
        self, owner_id: uuid.UUID, from_currency: str, to_currency: str
    ) -> Optional[ExchangeRate]:
        return (
            self.for_owner(owner_id)
            .filter(from_currency_code=from_currency.upper(), to_currency_code=to_currency.upper(), is_active=True)
            .order_by("-date")
            .first()
        )

    def get_rate_for_date(
        self, owner_id: uuid.UUID, from_currency: str, to_currency: str, rate_date: date
    ) -> Optional[ExchangeRate]:
        return (
            self.for_owner(owner_id)
            .filter(from_currency_code=from_currency.upper(), to_currency_code=to_currency.upper(), date=rate_date, is_active=True)
            .first()
        )

    def get_or_create_inverse(
        self, owner_id: uuid.UUID, from_currency: str, to_currency: str, rate: Decimal, date: date
    ) -> ExchangeRate:
        inverse_rate = (Decimal("1") / rate).quantize(Decimal("0.000001"))
        return self.model.objects.update_or_create(
            owner_id=owner_id,
            from_currency_code=to_currency,
            to_currency_code=from_currency,
            date=date,
            defaults={
                "rate": inverse_rate,
                "provider": "manual",
                "is_active": True,
            },
        )[0]


class BudgetRepository(BaseRepository):
    """Budget repository."""

    model = Budget

    def for_owner(self, owner, include_deleted: bool = False):
        qs = super().for_owner(owner, include_deleted)
        return qs.select_related("category")

    def get_by_id(self, budget_id: uuid.UUID, owner_id: uuid.UUID = None) -> Optional[Budget]:
        qs = self.model.objects.filter(is_deleted=False, id=budget_id)
        if owner_id:
            qs = qs.filter(owner_id=owner_id)
        return qs.first()

    def get_active_for_period(self, owner_id: uuid.UUID, period_start: date, period_end: date) -> List[Budget]:
        return list(
            self.for_owner(owner_id).filter(
                is_active=True,
                period_start__lte=period_end,
                period_end__gte=period_start,
            )
        )

    def get_for_category(self, owner_id: uuid.UUID, category_id: uuid.UUID) -> List[Budget]:
        return list(self.for_owner(owner_id).filter(category_id=category_id, is_active=True))


class RecurringTransactionRepository(BaseRepository):
    """Recurring transaction repository."""

    model = RecurringTransaction

    def for_owner(self, owner, include_deleted: bool = False):
        qs = super().for_owner(owner, include_deleted)
        return qs.select_related("account", "category", "payee")

    def get_by_id(self, recurring_id: uuid.UUID, owner_id: uuid.UUID = None) -> Optional[RecurringTransaction]:
        qs = self.model.objects.filter(is_deleted=False, id=recurring_id)
        if owner_id:
            qs = qs.filter(owner_id=owner_id)
        return qs.first()

    def get_due(self, owner_id: uuid.UUID, as_of: date = None) -> List[RecurringTransaction]:
        if as_of is None:
            as_of = date.today()
        return list(
            self.for_owner(owner_id).filter(
                status=RecurringTransactionStatus.ACTIVE.value,
                next_date__lte=as_of,
            )
        )


class ReconciliationRepository(BaseRepository):
    """Reconciliation repository."""

    model = Reconciliation

    def for_owner(self, owner, include_deleted: bool = False):
        qs = super().for_owner(owner, include_deleted)
        return qs.select_related("account")

    def get_by_id(self, reconciliation_id: uuid.UUID, owner_id: uuid.UUID = None) -> Optional[Reconciliation]:
        qs = self.model.objects.filter(is_deleted=False, id=reconciliation_id)
        if owner_id:
            qs = qs.filter(owner_id=owner_id)
        return qs.first()

    def get_latest_for_account(self, account_id: uuid.UUID, owner_id: uuid.UUID = None) -> Optional[Reconciliation]:
        qs = self.model.objects.filter(account_id=account_id)
        if owner_id:
            qs = qs.filter(owner_id=owner_id)
        return qs.order_by("-statement_date").first()