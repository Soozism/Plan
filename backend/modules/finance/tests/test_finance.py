"""Tests for finance module."""
import pytest
from datetime import date, timedelta
from decimal import Decimal
from django.utils import timezone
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
    AccountType,
    TransactionCategory,
    JournalEntryStatus,
    BudgetPeriod,
    ExchangeRateProvider,
    RecurringTransactionStatus,
    ReconciliationStatus,
)
from modules.finance.application.services import (
    AccountService,
    PayeeService,
    CategoryService,
    JournalEntryService,
    TransactionService,
    ExchangeRateService,
    BudgetService,
    RecurringTransactionService,
    ReconciliationService,
    ReportingService,
)
from modules.finance.application.commands import *
from modules.finance.application.queries import *
from modules.finance.domain.exceptions import (
    AccountNotFoundError,
    InsufficientFundsError,
    JournalEntryImbalanceError,
    ImmutableLedgerError,
    CurrencyMismatchError,
)


@pytest.fixture
def user(db):
    from django.contrib.auth import get_user_model
    return get_user_model().objects.create_user(
        email="test@example.com",
        password="testpass123",
    )


class TestFinancialAccountModel:
    """Test FinancialAccount model."""

    def test_create_account(self, user):
        account = FinancialAccount.objects.create(
            owner=user,
            name="Checking Account",
            account_type=AccountType.CHECKING.value,
            currency_code="USD",
            current_balance=Decimal("1000.00"),
        )
        assert account.id is not None
        assert account.name == "Checking Account"
        assert account.account_type == AccountType.CHECKING.value
        assert account.current_balance == Decimal("1000.00")
        assert account.is_active is True

    def test_account_balance_update(self, user):
        account = FinancialAccount.objects.create(
            owner=user,
            name="Savings",
            account_type=AccountType.SAVINGS.value,
            currency_code="USD",
            current_balance=Decimal("500.00"),
        )
        account.update_balance(Decimal("200.00"))
        account.refresh_from_db()
        assert account.current_balance == Decimal("700.00")

        account.update_balance(Decimal("-100.00"))
        account.refresh_from_db()
        assert account.current_balance == Decimal("600.00")


class TestPayeeModel:
    """Test Payee model."""

    def test_create_payee(self, user):
        payee = Payee.objects.create(
            owner=user,
            name="Test Payee",
            email="payee@example.com",
            phone="+1234567890",
        )
        assert payee.id is not None
        assert payee.name == "Test Payee"
        assert payee.email == "payee@example.com"


class TestCategoryModel:
    """Test Category model."""

    def test_create_category(self, user):
        category = Category.objects.create(
            owner=user,
            name="Groceries",
            category_type=TransactionCategory.EXPENSE.value,
        )
        assert category.id is not None
        assert category.name == "Groceries"
        assert category.category_type == TransactionCategory.EXPENSE.value

    def test_category_hierarchy(self, user):
        parent = Category.objects.create(
            owner=user,
            name="Expenses",
            category_type=TransactionCategory.EXPENSE.value,
        )
        child = Category.objects.create(
            owner=user,
            name="Food",
            category_type=TransactionCategory.EXPENSE.value,
            parent=parent,
        )
        assert child.parent == parent
        assert parent in child.get_ancestors()
        assert child in parent.get_descendants()


class TestJournalEntryModel:
    """Test JournalEntry model."""

    def test_create_journal_entry(self, user):
        entry = JournalEntry.objects.create(
            owner=user,
            entry_number="JE-001",
            date=date.today(),
            description="Test entry",
            functional_currency_code="USD",
            status=JournalEntryStatus.DRAFT.value,
        )
        assert entry.id is not None
        assert entry.entry_number == "JE-001"
        assert entry.status == JournalEntryStatus.DRAFT.value

    def test_journal_entry_post(self, user):
        entry = JournalEntry.objects.create(
            owner=user,
            entry_number="JE-002",
            date=date.today(),
            description="Test post",
            functional_currency_code="USD",
            status=JournalEntryStatus.DRAFT.value,
        )
        JournalEntryLine.objects.create(
            owner=user,
            journal_entry=entry,
            account=FinancialAccount.objects.create(
                owner=user, name="Cash", account_type=AccountType.CASH.value, currency_code="USD"
            ),
            debit=Decimal("100.00"),
            credit=Decimal("0.00"),
        )
        JournalEntryLine.objects.create(
            owner=user,
            journal_entry=entry,
            account=FinancialAccount.objects.create(
                owner=user, name="Revenue", account_type=AccountType.CHECKING.value, currency_code="USD"
            ),
            debit=Decimal("0.00"),
            credit=Decimal("100.00"),
        )

        entry.post()
        entry.refresh_from_db()
        assert entry.status == JournalEntryStatus.POSTED.value
        assert entry.posted_at is not None

    def test_journal_entry_reverse(self, user):
        entry = JournalEntry.objects.create(
            owner=user,
            entry_number="JE-003",
            date=date.today(),
            description="Test reverse",
            functional_currency_code="USD",
            status=JournalEntryStatus.POSTED.value,
            posted_at=timezone.now(),
        )
        cash = FinancialAccount.objects.create(
            owner=user, name="Cash", account_type=AccountType.CASH.value, currency_code="USD"
        )
        revenue = FinancialAccount.objects.create(
            owner=user, name="Revenue", account_type=AccountType.CHECKING.value, currency_code="USD"
        )
        JournalEntryLine.objects.create(
            owner=user, journal_entry=entry, account=cash, debit=Decimal("100.00")
        )
        JournalEntryLine.objects.create(
            owner=user, journal_entry=entry, account=revenue, credit=Decimal("100.00")
        )

        reversal = entry.reverse("Error correction")
        assert entry.status == JournalEntryStatus.REVERSED.value
        assert reversal.status == JournalEntryStatus.POSTED.value
        assert reversal.reference_id == entry.id


class TestTransactionModel:
    """Test Transaction model."""

    def test_create_income(self, user):
        account = FinancialAccount.objects.create(
            owner=user, name="Checking", account_type=AccountType.CHECKING.value, currency_code="USD"
        )
        txn = Transaction.objects.create(
            owner=user,
            account=account,
            amount=Decimal("500.00"),
            currency_code="USD",
            transaction_type=TransactionCategory.INCOME.value,
            date=date.today(),
            description="Salary",
        )
        assert txn.id is not None
        assert txn.transaction_type == TransactionCategory.INCOME.value

    def test_create_expense(self, user):
        account = FinancialAccount.objects.create(
            owner=user, name="Checking", account_type=AccountType.CHECKING.value, currency_code="USD", current_balance=Decimal("1000.00")
        )
        txn = Transaction.objects.create(
            owner=user,
            account=account,
            amount=Decimal("50.00"),
            currency_code="USD",
            transaction_type=TransactionCategory.EXPENSE.value,
            date=date.today(),
            description="Groceries",
        )
        assert txn.transaction_type == TransactionCategory.EXPENSE.value

    def test_create_transfer(self, user):
        from_acc = FinancialAccount.objects.create(
            owner=user, name="Checking", account_type=AccountType.CHECKING.value, currency_code="USD", current_balance=Decimal("1000.00")
        )
        to_acc = FinancialAccount.objects.create(
            owner=user, name="Savings", account_type=AccountType.SAVINGS.value, currency_code="USD", current_balance=Decimal("500.00")
        )

        from_txn = Transaction.objects.create(
            owner=user,
            account=from_acc,
            amount=Decimal("200.00"),
            currency_code="USD",
            transaction_type=TransactionCategory.TRANSFER.value,
            date=date.today(),
            reference_id=to_acc.id,
            reference_type="transfer_out",
        )
        to_txn = Transaction.objects.create(
            owner=user,
            account=to_acc,
            amount=Decimal("200.00"),
            currency_code="USD",
            transaction_type=TransactionCategory.TRANSFER.value,
            date=date.today(),
            reference_id=from_acc.id,
            reference_type="transfer_in",
        )
        from_txn.paired_transaction = to_txn
        from_txn.save()

        assert from_txn.paired_transaction == to_txn
        assert from_txn.reference_type == "transfer_out"
        assert to_txn.reference_type == "transfer_in"


class TestExchangeRateModel:
    """Test ExchangeRate model."""

    def test_create_exchange_rate(self, user):
        rate = ExchangeRate.objects.create(
            owner=user,
            from_currency_code="USD",
            to_currency_code="EUR",
            rate=Decimal("0.920000"),
            provider=ExchangeRateProvider.MANUAL.value,
            date=date.today(),
        )
        assert rate.id is not None
        assert rate.from_currency_code == "USD"
        assert rate.to_currency_code == "EUR"
        assert rate.rate == Decimal("0.920000")


class TestBudgetModel:
    """Test Budget model."""

    def test_create_budget(self, user):
        budget = Budget.objects.create(
            owner=user,
            name="Monthly Food Budget",
            amount=Decimal("500.00"),
            currency_code="USD",
            period=BudgetPeriod.MONTHLY.value,
            period_start=date.today().replace(day=1),
            period_end=date.today().replace(day=28),
        )
        assert budget.id is not None
        assert budget.amount == Decimal("500.00")
        assert budget.period == BudgetPeriod.MONTHLY.value


class TestRecurringTransactionModel:
    """Test RecurringTransaction model."""

    def test_create_recurring_transaction(self, user):
        account = FinancialAccount.objects.create(
            owner=user, name="Checking", account_type=AccountType.CHECKING.value, currency_code="USD"
        )
        recurring = RecurringTransaction.objects.create(
            owner=user,
            name="Monthly Rent",
            account=account,
            amount=Decimal("1200.00"),
            currency_code="USD",
            transaction_type=TransactionCategory.EXPENSE.value,
            frequency="FREQ=MONTHLY",
            next_date=date.today() + timedelta(days=30),
        )
        assert recurring.id is not None
        assert recurring.status == RecurringTransactionStatus.ACTIVE.value


class TestReconciliationModel:
    """Test Reconciliation model."""

    def test_create_reconciliation(self, user):
        account = FinancialAccount.objects.create(
            owner=user, name="Checking", account_type=AccountType.CHECKING.value, currency_code="USD", current_balance=Decimal("1000.00")
        )
        recon = Reconciliation.objects.create(
            owner=user,
            account=account,
            statement_date=date.today(),
            statement_balance=Decimal("1000.00"),
            calculated_balance=Decimal("1000.00"),
            difference=Decimal("0.00"),
        )
        assert recon.id is not None
        assert recon.is_balanced is True


class TestAccountService:
    """Test AccountService."""

    def test_create_account(self, user):
        service = AccountService()
        command = CreateAccountCommand(
            owner_id=user.id,
            name="Test Account",
            account_type=AccountType.CHECKING,
            currency_code="USD",
            initial_balance=Decimal("100.00"),
        )
        account = service.create_account(command)
        assert account.name == "Test Account"
        assert account.current_balance == Decimal("100.00")

    def test_update_account(self, user):
        service = AccountService()
        command = CreateAccountCommand(
            owner_id=user.id,
            name="Original",
            account_type=AccountType.CHECKING,
            currency_code="USD",
        )
        account = service.create_account(command)

        update_cmd = UpdateAccountCommand(
            account_id=account.id,
            owner_id=user.id,
            name="Updated",
        )
        updated = service.update_account(update_cmd)
        assert updated.name == "Updated"

    def test_delete_account(self, user):
        service = AccountService()
        command = CreateAccountCommand(
            owner_id=user.id,
            name="To Delete",
            account_type=AccountType.CHECKING,
            currency_code="USD",
        )
        account = service.create_account(command)

        delete_cmd = DeleteAccountCommand(
            account_id=account.id,
            owner_id=user.id,
        )
        service.delete_account(delete_cmd)

        # Account should be hard deleted
        from modules.finance.infrastructure.models import FinancialAccount
        assert not FinancialAccount.objects.filter(id=account.id).exists()


class TestPayeeService:
    """Test PayeeService."""

    def test_create_payee(self, user):
        service = PayeeService()
        command = CreatePayeeCommand(
            owner_id=user.id,
            name="Test Payee",
            email="payee@example.com",
        )
        payee = service.create_payee(command)
        assert payee.name == "Test Payee"
        assert payee.email == "payee@example.com"


class TestCategoryService:
    """Test CategoryService."""

    def test_create_category(self, user):
        service = CategoryService()
        command = CreateCategoryCommand(
            owner_id=user.id,
            name="Test Category",
            category_type=TransactionCategory.EXPENSE,
        )
        category = service.create_category(command)
        assert category.name == "Test Category"
        assert category.category_type == TransactionCategory.EXPENSE


class TestJournalEntryService:
    """Test JournalEntryService."""

    def test_create_journal_entry(self, user):
        service = JournalEntryService()
        account1 = FinancialAccount.objects.create(
            owner=user, name="Cash", account_type=AccountType.CASH.value, currency_code="USD"
        )
        account2 = FinancialAccount.objects.create(
            owner=user, name="Revenue", account_type=AccountType.CHECKING.value, currency_code="USD"
        )

        command = CreateJournalEntryCommand(
            owner_id=user.id,
            entry_number="JE-TEST-001",
            date=date.today(),
            description="Test entry",
            functional_currency_code="USD",
            lines=[
                {"account_id": str(account1.id), "debit": "100.00", "credit": "0.00"},
                {"account_id": str(account2.id), "debit": "0.00", "credit": "100.00"},
            ],
        )
        entry = service.create_journal_entry(command)
        assert entry.entry_number == "JE-TEST-001"
        assert entry.status == JournalEntryStatus.DRAFT
        assert len(entry.lines) == 2

    def test_create_journal_entry_imbalance_raises(self, user):
        service = JournalEntryService()
        account1 = FinancialAccount.objects.create(
            owner=user, name="Cash", account_type=AccountType.CASH.value, currency_code="USD"
        )
        account2 = FinancialAccount.objects.create(
            owner=user, name="Revenue", account_type=AccountType.CHECKING.value, currency_code="USD"
        )

        command = CreateJournalEntryCommand(
            owner_id=user.id,
            entry_number="JE-TEST-002",
            date=date.today(),
            description="Imbalanced entry",
            functional_currency_code="USD",
            lines=[
                {"account_id": str(account1.id), "debit": "100.00", "credit": "0.00"},
                {"account_id": str(account2.id), "debit": "0.00", "credit": "50.00"},
            ],
        )
        with pytest.raises(JournalEntryImbalanceError):
            service.create_journal_entry(command)

    def test_post_journal_entry(self, user):
        service = JournalEntryService()
        account1 = FinancialAccount.objects.create(
            owner=user, name="Cash", account_type=AccountType.CASH.value, currency_code="USD", current_balance=Decimal("0.00")
        )
        account2 = FinancialAccount.objects.create(
            owner=user, name="Revenue", account_type=AccountType.CHECKING.value, currency_code="USD", current_balance=Decimal("0.00")
        )

        command = CreateJournalEntryCommand(
            owner_id=user.id,
            entry_number="JE-TEST-003",
            date=date.today(),
            description="Test post",
            functional_currency_code="USD",
            lines=[
                {"account_id": str(account1.id), "debit": "100.00", "credit": "0.00"},
                {"account_id": str(account2.id), "debit": "0.00", "credit": "100.00"},
            ],
        )
        entry = service.create_journal_entry(command)

        post_cmd = PostJournalEntryCommand(entry_id=entry.id, owner_id=user.id)
        posted = service.post_journal_entry(post_cmd)

        assert posted.status == JournalEntryStatus.POSTED
        account1.refresh_from_db()
        account2.refresh_from_db()
        assert account1.current_balance == Decimal("100.00")
        assert account2.current_balance == Decimal("-100.00")


class TestTransactionService:
    """Test TransactionService."""

    def test_create_income(self, user):
        service = TransactionService()
        account = FinancialAccount.objects.create(
            owner=user, name="Checking", account_type=AccountType.CHECKING.value, currency_code="USD", current_balance=Decimal("0.00")
        )

        command = CreateIncomeCommand(
            owner_id=user.id,
            account_id=account.id,
            amount=Decimal("500.00"),
            currency_code="USD",
            date=date.today(),
            description="Salary",
        )
        txn = service.create_income(command)
        assert txn.transaction_type == TransactionCategory.INCOME
        assert txn.amount == Decimal("500.00")

        account.refresh_from_db()
        assert account.current_balance == Decimal("500.00")

    def test_create_expense(self, user):
        service = TransactionService()
        account = FinancialAccount.objects.create(
            owner=user, name="Checking", account_type=AccountType.CHECKING.value, currency_code="USD", current_balance=Decimal("1000.00")
        )

        command = CreateExpenseCommand(
            owner_id=user.id,
            account_id=account.id,
            amount=Decimal("50.00"),
            currency_code="USD",
            date=date.today(),
            description="Groceries",
        )
        txn = service.create_expense(command)
        assert txn.transaction_type == TransactionCategory.EXPENSE

        account.refresh_from_db()
        assert account.current_balance == Decimal("950.00")

    def test_create_transfer(self, user):
        service = TransactionService()
        from_acc = FinancialAccount.objects.create(
            owner=user, name="Checking", account_type=AccountType.CHECKING.value, currency_code="USD", current_balance=Decimal("1000.00")
        )
        to_acc = FinancialAccount.objects.create(
            owner=user, name="Savings", account_type=AccountType.SAVINGS.value, currency_code="USD", current_balance=Decimal("500.00")
        )

        command = CreateTransferCommand(
            owner_id=user.id,
            from_account_id=from_acc.id,
            to_account_id=to_acc.id,
            amount=Decimal("200.00"),
            currency_code="USD",
            date=date.today(),
            description="Transfer to savings",
        )
        from_txn, to_txn = service.create_transfer(command)

        assert from_txn.transaction_type == TransactionCategory.TRANSFER
        assert to_txn.transaction_type == TransactionCategory.TRANSFER
        assert from_txn.paired_transaction_id == to_txn.id

        from_acc.refresh_from_db()
        to_acc.refresh_from_db()
        assert from_acc.current_balance == Decimal("800.00")
        assert to_acc.current_balance == Decimal("700.00")

    def test_create_transfer_insufficient_funds(self, user):
        service = TransactionService()
        from_acc = FinancialAccount.objects.create(
            owner=user, name="Checking", account_type=AccountType.CHECKING.value, currency_code="USD", current_balance=Decimal("100.00")
        )
        to_acc = FinancialAccount.objects.create(
            owner=user, name="Savings", account_type=AccountType.SAVINGS.value, currency_code="USD", current_balance=Decimal("500.00")
        )

        command = CreateTransferCommand(
            owner_id=user.id,
            from_account_id=from_acc.id,
            to_account_id=to_acc.id,
            amount=Decimal("200.00"),
            currency_code="USD",
            date=date.today(),
        )
        with pytest.raises(InsufficientFundsError):
            service.create_transfer(command)

    def test_reconcile_transaction(self, user):
        service = TransactionService()
        account = FinancialAccount.objects.create(
            owner=user, name="Checking", account_type=AccountType.CHECKING.value, currency_code="USD", current_balance=Decimal("1000.00")
        )
        command = CreateExpenseCommand(
            owner_id=user.id,
            account_id=account.id,
            amount=Decimal("50.00"),
            currency_code="USD",
            date=date.today(),
        )
        txn = service.create_expense(command)

        reconcile_cmd = ReconcileTransactionCommand(transaction_id=txn.id, owner_id=user.id)
        reconciled = service.reconcile_transaction(reconcile_cmd)
        assert reconciled.is_reconciled is True
        assert reconciled.reconciled_at is not None


class TestExchangeRateService:
    """Test ExchangeRateService."""

    def test_create_exchange_rate(self, user):
        service = ExchangeRateService()
        command = CreateExchangeRateCommand(
            owner_id=user.id,
            from_currency_code="USD",
            to_currency_code="EUR",
            rate=Decimal("0.920000"),
            date=date.today(),
        )
        rate = service.create_rate(command)
        assert rate.from_currency_code == "USD"
        assert rate.to_currency_code == "EUR"
        assert rate.rate == Decimal("0.920000")

    def test_get_exchange_rate(self, user):
        service = ExchangeRateService()
        command = CreateExchangeRateCommand(
            owner_id=user.id,
            from_currency_code="USD",
            to_currency_code="EUR",
            rate=Decimal("0.920000"),
            date=date.today(),
        )
        service.create_rate(command)

        query = GetExchangeRateQuery(
            owner_id=user.id,
            from_currency_code="USD",
            to_currency_code="EUR",
        )
        rate = service.get_rate(query)
        assert rate.rate == Decimal("0.920000")

    def test_convert_currency(self, user):
        service = ExchangeRateService()
        command = CreateExchangeRateCommand(
            owner_id=user.id,
            from_currency_code="USD",
            to_currency_code="EUR",
            rate=Decimal("0.920000"),
            date=date.today(),
        )
        service.create_rate(command)

        converted = service.convert(user.id, Decimal("100.00"), "USD", "EUR")
        assert converted == Decimal("92.00")


class TestBudgetService:
    """Test BudgetService."""

    def test_create_budget(self, user):
        service = BudgetService()
        command = CreateBudgetCommand(
            owner_id=user.id,
            name="Test Budget",
            amount=Decimal("500.00"),
            currency_code="USD",
            period=BudgetPeriod.MONTHLY,
            period_start=date.today().replace(day=1),
            period_end=date.today().replace(day=28),
        )
        budget = service.create_budget(command)
        assert budget.name == "Test Budget"
        assert budget.amount == Decimal("500.00")


class TestReportingService:
    """Test ReportingService."""

    def test_get_net_worth(self, user):
        service = ReportingService()
        FinancialAccount.objects.create(
            owner=user, name="Checking", account_type=AccountType.CHECKING.value, currency_code="USD", current_balance=Decimal("1000.00")
        )
        FinancialAccount.objects.create(
            owner=user, name="Credit Card", account_type=AccountType.CREDIT_CARD.value, currency_code="USD", current_balance=Decimal("500.00")
        )

        query = GetNetWorthQuery(
            owner_id=user.id,
            functional_currency="USD",
        )
        net_worth = service.get_net_worth(query)
        assert net_worth.total_assets == Decimal("1000.00")
        assert net_worth.total_liabilities == Decimal("500.00")
        assert net_worth.net_worth == Decimal("500.00")

    def test_get_cash_flow(self, user):
        service = ReportingService()
        account = FinancialAccount.objects.create(
            owner=user, name="Checking", account_type=AccountType.CHECKING.value, currency_code="USD", current_balance=Decimal("0.00")
        )
        # Create some transactions
        Transaction.objects.create(
            owner=user, account=account, amount=Decimal("1000.00"), currency_code="USD",
            transaction_type=TransactionCategory.INCOME.value, date=date.today().replace(day=1),
        )
        Transaction.objects.create(
            owner=user, account=account, amount=Decimal("300.00"), currency_code="USD",
            transaction_type=TransactionCategory.EXPENSE.value, date=date.today().replace(day=5),
        )

        query = GetCashFlowQuery(
            owner_id=user.id,
            start_date=date.today().replace(day=1),
            end_date=date.today().replace(day=28),
            group_by="month",
        )
        cash_flow = service.get_cash_flow(query)
        assert cash_flow.total_income == Decimal("1000.00")
        assert cash_flow.total_expenses == Decimal("300.00")
        assert cash_flow.net_cash_flow == Decimal("700.00")
        assert len(cash_flow.points) >= 1

    def test_get_spending_by_category(self, user):
        service = ReportingService()
        account = FinancialAccount.objects.create(
            owner=user, name="Checking", account_type=AccountType.CHECKING.value, currency_code="USD"
        )
        category = Category.objects.create(
            owner=user, name="Food", category_type=TransactionCategory.EXPENSE.value
        )
        Transaction.objects.create(
            owner=user, account=account, category=category, amount=Decimal("50.00"), currency_code="USD",
            transaction_type=TransactionCategory.EXPENSE.value, date=date.today(),
        )

        query = GetSpendingByCategoryQuery(
            owner_id=user.id,
            start_date=date.today().replace(day=1),
            end_date=date.today().replace(day=28),
        )
        spending = service.get_spending_by_category(query)
        assert len(spending.items) >= 1
        assert spending.total == Decimal("50.00")


class TestFinanceUrls:
    """Regression: finance must live at /api/v1/finance/... (no double prefix)."""

    def test_canonical_path_resolves(self):
        from django.urls import resolve

        match = resolve("/api/v1/finance/accounts/")
        assert match.url_name == "finance-account-list"

    def test_doubled_prefix_no_longer_resolves(self):
        from django.urls import Resolver404, resolve

        with pytest.raises(Resolver404):
            resolve("/api/v1/finance/api/v1/finance/accounts/")


@pytest.mark.django_db
class TestFinanceRetrieveApiRegression:
    """Regression: retrieve must serialize the DTO, not the model.

    The read serializers are DTO-shaped (account/category/payee names,
    journal totals, is_balanced); passing a model instance silently
    omitted those fields from retrieve responses.
    """

    def _client(self, user):
        from rest_framework.test import APIClient

        client = APIClient()
        client.force_authenticate(user=user)
        return client

    def _account(self, user, name="Checking"):
        return FinancialAccount.objects.create(
            owner=user,
            name=name,
            account_type=AccountType.CHECKING.value,
            currency_code="USD",
        )

    def test_retrieve_journal_entry_includes_totals(self, user):
        entry = JournalEntry.objects.create(
            owner=user,
            entry_number="JE-REG-1",
            date=date.today(),
            description="Balanced entry",
            functional_currency_code="USD",
            status=JournalEntryStatus.DRAFT.value,
        )
        JournalEntryLine.objects.create(
            owner=user,
            journal_entry=entry,
            account=self._account(user, "Cash"),
            debit=Decimal("100.00"),
            credit=Decimal("0.00"),
        )
        JournalEntryLine.objects.create(
            owner=user,
            journal_entry=entry,
            account=self._account(user, "Revenue"),
            debit=Decimal("0.00"),
            credit=Decimal("100.00"),
        )
        response = self._client(user).get(
            f"/api/v1/finance/journal-entries/{entry.id}/"
        )
        assert response.status_code == 200, response.content
        assert response.data["id"] == str(entry.id)
        assert response.data["owner_id"] == str(user.id)
        assert response.data["total_debits"] == "100.00"
        assert response.data["total_credits"] == "100.00"
        assert response.data["is_balanced"] is True

    def test_retrieve_transaction_includes_names(self, user):
        account = self._account(user)
        category = Category.objects.create(
            owner=user,
            name="Groceries",
            category_type=TransactionCategory.EXPENSE.value,
        )
        payee = Payee.objects.create(owner=user, name="Market")
        txn = Transaction.objects.create(
            owner=user,
            account=account,
            category=category,
            payee=payee,
            amount=Decimal("50.00"),
            currency_code="USD",
            transaction_type=TransactionCategory.EXPENSE.value,
            date=date.today(),
            description="Groceries",
        )
        response = self._client(user).get(
            f"/api/v1/finance/transactions/{txn.id}/"
        )
        assert response.status_code == 200, response.content
        assert response.data["id"] == str(txn.id)
        assert response.data["account_id"] == str(account.id)
        assert response.data["account_name"] == "Checking"
        assert response.data["category_name"] == "Groceries"
        assert response.data["payee_name"] == "Market"

    def test_retrieve_budget_includes_category_name(self, user):
        category = Category.objects.create(
            owner=user,
            name="Food",
            category_type=TransactionCategory.EXPENSE.value,
        )
        budget = Budget.objects.create(
            owner=user,
            name="Monthly Food Budget",
            category=category,
            amount=Decimal("500.00"),
            currency_code="USD",
            period=BudgetPeriod.MONTHLY.value,
            period_start=date.today().replace(day=1),
            period_end=date.today().replace(day=28),
        )
        response = self._client(user).get(
            f"/api/v1/finance/budgets/{budget.id}/"
        )
        assert response.status_code == 200, response.content
        assert response.data["id"] == str(budget.id)
        assert response.data["category_id"] == str(category.id)
        assert response.data["category_name"] == "Food"

    def test_retrieve_recurring_transaction_includes_account_name(self, user):
        account = self._account(user)
        recurring = RecurringTransaction.objects.create(
            owner=user,
            name="Monthly Rent",
            account=account,
            amount=Decimal("1200.00"),
            currency_code="USD",
            transaction_type=TransactionCategory.EXPENSE.value,
            frequency="FREQ=MONTHLY",
            next_date=date.today() + timedelta(days=30),
        )
        response = self._client(user).get(
            f"/api/v1/finance/recurring-transactions/{recurring.id}/"
        )
        assert response.status_code == 200, response.content
        assert response.data["id"] == str(recurring.id)
        assert response.data["account_id"] == str(account.id)
        assert response.data["account_name"] == "Checking"

    def test_retrieve_reconciliation_includes_account_name(self, user):
        account = self._account(user)
        recon = Reconciliation.objects.create(
            owner=user,
            account=account,
            statement_date=date.today(),
            statement_balance=Decimal("1000.00"),
            calculated_balance=Decimal("1000.00"),
            difference=Decimal("0.00"),
        )
        response = self._client(user).get(
            f"/api/v1/finance/reconciliations/{recon.id}/"
        )
        assert response.status_code == 200, response.content
        assert response.data["id"] == str(recon.id)
        assert response.data["account_id"] == str(account.id)
        assert response.data["account_name"] == "Checking"
        assert response.data["is_balanced"] is True


@pytest.mark.django_db
class TestFinanceCategoryParentChildrenApi:
    """Regression: category ``parent`` was always null/missing and
    populated ``children`` crashed serialization.

    List/create/update serialize CategoryDTOs (``parent_id``, nested
    DTO children); retrieve serializes the model instance (``parent``
    FK, ``children`` related manager).  Both shapes must render the
    same ``parent``/``children`` wire fields.
    """

    def _client(self, user):
        from rest_framework.test import APIClient

        client = APIClient()
        client.force_authenticate(user=user)
        return client

    def _category(self, user, name, parent=None, **kwargs):
        return Category.objects.create(
            owner=user,
            name=name,
            category_type=TransactionCategory.EXPENSE.value,
            parent=parent,
            **kwargs,
        )

    def test_category_parent_and_children_list_and_retrieve(self, user):
        parent = self._category(user, "Food")
        child = self._category(user, "Groceries", parent=parent)
        self._category(user, "Hidden", parent=parent, is_active=False)
        client = self._client(user)

        # List: DTO shape, root categories with nested children.
        response = client.get("/api/v1/finance/categories/")
        assert response.status_code == 200, response.content
        roots = {item["id"]: item for item in response.data["items"]}
        assert str(parent.id) in roots
        assert roots[str(parent.id)]["parent"] is None
        children = roots[str(parent.id)]["children"]
        assert [c["id"] for c in children] == [str(child.id)]
        assert children[0]["parent"] == str(parent.id)
        assert children[0]["children"] == []

        # Retrieve: model shape must render the same fields.
        response = client.get(f"/api/v1/finance/categories/{parent.id}/")
        assert response.status_code == 200, response.content
        assert response.data["parent"] is None
        assert [c["id"] for c in response.data["children"]] == [str(child.id)]
        assert response.data["children"][0]["parent"] == str(parent.id)

        response = client.get(f"/api/v1/finance/categories/{child.id}/")
        assert response.status_code == 200, response.content
        assert response.data["parent"] == str(parent.id)
        assert response.data["children"] == []



# ---------------------------------------------------------------------------
# Slice B regression tests (2026-12-23): enum string vs .value 500 family,
# update-command/serializer mismatches, IRR currency defaults, pagination.
# ---------------------------------------------------------------------------


def _api_client(user):
    from rest_framework.test import APIClient

    client = APIClient()
    client.force_authenticate(user=user)
    return client


def _make_account(client, name="Cash", balance="1000000"):
    response = client.post(
        "/api/v1/finance/accounts/",
        {
            "name": name,
            "account_type": "cash",
            "initial_balance": balance,
        },
        format="json",
    )
    assert response.status_code == 201, response.content
    return response.data


@pytest.mark.django_db
class TestFinanceApiRegressions:
    def test_category_create_and_type_filter(self, user):
        """Known bug: create + ?category_type= were 500 (str vs enum)."""
        client = _api_client(user)
        response = client.post(
            "/api/v1/finance/categories/",
            {"name": "Food", "category_type": "expense"},
            format="json",
        )
        assert response.status_code == 201, response.content
        assert response.data["category_type"] == "expense"

        response = client.get("/api/v1/finance/categories/?category_type=expense")
        assert response.status_code == 200, response.content
        assert response.data["total"] == 1

        # Duplicate (owner, parent, name) is a conflict, not a 500.
        response = client.post(
            "/api/v1/finance/categories/",
            {"name": "Food", "category_type": "expense"},
            format="json",
        )
        assert response.status_code == 409, response.content

        # Unknown parent is a 400, not an IntegrityError 500.
        import uuid

        response = client.post(
            "/api/v1/finance/categories/",
            {
                "name": "Sub",
                "category_type": "expense",
                "parent_id": str(uuid.uuid4()),
            },
            format="json",
        )
        assert response.status_code == 400, response.content

    def test_account_defaults_irr_and_filters(self, user):
        client = _api_client(user)
        account = _make_account(client)
        assert account["currency_code"] == "IRR"
        assert account["functional_currency_code"] == "IRR"

        response = client.get("/api/v1/finance/accounts/?account_type=cash")
        assert response.status_code == 200, response.content
        assert response.data["total"] == 1

        response = client.get("/api/v1/finance/accounts/?account_type=bogus")
        assert response.status_code == 400, response.content

        response = client.patch(
            f"/api/v1/finance/accounts/{account['id']}/",
            {"account_type": "savings"},
            format="json",
        )
        assert response.status_code == 200, response.content
        assert response.data["account_type"] == "savings"

    def test_currency_defaults_are_irr(self, user):
        from django.conf import settings

        from modules.finance.application.queries import GetNetWorthQuery
        from modules.finance.interfaces.api.serializers import (
            CreateAccountSerializer,
            CreateBudgetSerializer,
        )

        assert settings.PERSONAL_OS["FUNCTIONAL_CURRENCY"] == "IRR"
        assert FinancialAccount._meta.get_field("currency_code").default == "IRR"
        assert (
            FinancialAccount._meta.get_field("functional_currency_code").default
            == "IRR"
        )
        assert Transaction._meta.get_field("currency_code").default == "IRR"
        assert Budget._meta.get_field("currency_code").default == "IRR"
        assert (
            RecurringTransaction._meta.get_field("currency_code").default == "IRR"
        )
        assert (
            JournalEntry._meta.get_field("functional_currency_code").default
            == "IRR"
        )
        assert GetNetWorthQuery(owner_id=user.id).functional_currency == "IRR"
        serializer = CreateAccountSerializer(
            data={"name": "A", "account_type": "cash"}
        )
        assert serializer.is_valid(), serializer.errors
        assert serializer.validated_data["currency_code"] == "IRR"
        serializer = CreateBudgetSerializer(
            data={
                "name": "B",
                "amount": "1000",
                "period_start": "2026-12-01",
                "period_end": "2026-12-31",
            }
        )
        assert serializer.is_valid(), serializer.errors
        assert serializer.validated_data["currency_code"] == "IRR"
        assert serializer.validated_data["period"] == "monthly"

    def test_budget_create_patch_performance(self, user):
        client = _api_client(user)
        today = timezone.now().date()
        draft = {
            "name": "Food budget",
            "amount": "500000",
            "period": "monthly",
            "period_start": today.replace(day=1).isoformat(),
            "period_end": today.isoformat(),
            "is_active": True,
            "rollover": False,
            "alert_threshold": "0.80",
        }
        response = client.post("/api/v1/finance/budgets/", draft, format="json")
        assert response.status_code == 201, response.content
        assert response.data["currency_code"] == "IRR"
        budget_id = response.data["id"]

        # Frontend PATCH sends the full draft (incl. currency/period).
        draft["name"] = "Food budget 2"
        draft["amount"] = "600000"
        draft["currency_code"] = "IRR"
        response = client.patch(
            f"/api/v1/finance/budgets/{budget_id}/", draft, format="json"
        )
        assert response.status_code == 200, response.content
        assert response.data["name"] == "Food budget 2"

        response = client.get(f"/api/v1/finance/budgets/{budget_id}/performance/")
        assert response.status_code == 200, response.content

    def test_income_expense_transfer_and_delete_reverses_balance(self, user):
        client = _api_client(user)
        source = _make_account(client, "Source", "1000")
        target = _make_account(client, "Target", "0")
        today = timezone.now().date().isoformat()

        response = client.post(
            "/api/v1/finance/transactions/income/",
            {"account_id": source["id"], "amount": "500", "date": today},
            format="json",
        )
        assert response.status_code == 201, response.content
        assert response.data["currency_code"] == "IRR"

        response = client.post(
            "/api/v1/finance/transactions/expense/",
            {"account_id": source["id"], "amount": "200", "date": today},
            format="json",
        )
        assert response.status_code == 201, response.content
        expense_id = response.data["id"]

        response = client.post(
            "/api/v1/finance/transactions/transfer/",
            {
                "from_account_id": source["id"],
                "to_account_id": target["id"],
                "amount": "300",
                "date": today,
            },
            format="json",
        )
        assert response.status_code == 201, response.content
        # Stored type must be the value, not "TransactionCategory.TRANSFER".
        assert (
            Transaction.objects.filter(transaction_type="transfer").count() == 2
        )
        assert not Transaction.objects.filter(
            transaction_type__contains="TransactionCategory"
        ).exists()

        response = client.get(
            "/api/v1/finance/transactions/?transaction_type=transfer"
        )
        assert response.status_code == 200, response.content
        assert response.data["total"] == 2

        # Description-only PATCH used to 500 (command.transaction_type).
        response = client.patch(
            f"/api/v1/finance/transactions/{expense_id}/",
            {"description": "groceries"},
            format="json",
        )
        assert response.status_code == 200, response.content

        # DELETE reverses the balance effect (1000+500-200-300=1000,
        # deleting the 200 expense brings it to 1200).
        response = client.delete(f"/api/v1/finance/transactions/{expense_id}/")
        assert response.status_code == 204, response.content
        response = client.get(f"/api/v1/finance/accounts/{source['id']}/")
        assert Decimal(response.data["current_balance"]) == Decimal("1200")

    def test_summary_scoped_to_account(self, user):
        client = _api_client(user)
        first = _make_account(client, "First", "0")
        second = _make_account(client, "Second", "0")
        today = timezone.now().date()
        for account, amount in ((first, "100"), (second, "900")):
            response = client.post(
                "/api/v1/finance/transactions/income/",
                {
                    "account_id": account["id"],
                    "amount": amount,
                    "date": today.isoformat(),
                },
                format="json",
            )
            assert response.status_code == 201, response.content

        response = client.get(
            "/api/v1/finance/transactions/summary/"
            f"?start_date={today.replace(day=1)}&end_date={today}"
            f"&account_id={first['id']}"
        )
        assert response.status_code == 200, response.content
        assert Decimal(response.data["total_income"]) == Decimal("100")
        assert response.data["transaction_count"] == 1
        assert response.data["currency_code"] == "IRR"

    def test_journal_create_without_entry_number_patch_reverse(self, user):
        client = _api_client(user)
        debit_account = _make_account(client, "Debit", "0")
        credit_account = _make_account(client, "Credit", "0")
        today = timezone.now().date().isoformat()
        response = client.post(
            "/api/v1/finance/journal-entries/",
            {
                "date": today,
                "description": "Opening",
                "lines": [
                    {
                        "account_id": debit_account["id"],
                        "debit": "1000",
                        "credit": "0",
                    },
                    {
                        "account_id": credit_account["id"],
                        "debit": "0",
                        "credit": "1000",
                    },
                ],
            },
            format="json",
        )
        assert response.status_code == 201, response.content
        assert response.data["entry_number"]
        assert response.data["functional_currency_code"] == "IRR"
        entry_id = response.data["id"]

        response = client.patch(
            f"/api/v1/finance/journal-entries/{entry_id}/",
            {"description": "Opening (edited)"},
            format="json",
        )
        assert response.status_code == 200, response.content
        assert response.data["description"] == "Opening (edited)"

        response = client.post(
            f"/api/v1/finance/journal-entries/{entry_id}/post/", {}, format="json"
        )
        assert response.status_code == 200, response.content

        # Reverse without entry_id in the body (id is in the URL).
        response = client.post(
            f"/api/v1/finance/journal-entries/{entry_id}/reverse/",
            {"reason": "mistake"},
            format="json",
        )
        assert response.status_code == 200, response.content

        response = client.get("/api/v1/finance/journal-entries/?status=draft")
        assert response.status_code == 200, response.content

    def test_exchange_rate_create_and_patch(self, user):
        client = _api_client(user)
        response = client.post(
            "/api/v1/finance/exchange-rates/",
            {
                "from_currency_code": "USD",
                "to_currency_code": "IRR",
                "rate": "500000",
                "provider": "manual",
                "date": timezone.now().date().isoformat(),
            },
            format="json",
        )
        assert response.status_code == 201, response.content
        rate_id = response.data["id"]

        response = client.patch(
            f"/api/v1/finance/exchange-rates/{rate_id}/",
            {"rate": "510000"},
            format="json",
        )
        assert response.status_code == 200, response.content
        assert Decimal(response.data["rate"]) == Decimal("510000")

    def test_recurring_create_patch_generate_advances(self, user):
        client = _api_client(user)
        account = _make_account(client)
        yesterday = timezone.now().date() - timedelta(days=1)
        response = client.post(
            "/api/v1/finance/recurring-transactions/",
            {
                "name": "Salary",
                "account_id": account["id"],
                "amount": "1000",
                "transaction_type": "income",
                "frequency": "monthly",
                "next_date": yesterday.isoformat(),
                "status": "active",
            },
            format="json",
        )
        assert response.status_code == 201, response.content
        assert response.data["currency_code"] == "IRR"
        recurring_id = response.data["id"]

        response = client.patch(
            f"/api/v1/finance/recurring-transactions/{recurring_id}/",
            {"name": "Salary 2", "account_id": account["id"]},
            format="json",
        )
        assert response.status_code == 200, response.content

        response = client.post(
            "/api/v1/finance/recurring-transactions/generate/", {}, format="json"
        )
        assert response.status_code == 200, response.content
        assert response.data["generated"] == 1
        recurring = RecurringTransaction.objects.get(id=recurring_id)
        assert recurring.next_date > yesterday
        assert recurring.last_generated is not None

    def test_reconciliation_patch(self, user):
        client = _api_client(user)
        account = _make_account(client, "Recon", "1000")
        response = client.post(
            "/api/v1/finance/reconciliations/",
            {
                "account_id": account["id"],
                "statement_date": timezone.now().date().isoformat(),
                "statement_balance": "1000",
            },
            format="json",
        )
        assert response.status_code == 201, response.content
        reconciliation_id = response.data["id"]

        response = client.patch(
            f"/api/v1/finance/reconciliations/{reconciliation_id}/",
            {"statement_balance": "900"},
            format="json",
        )
        assert response.status_code == 200, response.content
        assert Decimal(response.data["statement_balance"]) == Decimal("900")

    def test_reports_default_irr_and_spending_filter(self, user):
        client = _api_client(user)
        _make_account(client)
        response = client.get("/api/v1/finance/reports/net_worth/")
        assert response.status_code == 200, response.content
        assert response.data["functional_currency"] == "IRR"

        today = timezone.now().date()
        response = client.get(
            "/api/v1/finance/reports/spending_by_category/"
            f"?start_date={today.replace(day=1)}&end_date={today}"
            "&category_type=expense"
        )
        assert response.status_code == 200, response.content

        response = client.get(
            "/api/v1/finance/reports/cash_flow/"
            f"?start_date={today.replace(day=1)}&end_date={today}"
        )
        assert response.status_code == 200, response.content

    def test_invalid_params_are_400_not_500(self, user):
        client = _api_client(user)
        for url in (
            "/api/v1/finance/transactions/?transaction_type=bogus",
            "/api/v1/finance/transactions/?start_date=not-a-date",
            "/api/v1/finance/transactions/?account_id=not-a-uuid",
            "/api/v1/finance/categories/?category_type=bogus",
            "/api/v1/finance/journal-entries/?status=bogus",
        ):
            response = client.get(url)
            assert response.status_code == 400, (url, response.content)

    def test_pagination_and_ordering_params(self, user):
        client = _api_client(user)
        _make_account(client, "Alpha", "0")
        _make_account(client, "Beta", "0")

        response = client.get("/api/v1/finance/accounts/?page=1&page_size=1")
        assert response.status_code == 200, response.content
        assert response.data["total"] == 2
        assert len(response.data["items"]) == 1
        assert response.data["total_pages"] == 2
        assert response.data["has_next"] is True

        response = client.get("/api/v1/finance/accounts/?ordering=-name")
        assert response.status_code == 200, response.content
        assert response.data["items"][0]["name"] == "Beta"

        response = client.get("/api/v1/finance/accounts/?ordering=bogus")
        assert response.status_code == 400, response.content

        response = client.get("/api/v1/finance/accounts/?page=abc")
        assert response.status_code == 400, response.content
