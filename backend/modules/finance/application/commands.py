"""Finance application commands."""
from __future__ import annotations
from __future__ import annotations
from dataclasses import dataclass
from datetime import date, datetime
from decimal import Decimal
from typing import Optional
import uuid
from shared.application.commands import Command
from modules.finance.domain.enums import (
    AccountType,
    TransactionCategory,
    JournalEntryStatus,
    BudgetPeriod,
    ExchangeRateProvider,
    RecurringTransactionStatus,
)

def _coerce_enum(enum_cls, value):
    """Accept an enum member or its raw wire string (serializer/query param).

    Serializers (ChoiceField) and query params deliver raw strings while
    the services expect enum members (``.value``); without this every
    such call 500s with ``'str' object has no attribute 'value'``.
    Invalid values raise ValueError, which the API layer maps to 400.
    """
    if value is None or isinstance(value, enum_cls):
        return value
    return enum_cls(value)


@dataclass
class CreateAccountCommand(Command):
    owner_id: uuid.UUID
    name: str
    account_type: AccountType
    currency_code: str = "IRR"
    initial_balance: Decimal = Decimal("0")
    institution: str = ""
    account_number: str = ""
    description: str = ""
    functional_currency_code: str = "IRR"
    area_id: Optional[uuid.UUID] = None

    def __post_init__(self):
        self.account_type = _coerce_enum(AccountType, self.account_type)


@dataclass
class UpdateAccountCommand(Command):
    account_id: uuid.UUID
    owner_id: uuid.UUID
    name: Optional[str] = None
    account_type: Optional[AccountType] = None
    institution: Optional[str] = None
    account_number: Optional[str] = None
    description: Optional[str] = None
    is_active: Optional[bool] = None
    is_hidden: Optional[bool] = None
    sort_order: Optional[int] = None
    area_id: Optional[uuid.UUID] = None
    fields_set: frozenset = frozenset()

    def __post_init__(self):
        self.account_type = _coerce_enum(AccountType, self.account_type)


@dataclass
class DeleteAccountCommand(Command):
    account_id: uuid.UUID
    owner_id: uuid.UUID
    force: bool = False


@dataclass
class CreatePayeeCommand(Command):
    owner_id: uuid.UUID
    name: str = ""
    email: str = ""
    phone: str = ""
    address: str = ""
    notes: str = ""
    contact_id: Optional[uuid.UUID] = None


@dataclass
class UpdatePayeeCommand(Command):
    payee_id: uuid.UUID
    owner_id: uuid.UUID
    name: Optional[str] = None
    email: Optional[str] = None
    phone: Optional[str] = None
    address: Optional[str] = None
    notes: Optional[str] = None
    is_active: Optional[bool] = None
    contact_id: Optional[uuid.UUID] = None


@dataclass
class CreateCategoryCommand(Command):
    owner_id: uuid.UUID
    name: str
    category_type: TransactionCategory
    parent_id: Optional[uuid.UUID] = None
    color: str = "#6366f1"
    icon: str = ""
    is_active: bool = True
    sort_order: int = 0
    area_id: Optional[uuid.UUID] = None

    def __post_init__(self):
        self.category_type = _coerce_enum(TransactionCategory, self.category_type)


@dataclass
class UpdateCategoryCommand(Command):
    category_id: uuid.UUID
    owner_id: uuid.UUID
    name: Optional[str] = None
    category_type: Optional[TransactionCategory] = None
    parent_id: Optional[uuid.UUID] = None
    color: Optional[str] = None
    icon: Optional[str] = None
    is_active: Optional[bool] = None
    sort_order: Optional[int] = None
    area_id: Optional[uuid.UUID] = None
    fields_set: frozenset = frozenset()

    def __post_init__(self):
        self.category_type = _coerce_enum(TransactionCategory, self.category_type)


@dataclass
class CreateJournalEntryCommand(Command):
    owner_id: uuid.UUID
    date: date
    description: str
    entry_number: str = ""
    functional_currency_code: str = "IRR"
    lines: list = None  # List of dicts: {account_id, debit, credit, description}
    reference_id: Optional[uuid.UUID] = None
    reference_type: str = ""


@dataclass
class PostJournalEntryCommand(Command):
    entry_id: uuid.UUID
    owner_id: uuid.UUID


@dataclass
class ReverseJournalEntryCommand(Command):
    entry_id: uuid.UUID
    owner_id: uuid.UUID
    reason: str
    reversal_date: Optional[date] = None


@dataclass
class VoidJournalEntryCommand(Command):
    entry_id: uuid.UUID
    owner_id: uuid.UUID
    reason: str


@dataclass
class CreateTransactionCommand(Command):
    owner_id: uuid.UUID
    account_id: uuid.UUID
    amount: Decimal
    currency_code: str = "IRR"
    transaction_type: TransactionCategory = TransactionCategory.EXPENSE
    date: date = None
    category_id: Optional[uuid.UUID] = None
    payee_id: Optional[uuid.UUID] = None
    description: str = ""
    notes: str = ""
    reference_id: Optional[uuid.UUID] = None
    reference_type: str = ""
    # Link-backed relations: funds project/goal, involves contact.
    project_id: Optional[uuid.UUID] = None
    goal_id: Optional[uuid.UUID] = None
    contact_id: Optional[uuid.UUID] = None
    area_id: Optional[uuid.UUID] = None

    def __post_init__(self):
        self.transaction_type = _coerce_enum(TransactionCategory, self.transaction_type)
        if self.date is None:
            self.date = date.today()


@dataclass
class CreateIncomeCommand(Command):
    owner_id: uuid.UUID
    account_id: uuid.UUID
    amount: Decimal
    currency_code: str = "IRR"
    date: date = None
    category_id: Optional[uuid.UUID] = None
    payee_id: Optional[uuid.UUID] = None
    description: str = ""
    area_id: Optional[uuid.UUID] = None
    project_id: Optional[uuid.UUID] = None
    goal_id: Optional[uuid.UUID] = None
    contact_id: Optional[uuid.UUID] = None

    def __post_init__(self):
        if self.date is None:
            self.date = date.today()


@dataclass
class CreateExpenseCommand(Command):
    owner_id: uuid.UUID
    account_id: uuid.UUID
    amount: Decimal
    currency_code: str = "IRR"
    date: date = None
    category_id: Optional[uuid.UUID] = None
    payee_id: Optional[uuid.UUID] = None
    description: str = ""
    area_id: Optional[uuid.UUID] = None
    project_id: Optional[uuid.UUID] = None
    goal_id: Optional[uuid.UUID] = None
    contact_id: Optional[uuid.UUID] = None

    def __post_init__(self):
        if self.date is None:
            self.date = date.today()


@dataclass
class CreateTransferCommand(Command):
    owner_id: uuid.UUID
    from_account_id: uuid.UUID
    to_account_id: uuid.UUID
    amount: Decimal
    currency_code: str = "IRR"
    date: date = None
    description: str = ""
    fee: Decimal = Decimal("0")
    fee_currency_code: Optional[str] = None

    def __post_init__(self):
        if self.date is None:
            self.date = date.today()


@dataclass
class UpdateTransactionCommand(Command):
    transaction_id: uuid.UUID
    owner_id: uuid.UUID
    amount: Optional[Decimal] = None
    category_id: Optional[uuid.UUID] = None
    payee_id: Optional[uuid.UUID] = None
    description: Optional[str] = None
    notes: Optional[str] = None
    date: Optional[date] = None
    transaction_type: Optional[TransactionCategory] = None
    project_id: Optional[uuid.UUID] = None
    goal_id: Optional[uuid.UUID] = None
    contact_id: Optional[uuid.UUID] = None
    area_id: Optional[uuid.UUID] = None
    fields_set: frozenset = frozenset()

    def __post_init__(self):
        self.transaction_type = _coerce_enum(TransactionCategory, self.transaction_type)


@dataclass
class DeleteTransactionCommand(Command):
    transaction_id: uuid.UUID
    owner_id: uuid.UUID


@dataclass
class ReconcileTransactionCommand(Command):
    transaction_id: uuid.UUID
    owner_id: uuid.UUID


@dataclass
class UnreconcileTransactionCommand(Command):
    transaction_id: uuid.UUID
    owner_id: uuid.UUID


@dataclass
class CreateExchangeRateCommand(Command):
    owner_id: uuid.UUID
    from_currency_code: str
    to_currency_code: str
    rate: Decimal
    date: date = None
    provider: ExchangeRateProvider = ExchangeRateProvider.MANUAL

    def __post_init__(self):
        self.provider = _coerce_enum(ExchangeRateProvider, self.provider)
        if self.date is None:
            self.date = date.today()


@dataclass
class CreateBudgetCommand(Command):
    owner_id: uuid.UUID
    name: str
    amount: Decimal
    currency_code: str = "IRR"
    period: BudgetPeriod = BudgetPeriod.MONTHLY
    period_start: date = None
    period_end: date = None
    category_id: Optional[uuid.UUID] = None
    area_id: Optional[uuid.UUID] = None
    is_active: bool = True
    rollover: bool = False
    alert_threshold: Decimal = Decimal("0.80")
    description: str = ""
    goal_id: Optional[uuid.UUID] = None
    project_id: Optional[uuid.UUID] = None

    def __post_init__(self):
        self.period = _coerce_enum(BudgetPeriod, self.period)
        if self.period_start is None:
            self.period_start = date.today().replace(day=1)
        if self.period_end is None:
            # End of month
            from dateutil.relativedelta import relativedelta
            self.period_end = (self.period_start + relativedelta(months=1, days=-1))


@dataclass
class UpdateBudgetCommand(Command):
    budget_id: uuid.UUID
    owner_id: uuid.UUID
    name: Optional[str] = None
    amount: Optional[Decimal] = None
    period_start: Optional[date] = None
    period_end: Optional[date] = None
    is_active: Optional[bool] = None
    rollover: Optional[bool] = None
    alert_threshold: Optional[Decimal] = None
    description: Optional[str] = None
    currency_code: Optional[str] = None
    period: Optional[BudgetPeriod] = None
    category_id: Optional[uuid.UUID] = None
    area_id: Optional[uuid.UUID] = None
    goal_id: Optional[uuid.UUID] = None
    project_id: Optional[uuid.UUID] = None
    fields_set: frozenset = frozenset()

    def __post_init__(self):
        self.period = _coerce_enum(BudgetPeriod, self.period)


@dataclass
class CreateRecurringTransactionCommand(Command):
    owner_id: uuid.UUID
    name: str
    account_id: uuid.UUID
    amount: Decimal
    currency_code: str = "IRR"
    transaction_type: TransactionCategory = TransactionCategory.EXPENSE
    frequency: str = ""  # RRULE string
    next_date: date = None
    category_id: Optional[uuid.UUID] = None
    payee_id: Optional[uuid.UUID] = None
    end_date: Optional[date] = None
    description: str = ""
    status: RecurringTransactionStatus = RecurringTransactionStatus.ACTIVE
    project_id: Optional[uuid.UUID] = None
    goal_id: Optional[uuid.UUID] = None
    contact_id: Optional[uuid.UUID] = None

    def __post_init__(self):
        self.transaction_type = _coerce_enum(TransactionCategory, self.transaction_type)
        self.status = _coerce_enum(RecurringTransactionStatus, self.status)
        if self.next_date is None:
            self.next_date = date.today()


@dataclass
class UpdateRecurringTransactionCommand(Command):
    recurring_id: uuid.UUID
    owner_id: uuid.UUID
    name: Optional[str] = None
    amount: Optional[Decimal] = None
    frequency: Optional[str] = None
    next_date: Optional[date] = None
    end_date: Optional[date] = None
    status: Optional[RecurringTransactionStatus] = None
    description: Optional[str] = None
    account_id: Optional[uuid.UUID] = None
    category_id: Optional[uuid.UUID] = None
    payee_id: Optional[uuid.UUID] = None
    currency_code: Optional[str] = None
    transaction_type: Optional[TransactionCategory] = None
    project_id: Optional[uuid.UUID] = None
    goal_id: Optional[uuid.UUID] = None
    contact_id: Optional[uuid.UUID] = None

    def __post_init__(self):
        self.status = _coerce_enum(RecurringTransactionStatus, self.status)
        self.transaction_type = _coerce_enum(TransactionCategory, self.transaction_type)


@dataclass
class GenerateRecurringTransactionsCommand(Command):
    owner_id: uuid.UUID
    as_of: Optional[date] = None
    recurring_id: Optional[uuid.UUID] = None

    def __post_init__(self):
        if self.as_of is None:
            self.as_of = date.today()


@dataclass
class CreateReconciliationCommand(Command):
    owner_id: uuid.UUID
    account_id: uuid.UUID
    statement_date: date
    statement_balance: Decimal
    notes: str = ""


@dataclass
class CompleteReconciliationCommand(Command):
    reconciliation_id: uuid.UUID
    owner_id: uuid.UUID


@dataclass
class UpdateReconciliationCommand(Command):
    reconciliation_id: uuid.UUID
    owner_id: uuid.UUID
    calculated_balance: Optional[Decimal] = None
    notes: Optional[str] = None
    statement_date: Optional[date] = None
    statement_balance: Optional[Decimal] = None
    account_id: Optional[uuid.UUID] = None

@dataclass
class UpdateJournalEntryCommand(Command):
    entry_id: uuid.UUID
    owner_id: uuid.UUID
    date: Optional[date] = None
    description: Optional[str] = None
    functional_currency_code: Optional[str] = None
    reference_id: Optional[uuid.UUID] = None
    reference_type: Optional[str] = None


@dataclass
class UpdateExchangeRateCommand(Command):
    rate_id: uuid.UUID
    owner_id: uuid.UUID
    from_currency_code: Optional[str] = None
    to_currency_code: Optional[str] = None
    rate: Optional[Decimal] = None
    date: Optional[date] = None
    provider: Optional[ExchangeRateProvider] = None
    is_active: Optional[bool] = None

    def __post_init__(self):
        self.provider = _coerce_enum(ExchangeRateProvider, self.provider)
