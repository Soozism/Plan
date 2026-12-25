"""Finance application DTOs."""
from __future__ import annotations
from datetime import date, datetime
from decimal import Decimal
from typing import Optional, List
import uuid
from shared.domain.value_objects import Currency, Money
from shared.application.dto import BaseDTO, PaginatedResponse
from modules.finance.domain.enums import (
    AccountType,
    TransactionCategory,
    JournalEntryStatus,
    BudgetPeriod,
    ExchangeRateProvider,
    RecurringTransactionStatus,
    ReconciliationStatus,
)
from pydantic import ConfigDict


class AccountDTO(BaseDTO):
    model_config = ConfigDict(from_attributes=True, use_enum_values=False)

    id: uuid.UUID
    owner_id: uuid.UUID
    name: str
    account_type: AccountType
    currency_code: str
    current_balance: Decimal
    functional_currency_code: str
    functional_balance: Decimal
    institution: str
    account_number: str
    description: str
    is_active: bool
    is_hidden: bool
    sort_order: int
    area_id: Optional[uuid.UUID] = None
    area_name: Optional[str] = None
    area_color: Optional[str] = None
    last_synced: Optional[datetime]
    created_at: datetime
    updated_at: datetime

    @property
    def balance(self) -> Money:
        currency = Currency(code=self.currency_code, name="", symbol="")
        return Money(amount=self.current_balance, currency=currency)

    @property
    def functional_balance_money(self) -> Money:
        currency = Currency(code=self.functional_currency_code, name="", symbol="")
        return Money(amount=self.functional_balance, currency=currency)


class AccountListResponse(PaginatedResponse[AccountDTO]):
    pass


class PayeeDTO(BaseDTO):
    model_config = ConfigDict(from_attributes=True, use_enum_values=False)

    id: uuid.UUID
    owner_id: uuid.UUID
    name: str
    email: str
    phone: str
    address: str
    notes: str
    is_active: bool
    contact_id: Optional[uuid.UUID] = None
    created_at: datetime
    updated_at: datetime


class PayeeListResponse(PaginatedResponse[PayeeDTO]):
    pass


class CategoryDTO(BaseDTO):
    model_config = ConfigDict(from_attributes=True, use_enum_values=False)

    id: uuid.UUID
    owner_id: uuid.UUID
    name: str
    category_type: TransactionCategory
    parent_id: Optional[uuid.UUID]
    color: str
    icon: str
    is_active: bool
    sort_order: int
    area_id: Optional[uuid.UUID] = None
    area_name: Optional[str] = None
    area_color: Optional[str] = None
    created_at: datetime
    updated_at: datetime
    children: List["CategoryDTO"] = []

    @property
    def full_path(self) -> str:
        return self.name


CategoryDTO.model_rebuild()


class CategoryListResponse(PaginatedResponse[CategoryDTO]):
    pass


class JournalEntryLineDTO(BaseDTO):
    model_config = ConfigDict(from_attributes=True, use_enum_values=False)

    id: uuid.UUID
    account_id: uuid.UUID
    account_name: str
    debit: Decimal
    credit: Decimal
    description: str


class JournalEntryDTO(BaseDTO):
    model_config = ConfigDict(from_attributes=True, use_enum_values=False)

    id: uuid.UUID
    owner_id: uuid.UUID
    entry_number: str
    date: date
    description: str
    status: JournalEntryStatus
    functional_currency_code: str
    reference_id: Optional[uuid.UUID]
    reference_type: str
    posted_at: Optional[datetime]
    reversed_at: Optional[datetime]
    reversal_reason: str
    lines: List[JournalEntryLineDTO] = []
    created_at: datetime
    updated_at: datetime

    @property
    def total_debits(self) -> Decimal:
        return sum(line.debit for line in self.lines)

    @property
    def total_credits(self) -> Decimal:
        return sum(line.credit for line in self.lines)

    @property
    def is_balanced(self) -> bool:
        return self.total_debits == self.total_credits


class JournalEntryListResponse(PaginatedResponse[JournalEntryDTO]):
    pass


class TransactionDTO(BaseDTO):
    model_config = ConfigDict(from_attributes=True, use_enum_values=False)

    id: uuid.UUID
    owner_id: uuid.UUID
    account_id: uuid.UUID
    account_name: str
    category_id: Optional[uuid.UUID]
    category_name: Optional[str]
    payee_id: Optional[uuid.UUID]
    payee_name: Optional[str]
    amount: Decimal
    currency_code: str
    transaction_type: TransactionCategory
    date: date
    description: str
    notes: str
    reference_id: Optional[uuid.UUID]
    reference_type: str
    journal_entry_id: Optional[uuid.UUID]
    is_reconciled: bool
    reconciled_at: Optional[datetime]
    paired_transaction_id: Optional[uuid.UUID]
    project_id: Optional[uuid.UUID] = None
    goal_id: Optional[uuid.UUID] = None
    contact_id: Optional[uuid.UUID] = None
    area_id: Optional[uuid.UUID] = None
    area_name: Optional[str] = None
    area_color: Optional[str] = None
    recurring_template_id: Optional[uuid.UUID] = None
    payee_contact_id: Optional[uuid.UUID] = None
    created_at: datetime
    updated_at: datetime

    @property
    def money(self) -> Money:
        currency = Currency(code=self.currency_code, name="", symbol="")
        return Money(amount=self.amount, currency=currency)


class TransactionListResponse(PaginatedResponse[TransactionDTO]):
    pass


class TransactionSummaryDTO(BaseDTO):
    model_config = ConfigDict(from_attributes=True, use_enum_values=False)

    total_income: Decimal
    total_expenses: Decimal
    net_amount: Decimal
    transaction_count: int
    period_start: date
    period_end: date
    currency_code: str

    @property
    def income_money(self) -> Money:
        currency = Currency(code=self.currency_code, name="", symbol="")
        return Money(amount=self.total_income, currency=currency)

    @property
    def expenses_money(self) -> Money:
        currency = Currency(code=self.currency_code, name="", symbol="")
        return Money(amount=self.total_expenses, currency=currency)

    @property
    def net_money(self) -> Money:
        currency = Currency(code=self.currency_code, name="", symbol="")
        return Money(amount=self.net_amount, currency=currency)

    @property
    def is_surplus(self) -> bool:
        return self.net_amount > 0


class ExchangeRateDTO(BaseDTO):
    model_config = ConfigDict(from_attributes=True, use_enum_values=False)

    id: uuid.UUID
    owner_id: uuid.UUID
    from_currency_code: str
    to_currency_code: str
    rate: Decimal
    provider: ExchangeRateProvider
    date: date
    is_active: bool
    created_at: datetime
    updated_at: datetime


class ExchangeRateListResponse(PaginatedResponse[ExchangeRateDTO]):
    pass


class BudgetDTO(BaseDTO):
    model_config = ConfigDict(from_attributes=True, use_enum_values=False)

    id: uuid.UUID
    owner_id: uuid.UUID
    name: str
    category_id: Optional[uuid.UUID]
    category_name: Optional[str]
    area_id: Optional[uuid.UUID] = None
    area_name: Optional[str] = None
    area_color: Optional[str] = None
    amount: Decimal
    currency_code: str
    period: BudgetPeriod
    period_start: date
    period_end: date
    is_active: bool
    rollover: bool
    alert_threshold: Decimal
    description: str
    goal_id: Optional[uuid.UUID] = None
    project_id: Optional[uuid.UUID] = None
    spent: Optional[Decimal] = None
    remaining: Optional[Decimal] = None
    percent_used: Optional[float] = None
    funding_status: str = ""
    alert: bool = False
    created_at: datetime
    updated_at: datetime

    @property
    def money(self) -> Money:
        currency = Currency(code=self.currency_code, name="", symbol="")
        return Money(amount=self.amount, currency=currency)


class BudgetListResponse(PaginatedResponse[BudgetDTO]):
    pass


class BudgetPerformanceDTO(BaseDTO):
    model_config = ConfigDict(from_attributes=True, use_enum_values=False)

    budget: BudgetDTO
    spent: Decimal
    remaining: Decimal
    percentage_used: Decimal
    is_over_budget: bool
    is_near_limit: bool
    transactions: List[TransactionDTO] = []

    @property
    def spent_money(self) -> Money:
        currency = Currency(code=self.budget.currency_code, name="", symbol="")
        return Money(amount=self.spent, currency=currency)

    @property
    def remaining_money(self) -> Money:
        currency = Currency(code=self.budget.currency_code, name="", symbol="")
        return Money(amount=self.remaining, currency=currency)


class RecurringTransactionDTO(BaseDTO):
    model_config = ConfigDict(from_attributes=True, use_enum_values=False)

    id: uuid.UUID
    owner_id: uuid.UUID
    name: str
    account_id: uuid.UUID
    account_name: str
    category_id: Optional[uuid.UUID]
    payee_id: Optional[uuid.UUID]
    amount: Decimal
    currency_code: str
    transaction_type: TransactionCategory
    frequency: str
    next_date: date
    end_date: Optional[date]
    description: str
    status: RecurringTransactionStatus
    last_generated: Optional[date]
    last_error: str
    project_id: Optional[uuid.UUID] = None
    goal_id: Optional[uuid.UUID] = None
    contact_id: Optional[uuid.UUID] = None
    created_at: datetime
    updated_at: datetime


class RecurringTransactionListResponse(PaginatedResponse[RecurringTransactionDTO]):
    pass


class ReconciliationDTO(BaseDTO):
    model_config = ConfigDict(from_attributes=True, use_enum_values=False)

    id: uuid.UUID
    owner_id: uuid.UUID
    account_id: uuid.UUID
    account_name: str
    statement_date: date
    statement_balance: Decimal
    calculated_balance: Decimal
    difference: Decimal
    status: ReconciliationStatus
    reconciled_at: Optional[datetime]
    notes: str
    created_at: datetime
    updated_at: datetime

    @property
    def is_balanced(self) -> bool:
        return self.difference == 0


class ReconciliationListResponse(PaginatedResponse[ReconciliationDTO]):
    pass


class NetWorthDTO(BaseDTO):
    model_config = ConfigDict(from_attributes=True, use_enum_values=False)

    owner_id: uuid.UUID
    total_assets: Decimal
    total_liabilities: Decimal
    net_worth: Decimal
    functional_currency: str
    as_of: date
    accounts: List[AccountDTO] = []

    @property
    def net_worth_money(self) -> Money:
        currency = Currency(code=self.functional_currency, name="", symbol="")
        return Money(amount=self.net_worth, currency=currency)


class CashFlowPointDTO(BaseDTO):
    model_config = ConfigDict(from_attributes=True, use_enum_values=False)

    period: str
    income: Decimal
    expenses: Decimal
    net: Decimal
    currency_code: str


class CashFlowDTO(BaseDTO):
    model_config = ConfigDict(from_attributes=True, use_enum_values=False)

    owner_id: uuid.UUID
    start_date: date
    end_date: date
    group_by: str
    points: List[CashFlowPointDTO] = []
    total_income: Decimal = Decimal("0")
    total_expenses: Decimal = Decimal("0")
    net_cash_flow: Decimal = Decimal("0")
    currency_code: str = "IRR"


class CategorySpendingDTO(BaseDTO):
    model_config = ConfigDict(from_attributes=True, use_enum_values=False)

    category_id: uuid.UUID
    category_name: str
    category_type: TransactionCategory
    amount: Decimal
    currency_code: str
    transaction_count: int
    percentage: Decimal

    @property
    def money(self) -> Money:
        currency = Currency(code=self.currency_code, name="", symbol="")
        return Money(amount=self.amount, currency=currency)


class SpendingByCategoryDTO(BaseDTO):
    model_config = ConfigDict(from_attributes=True, use_enum_values=False)

    owner_id: uuid.UUID
    start_date: date
    end_date: date
    items: List[CategorySpendingDTO] = []
    total: Decimal = Decimal("0")
    currency_code: str = "IRR"