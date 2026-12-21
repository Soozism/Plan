"""Finance application queries."""
from __future__ import annotations
from __future__ import annotations
from dataclasses import dataclass
from datetime import date
from decimal import Decimal
from typing import Optional, List
import uuid
from shared.application.queries import Query
from modules.finance.domain.enums import (
    AccountType,
    TransactionCategory,
    JournalEntryStatus,
    BudgetPeriod,
    RecurringTransactionStatus,
    ReconciliationStatus,
)


@dataclass
class GetAccountQuery(Query):
    account_id: uuid.UUID
    owner_id: uuid.UUID


@dataclass
class ListAccountsQuery(Query):
    owner_id: uuid.UUID
    account_type: Optional[AccountType] = None
    currency_code: Optional[str] = None
    is_active: Optional[bool] = True
    include_hidden: bool = False
    include_deleted: bool = False


@dataclass
class GetAccountBalanceQuery(Query):
    account_id: uuid.UUID
    owner_id: uuid.UUID
    as_of: Optional[date] = None


@dataclass
class GetPayeeQuery(Query):
    payee_id: uuid.UUID
    owner_id: uuid.UUID


@dataclass
class ListPayeesQuery(Query):
    owner_id: uuid.UUID
    search: Optional[str] = None
    is_active: Optional[bool] = True


@dataclass
class GetCategoryQuery(Query):
    category_id: uuid.UUID
    owner_id: uuid.UUID


@dataclass
class ListCategoriesQuery(Query):
    owner_id: uuid.UUID
    category_type: Optional[TransactionCategory] = None
    parent_id: Optional[uuid.UUID] = None
    is_active: Optional[bool] = True
    include_children: bool = False


@dataclass
class GetJournalEntryQuery(Query):
    entry_id: uuid.UUID
    owner_id: uuid.UUID


@dataclass
class ListJournalEntriesQuery(Query):
    owner_id: uuid.UUID
    status: Optional[JournalEntryStatus] = None
    start_date: Optional[date] = None
    end_date: Optional[date] = None
    reference_id: Optional[uuid.UUID] = None
    reference_type: Optional[str] = None


@dataclass
class GetTransactionQuery(Query):
    transaction_id: uuid.UUID
    owner_id: uuid.UUID


@dataclass
class ListTransactionsQuery(Query):
    owner_id: uuid.UUID
    account_id: Optional[uuid.UUID] = None
    category_id: Optional[uuid.UUID] = None
    payee_id: Optional[uuid.UUID] = None
    transaction_type: Optional[TransactionCategory] = None
    start_date: Optional[date] = None
    end_date: Optional[date] = None
    is_reconciled: Optional[bool] = None
    min_amount: Optional[Decimal] = None
    max_amount: Optional[Decimal] = None


@dataclass
class GetTransactionSummaryQuery(Query):
    owner_id: uuid.UUID
    start_date: date
    end_date: date
    account_id: Optional[uuid.UUID] = None
    category_id: Optional[uuid.UUID] = None


@dataclass
class GetExchangeRateQuery(Query):
    owner_id: uuid.UUID
    from_currency_code: str
    to_currency_code: str
    date: Optional[date] = None


@dataclass
class ListExchangeRatesQuery(Query):
    owner_id: uuid.UUID
    from_currency_code: Optional[str] = None
    to_currency_code: Optional[str] = None
    start_date: Optional[date] = None
    end_date: Optional[date] = None


@dataclass
class GetBudgetQuery(Query):
    budget_id: uuid.UUID
    owner_id: uuid.UUID


@dataclass
class ListBudgetsQuery(Query):
    owner_id: uuid.UUID
    category_id: Optional[uuid.UUID] = None
    period: Optional[BudgetPeriod] = None
    period_start: Optional[date] = None
    period_end: Optional[date] = None
    is_active: Optional[bool] = True


@dataclass
class GetBudgetPerformanceQuery(Query):
    budget_id: uuid.UUID
    owner_id: uuid.UUID
    include_transactions: bool = False


@dataclass
class GetRecurringTransactionQuery(Query):
    recurring_id: uuid.UUID
    owner_id: uuid.UUID


@dataclass
class ListRecurringTransactionsQuery(Query):
    owner_id: uuid.UUID
    status: Optional[RecurringTransactionStatus] = None
    account_id: Optional[uuid.UUID] = None
    is_due: Optional[bool] = None
    as_of: Optional[date] = None


@dataclass
class GetReconciliationQuery(Query):
    reconciliation_id: uuid.UUID
    owner_id: uuid.UUID


@dataclass
class ListReconciliationsQuery(Query):
    owner_id: uuid.UUID
    account_id: Optional[uuid.UUID] = None
    status: Optional[ReconciliationStatus] = None
    start_date: Optional[date] = None
    end_date: Optional[date] = None


@dataclass
class GetNetWorthQuery(Query):
    owner_id: uuid.UUID
    as_of: Optional[date] = None
    functional_currency: str = "USD"


@dataclass
class GetCashFlowQuery(Query):
    owner_id: uuid.UUID
    start_date: date
    end_date: date
    group_by: str = "month"  # day, week, month, quarter, year


@dataclass
class GetSpendingByCategoryQuery(Query):
    owner_id: uuid.UUID
    start_date: date
    end_date: date
    category_type: Optional[TransactionCategory] = TransactionCategory.EXPENSE