"""Finance domain entities."""
from __future__ import annotations
from dataclasses import dataclass, field
from datetime import date, datetime
from decimal import Decimal
from typing import Self
from uuid import UUID, uuid4
from shared.domain.entities import Entity, AggregateRoot
from shared.domain.value_objects import Currency, Money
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
from modules.finance.domain.value_objects import ExchangeRate, AccountBalance, JournalLine, BudgetAmount


@dataclass
class FinancialAccount(Entity):
    """Financial account entity."""

    owner_id: UUID
    name: str
    account_type: AccountType
    currency: Currency
    current_balance: Decimal = Decimal("0")
    institution: str = ""
    account_number: str = ""
    description: str = ""
    is_active: bool = True
    is_hidden: bool = False
    sort_order: int = 0

    def __post_init__(self):
        if not isinstance(self.current_balance, Decimal):
            self.current_balance = Decimal(str(self.current_balance))

    @classmethod
    def create(
        cls,
        owner_id: UUID,
        name: str,
        account_type: AccountType,
        currency: Currency,
        initial_balance: Decimal = Decimal("0"),
        institution: str = "",
        account_number: str = "",
        description: str = "",
    ) -> Self:
        return cls(
            id=uuid4(),
            owner_id=owner_id,
            name=name,
            account_type=account_type,
            currency=currency,
            current_balance=initial_balance,
            institution=institution,
            account_number=account_number,
            description=description,
        )

    def update_balance(self, amount: Decimal) -> None:
        """Update account balance."""
        self.current_balance += amount

    def get_balance(self) -> Money:
        return Money(amount=self.current_balance, currency=self.currency)

    def can_delete(self) -> bool:
        """Check if account can be deleted (zero balance)."""
        return self.current_balance == 0

    def __str__(self) -> str:
        return f"{self.name} ({self.currency.code})"


@dataclass
class Payee(Entity):
    """Payee/Counterparty entity."""

    owner_id: UUID
    name: str
    email: str = ""
    phone: str = ""
    address: str = ""
    notes: str = ""
    is_active: bool = True

    @classmethod
    def create(cls, owner_id: UUID, name: str, **kwargs) -> Self:
        return cls(id=uuid4(), owner_id=owner_id, name=name, **kwargs)

    def __str__(self) -> str:
        return self.name


@dataclass
class Category(Entity):
    """Financial category entity."""

    owner_id: UUID
    name: str
    category_type: TransactionCategory
    parent_id: UUID | None = None
    color: str = "#6366f1"
    icon: str = ""
    is_active: bool = True
    sort_order: int = 0

    @classmethod
    def create(cls, owner_id: UUID, name: str, category_type: TransactionCategory, **kwargs) -> Self:
        return cls(id=uuid4(), owner_id=owner_id, name=name, category_type=category_type, **kwargs)

    def __str__(self) -> str:
        return f"{self.name} ({self.category_type.value})"


@dataclass
class JournalEntry(AggregateRoot):
    """Journal entry for double-entry accounting."""

    owner_id: UUID
    entry_number: str
    date: date
    description: str
    status: JournalEntryStatus = JournalEntryStatus.DRAFT
    functional_currency: Currency = field(default_factory=Currency.IRR)
    lines: list[JournalLine] = field(default_factory=list)
    reference_id: UUID | None = None
    reference_type: str = ""
    posted_at: datetime | None = None
    reversed_at: datetime | None = None
    reversal_reason: str = ""

    def __post_init__(self):
        # Validate lines balance
        self._validate_balance()

    def _validate_balance(self) -> None:
        total_debits = sum(line.debit for line in self.lines)
        total_credits = sum(line.credit for line in self.lines)
        if total_debits != total_credits:
            raise ValueError(
                f"Journal entry must balance: debits={total_debits}, credits={total_credits}"
            )

    @classmethod
    def create(
        cls,
        owner_id: UUID,
        entry_number: str,
        date: date,
        description: str,
        functional_currency: Currency,
        lines: list[JournalLine],
        reference_id: UUID | None = None,
        reference_type: str = "",
    ) -> Self:
        entry = cls(
            id=uuid4(),
            owner_id=owner_id,
            entry_number=entry_number,
            date=date,
            description=description,
            functional_currency=functional_currency,
            lines=lines,
            reference_id=reference_id,
            reference_type=reference_type,
        )
        return entry

    def post(self) -> None:
        """Post the journal entry."""
        if self.status != JournalEntryStatus.DRAFT:
            raise ValueError(f"Cannot post entry with status {self.status}")
        self._validate_balance()
        self.status = JournalEntryStatus.POSTED
        self.posted_at = datetime.utcnow()
        self._record_event("journal_entry_posted", {"entry_number": self.entry_number})

    def reverse(self, reason: str, reversal_date: date | None = None) -> Self:
        """Create a reversal entry."""
        if self.status != JournalEntryStatus.POSTED:
            raise ValueError(f"Cannot reverse entry with status {self.status}")

        reversed_lines = [
            JournalLine(
                account_id=line.account_id,
                debit=line.credit,
                credit=line.debit,
                description=f"Reversal: {line.description}",
            )
            for line in self.lines
        ]

        reversal = JournalEntry.create(
            owner_id=self.owner_id,
            entry_number=f"{self.entry_number}-R",
            date=reversal_date or date.today(),
            description=f"Reversal of {self.entry_number}: {reason}",
            functional_currency=self.functional_currency,
            lines=reversed_lines,
            reference_id=self.id,
            reference_type="reversal",
        )
        reversal.post()

        self.status = JournalEntryStatus.REVERSED
        self.reversed_at = datetime.utcnow()
        self.reversal_reason = reason
        self._record_event("journal_entry_reversed", {"entry_number": self.entry_number, "reason": reason})

        return reversal

    def void(self, reason: str) -> None:
        """Void the journal entry."""
        if self.status not in (JournalEntryStatus.DRAFT, JournalEntryStatus.POSTED):
            raise ValueError(f"Cannot void entry with status {self.status}")
        self.status = JournalEntryStatus.VOIDED
        self._record_event("journal_entry_voided", {"entry_number": self.entry_number, "reason": reason})

    @property
    def total_debits(self) -> Decimal:
        return sum(line.debit for line in self.lines)

    @property
    def total_credits(self) -> Decimal:
        return sum(line.credit for line in self.lines)

    @property
    def is_balanced(self) -> bool:
        return self.total_debits == self.total_credits

    def __str__(self) -> str:
        return f"JE-{self.entry_number}: {self.description}"


@dataclass
class Transaction(Entity):
    """Transaction entity (income, expense, transfer)."""

    owner_id: UUID
    account_id: UUID
    category_id: UUID | None
    payee_id: UUID | None
    amount: Decimal
    currency: Currency
    transaction_type: TransactionCategory
    date: date
    description: str = ""
    notes: str = ""
    reference_id: UUID | None = None
    reference_type: str = ""
    journal_entry_id: UUID | None = None
    is_reconciled: bool = False
    reconciled_at: datetime | None = None

    def __post_init__(self):
        if not isinstance(self.amount, Decimal):
            self.amount = Decimal(str(self.amount))

    @classmethod
    def create_income(
        cls,
        owner_id: UUID,
        account_id: UUID,
        amount: Decimal,
        currency: Currency,
        date: date,
        category_id: UUID | None = None,
        payee_id: UUID | None = None,
        description: str = "",
    ) -> Self:
        return cls(
            id=uuid4(),
            owner_id=owner_id,
            account_id=account_id,
            category_id=category_id,
            payee_id=payee_id,
            amount=amount,
            currency=currency,
            transaction_type=TransactionCategory.INCOME,
            date=date,
            description=description,
        )

    @classmethod
    def create_expense(
        cls,
        owner_id: UUID,
        account_id: UUID,
        amount: Decimal,
        currency: Currency,
        date: date,
        category_id: UUID | None = None,
        payee_id: UUID | None = None,
        description: str = "",
    ) -> Self:
        return cls(
            id=uuid4(),
            owner_id=owner_id,
            account_id=account_id,
            category_id=category_id,
            payee_id=payee_id,
            amount=amount,
            currency=currency,
            transaction_type=TransactionCategory.EXPENSE,
            date=date,
            description=description,
        )

    @classmethod
    def create_transfer(
        cls,
        owner_id: UUID,
        from_account_id: UUID,
        to_account_id: UUID,
        amount: Decimal,
        currency: Currency,
        date: date,
        description: str = "",
        fee: Decimal = Decimal("0"),
        fee_currency: Currency | None = None,
    ) -> tuple[Self, Self]:
        """Create a transfer (two transactions)."""
        from_txn = cls(
            id=uuid4(),
            owner_id=owner_id,
            account_id=from_account_id,
            amount=amount + fee,
            currency=currency,
            transaction_type=TransactionCategory.TRANSFER,
            date=date,
            description=description,
            reference_id=to_account_id,
            reference_type="transfer_out",
        )
        to_txn = cls(
            id=uuid4(),
            owner_id=owner_id,
            account_id=to_account_id,
            amount=amount,
            currency=currency,
            transaction_type=TransactionCategory.TRANSFER,
            date=date,
            description=description,
            reference_id=from_account_id,
            reference_type="transfer_in",
        )
        return from_txn, to_txn

    def to_money(self) -> Money:
        return Money(amount=self.amount, currency=self.currency)

    def reconcile(self) -> None:
        self.is_reconciled = True
        self.reconciled_at = datetime.utcnow()

    def unreconcile(self) -> None:
        self.is_reconciled = False
        self.reconciled_at = None


@dataclass
class ExchangeRateEntity(Entity):
    """Exchange rate entity for persistence."""

    from_currency: Currency
    to_currency: Currency
    rate: Decimal
    provider: ExchangeRateProvider = ExchangeRateProvider.MANUAL
    date: date = field(default_factory=date.today)
    is_active: bool = True

    def __post_init__(self):
        if not isinstance(self.rate, Decimal):
            self.rate = Decimal(str(self.rate))

    def to_value_object(self) -> ExchangeRate:
        return ExchangeRate(
            from_currency=self.from_currency,
            to_currency=self.to_currency,
            rate=self.rate,
            provider=self.provider.value,
            date=self.date,
        )


@dataclass
class Budget(Entity):
    """Budget entity."""

    owner_id: UUID
    name: str
    category_id: UUID | None
    amount: Decimal
    currency: Currency
    period: BudgetPeriod
    period_start: date
    period_end: date
    is_active: bool = True
    rollover: bool = False
    alert_threshold: Decimal = Decimal("0.8")  # Alert at 80%
    description: str = ""

    def __post_init__(self):
        if not isinstance(self.amount, Decimal):
            self.amount = Decimal(str(self.amount))
        if not isinstance(self.alert_threshold, Decimal):
            self.alert_threshold = Decimal(str(self.alert_threshold))

    @classmethod
    def create(
        cls,
        owner_id: UUID,
        name: str,
        amount: Decimal,
        currency: Currency,
        period: BudgetPeriod,
        period_start: date,
        period_end: date,
        category_id: UUID | None = None,
        **kwargs,
    ) -> Self:
        return cls(
            id=uuid4(),
            owner_id=owner_id,
            name=name,
            amount=amount,
            currency=currency,
            period=period,
            period_start=period_start,
            period_end=period_end,
            category_id=category_id,
            **kwargs,
        )

    def to_budget_amount(self) -> BudgetAmount:
        return BudgetAmount(
            amount=self.amount,
            currency=self.currency,
            period_start=self.period_start,
            period_end=self.period_end,
        )


@dataclass
class RecurringTransaction(Entity):
    """Recurring transaction template."""

    owner_id: UUID
    name: str
    account_id: UUID
    category_id: UUID | None
    payee_id: UUID | None
    amount: Decimal
    currency: Currency
    transaction_type: TransactionCategory
    frequency: str  # RRULE string
    next_date: date
    end_date: date | None = None
    description: str = ""
    status: RecurringTransactionStatus = RecurringTransactionStatus.ACTIVE
    last_generated: date | None = None

    def __post_init__(self):
        if not isinstance(self.amount, Decimal):
            self.amount = Decimal(str(self.amount))

    @classmethod
    def create(
        cls,
        owner_id: UUID,
        name: str,
        account_id: UUID,
        amount: Decimal,
        currency: Currency,
        transaction_type: TransactionCategory,
        frequency: str,
        next_date: date,
        category_id: UUID | None = None,
        payee_id: UUID | None = None,
        end_date: date | None = None,
        description: str = "",
    ) -> Self:
        return cls(
            id=uuid4(),
            owner_id=owner_id,
            name=name,
            account_id=account_id,
            category_id=category_id,
            payee_id=payee_id,
            amount=amount,
            currency=currency,
            transaction_type=transaction_type,
            frequency=frequency,
            next_date=next_date,
            end_date=end_date,
            description=description,
        )

    def generate_transaction(self, date: date) -> Transaction:
        """Generate a transaction from this template."""
        if self.transaction_type == TransactionCategory.INCOME:
            return Transaction.create_income(
                owner_id=self.owner_id,
                account_id=self.account_id,
                amount=self.amount,
                currency=self.currency,
                date=date,
                category_id=self.category_id,
                payee_id=self.payee_id,
                description=self.description,
            )
        elif self.transaction_type == TransactionCategory.EXPENSE:
            return Transaction.create_expense(
                owner_id=self.owner_id,
                account_id=self.account_id,
                amount=self.amount,
                currency=self.currency,
                date=date,
                category_id=self.category_id,
                payee_id=self.payee_id,
                description=self.description,
            )
        else:
            raise ValueError("Transfers not supported in recurring transactions")

    def advance(self, next_date: date) -> None:
        self.next_date = next_date
        self.last_generated = date.today()