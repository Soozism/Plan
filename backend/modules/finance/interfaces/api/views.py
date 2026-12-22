"""Finance API views."""
from __future__ import annotations
from rest_framework import viewsets, status
from rest_framework.decorators import action
from rest_framework.response import Response
from django.utils import timezone
from datetime import date
from decimal import Decimal
from django.db import models
from modules.finance.interfaces.api.serializers import *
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
    ExchangeRateNotFoundError,
    AccountNotEmptyError,
    CurrencyMismatchError,
    TransferError,
)


class AccountViewSet(viewsets.ModelViewSet):
    """Financial account viewset."""

    serializer_class = AccountSerializer
    create_serializer_class = CreateAccountSerializer
    update_serializer_class = UpdateAccountSerializer

    def __init__(self, **kwargs):
        super().__init__(**kwargs)
        self.service = AccountService()

    def get_queryset(self):
        from modules.finance.infrastructure.models import FinancialAccount
        return FinancialAccount.objects.filter(owner=self.request.user, is_deleted=False)

    def list(self, request, *args, **kwargs):
        query = ListAccountsQuery(
            owner_id=request.user.id,
            account_type=request.query_params.get("account_type"),
            currency_code=request.query_params.get("currency_code"),
            is_active=request.query_params.get("is_active") == "true" if "is_active" in request.query_params else True,
            include_hidden=request.query_params.get("include_hidden") == "true",
        )
        response = self.service.list_accounts(query)
        serializer = self.get_serializer(response.items, many=True)
        return Response({
            "items": serializer.data,
            "total": response.total,
            "page": response.page,
            "page_size": response.page_size,
            "total_pages": response.total_pages,
        })

    def retrieve(self, request, *args, **kwargs):
        account = self.get_object()
        serializer = self.get_serializer(account)
        return Response(serializer.data)

    def create(self, request, *args, **kwargs):
        serializer = self.create_serializer_class(data=request.data)
        serializer.is_valid(raise_exception=True)

        command = CreateAccountCommand(
            owner_id=request.user.id,
            **serializer.validated_data,
        )
        try:
            account = self.service.create_account(command)
            output_serializer = self.get_serializer(account)
            return Response(output_serializer.data, status=status.HTTP_201_CREATED)
        except ValidationError as e:
            return Response({"error": str(e)}, status=status.HTTP_400_BAD_REQUEST)

    def update(self, request, *args, **kwargs):
        account = self.get_object()
        serializer = self.update_serializer_class(data=request.data)
        serializer.is_valid(raise_exception=True)

        command = UpdateAccountCommand(
            account_id=account.id,
            owner_id=request.user.id,
            **serializer.validated_data,
        )
        try:
            updated = self.service.update_account(command)
            output_serializer = self.get_serializer(updated)
            return Response(output_serializer.data)
        except ValidationError as e:
            return Response({"error": str(e)}, status=status.HTTP_400_BAD_REQUEST)

    def destroy(self, request, *args, **kwargs):
        account = self.get_object()
        force = request.query_params.get("force") == "true"

        command = DeleteAccountCommand(
            account_id=account.id,
            owner_id=request.user.id,
            force=force,
        )
        try:
            self.service.delete_account(command)
            return Response(status=status.HTTP_204_NO_CONTENT)
        except AccountNotEmptyError as e:
            return Response({"error": str(e)}, status=status.HTTP_409_CONFLICT)
        except ValidationError as e:
            return Response({"error": str(e)}, status=status.HTTP_400_BAD_REQUEST)

    @action(detail=True, methods=["get"])
    def balance(self, request, pk=None):
        account = self.get_object()
        as_of = request.query_params.get("as_of")
        as_of_date = None
        if as_of:
            from datetime import date
            as_of_date = date.fromisoformat(as_of)

        query = GetAccountBalanceQuery(
            account_id=account.id,
            owner_id=request.user.id,
            as_of=as_of_date,
        )
        balance = self.service.get_balance(query)
        return Response({
            "amount": str(balance.amount),
            "currency": balance.currency.code,
            "formatted": str(balance),
        })


class PayeeViewSet(viewsets.ModelViewSet):
    """Payee viewset."""

    serializer_class = PayeeSerializer
    create_serializer_class = CreatePayeeSerializer

    def __init__(self, **kwargs):
        super().__init__(**kwargs)
        self.service = PayeeService()

    def get_queryset(self):
        from modules.finance.infrastructure.models import Payee
        return Payee.objects.filter(owner=self.request.user, is_deleted=False)

    def list(self, request, *args, **kwargs):
        query = ListPayeesQuery(
            owner_id=request.user.id,
            search=request.query_params.get("search"),
            is_active=request.query_params.get("is_active") == "true" if "is_active" in request.query_params else True,
        )
        response = self.service.list_payees(query)
        serializer = self.get_serializer(response.items, many=True)
        return Response({
            "items": serializer.data,
            "total": response.total,
        })

    def create(self, request, *args, **kwargs):
        serializer = self.create_serializer_class(data=request.data)
        serializer.is_valid(raise_exception=True)

        command = CreatePayeeCommand(
            owner_id=request.user.id,
            **serializer.validated_data,
        )
        payee = self.service.create_payee(command)
        output_serializer = self.get_serializer(payee)
        return Response(output_serializer.data, status=status.HTTP_201_CREATED)

    def retrieve(self, request, *args, **kwargs):
        payee = self.get_object()
        serializer = self.get_serializer(payee)
        return Response(serializer.data)

    def update(self, request, *args, **kwargs):
        payee = self.get_object()
        serializer = CreatePayeeSerializer(data=request.data, partial=True)
        serializer.is_valid(raise_exception=True)

        command = UpdatePayeeCommand(
            payee_id=payee.id,
            owner_id=request.user.id,
            **serializer.validated_data,
        )
        updated = self.service.update_payee(command)
        output_serializer = self.get_serializer(updated)
        return Response(output_serializer.data)


class CategoryViewSet(viewsets.ModelViewSet):
    """Financial category viewset."""

    serializer_class = CategorySerializer
    create_serializer_class = CreateCategorySerializer

    def __init__(self, **kwargs):
        super().__init__(**kwargs)
        self.service = CategoryService()

    def get_queryset(self):
        from modules.finance.infrastructure.models import Category
        return Category.objects.filter(owner=self.request.user, is_deleted=False)

    def list(self, request, *args, **kwargs):
        query = ListCategoriesQuery(
            owner_id=request.user.id,
            category_type=request.query_params.get("category_type"),
            parent_id=request.query_params.get("parent_id"),
            is_active=request.query_params.get("is_active") == "true" if "is_active" in request.query_params else True,
            include_children=request.query_params.get("include_children") == "true",
        )
        response = self.service.list_categories(query)
        serializer = self.get_serializer(response.items, many=True)
        return Response({
            "items": serializer.data,
            "total": response.total,
        })

    def create(self, request, *args, **kwargs):
        serializer = self.create_serializer_class(data=request.data)
        serializer.is_valid(raise_exception=True)

        command = CreateCategoryCommand(
            owner_id=request.user.id,
            **serializer.validated_data,
        )
        category = self.service.create_category(command)
        output_serializer = self.get_serializer(category)
        return Response(output_serializer.data, status=status.HTTP_201_CREATED)

    def retrieve(self, request, *args, **kwargs):
        category = self.get_object()
        serializer = self.get_serializer(category)
        return Response(serializer.data)

    def update(self, request, *args, **kwargs):
        category = self.get_object()
        serializer = CreateCategorySerializer(data=request.data, partial=True)
        serializer.is_valid(raise_exception=True)

        command = UpdateCategoryCommand(
            category_id=category.id,
            owner_id=request.user.id,
            **serializer.validated_data,
        )
        updated = self.service.update_category(command)
        output_serializer = self.get_serializer(updated)
        return Response(output_serializer.data)


class JournalEntryViewSet(viewsets.ModelViewSet):
    """Journal entry viewset."""

    serializer_class = JournalEntrySerializer
    create_serializer_class = CreateJournalEntrySerializer

    def __init__(self, **kwargs):
        super().__init__(**kwargs)
        self.service = JournalEntryService()

    def get_queryset(self):
        from modules.finance.infrastructure.models import JournalEntry
        return JournalEntry.objects.filter(owner=self.request.user, is_deleted=False).prefetch_related("lines__account")

    def list(self, request, *args, **kwargs):
        query = ListJournalEntriesQuery(
            owner_id=request.user.id,
            status=request.query_params.get("status"),
            start_date=request.query_params.get("start_date"),
            end_date=request.query_params.get("end_date"),
            reference_id=request.query_params.get("reference_id"),
            reference_type=request.query_params.get("reference_type"),
        )
        response = self.service.list_journal_entries(query)
        serializer = self.get_serializer(response.items, many=True)
        return Response({
            "items": serializer.data,
            "total": response.total,
        })

    def create(self, request, *args, **kwargs):
        serializer = self.create_serializer_class(data=request.data)
        serializer.is_valid(raise_exception=True)

        command = CreateJournalEntryCommand(
            owner_id=request.user.id,
            **serializer.validated_data,
        )
        try:
            entry = self.service.create_journal_entry(command)
            output_serializer = self.get_serializer(entry)
            return Response(output_serializer.data, status=status.HTTP_201_CREATED)
        except JournalEntryImbalanceError as e:
            return Response({"error": str(e)}, status=status.HTTP_400_BAD_REQUEST)

    def retrieve(self, request, *args, **kwargs):
        entry = self.get_object()
        # The read serializer is DTO-shaped (total_debits/is_balanced);
        # serialize the service DTO, not the model instance.
        dto = self.service.get_journal_entry(
            GetJournalEntryQuery(entry_id=entry.id, owner_id=request.user.id)
        )
        serializer = self.get_serializer(dto)
        return Response(serializer.data)

    @action(detail=True, methods=["post"])
    def post(self, request, pk=None):
        entry = self.get_object()
        command = PostJournalEntryCommand(
            entry_id=entry.id,
            owner_id=request.user.id,
        )
        try:
            posted = self.service.post_journal_entry(command)
            serializer = self.get_serializer(posted)
            return Response(serializer.data)
        except JournalEntryImbalanceError as e:
            return Response({"error": str(e)}, status=status.HTTP_400_BAD_REQUEST)
        except ValidationError as e:
            return Response({"error": str(e)}, status=status.HTTP_400_BAD_REQUEST)

    @action(detail=True, methods=["post"])
    def reverse(self, request, pk=None):
        entry = self.get_object()
        serializer = ReverseJournalEntrySerializer(data=request.data)
        serializer.is_valid(raise_exception=True)

        command = ReverseJournalEntryCommand(
            entry_id=entry.id,
            owner_id=request.user.id,
            **serializer.validated_data,
        )
        try:
            reversed_entry = self.service.reverse_journal_entry(command)
            serializer = self.get_serializer(reversed_entry)
            return Response(serializer.data)
        except ValidationError as e:
            return Response({"error": str(e)}, status=status.HTTP_400_BAD_REQUEST)

    @action(detail=True, methods=["post"])
    def void(self, request, pk=None):
        entry = self.get_object()
        reason = request.data.get("reason", "")
        if not reason:
            return Response({"error": "Reason is required"}, status=status.HTTP_400_BAD_REQUEST)

        command = VoidJournalEntryCommand(
            entry_id=entry.id,
            owner_id=request.user.id,
            reason=reason,
        )
        try:
            voided = self.service.void_journal_entry(command)
            serializer = self.get_serializer(voided)
            return Response(serializer.data)
        except ValidationError as e:
            return Response({"error": str(e)}, status=status.HTTP_400_BAD_REQUEST)


class TransactionViewSet(viewsets.ModelViewSet):
    """Transaction viewset."""

    serializer_class = TransactionSerializer
    create_serializer_class = CreateTransactionSerializer

    def __init__(self, **kwargs):
        super().__init__(**kwargs)
        self.service = TransactionService()

    def get_queryset(self):
        from modules.finance.infrastructure.models import Transaction
        return Transaction.objects.filter(owner=self.request.user, is_deleted=False).select_related("account", "category", "payee", "journal_entry")

    def list(self, request, *args, **kwargs):
        query = ListTransactionsQuery(
            owner_id=request.user.id,
            account_id=request.query_params.get("account_id"),
            category_id=request.query_params.get("category_id"),
            payee_id=request.query_params.get("payee_id"),
            transaction_type=request.query_params.get("transaction_type"),
            start_date=request.query_params.get("start_date"),
            end_date=request.query_params.get("end_date"),
            is_reconciled=request.query_params.get("is_reconciled") == "true" if "is_reconciled" in request.query_params else None,
        )
        response = self.service.list_transactions(query)
        serializer = self.get_serializer(response.items, many=True)
        return Response({
            "items": serializer.data,
            "total": response.total,
        })

    def create(self, request, *args, **kwargs):
        serializer = self.create_serializer_class(data=request.data)
        serializer.is_valid(raise_exception=True)

        command = CreateTransactionCommand(
            owner_id=request.user.id,
            **serializer.validated_data,
        )
        try:
            txn = self.service.create_transaction(command)
            output_serializer = self.get_serializer(txn)
            return Response(output_serializer.data, status=status.HTTP_201_CREATED)
        except (AccountNotFoundError, CurrencyMismatchError, ValidationError) as e:
            return Response({"error": str(e)}, status=status.HTTP_400_BAD_REQUEST)

    def retrieve(self, request, *args, **kwargs):
        txn = self.get_object()
        # The read serializer is DTO-shaped (account/category/payee names);
        # serialize the service DTO, not the model instance.
        dto = self.service.get_transaction(
            GetTransactionQuery(transaction_id=txn.id, owner_id=request.user.id)
        )
        serializer = self.get_serializer(dto)
        return Response(serializer.data)

    def update(self, request, *args, **kwargs):
        txn = self.get_object()
        serializer = CreateTransactionSerializer(data=request.data, partial=True)
        serializer.is_valid(raise_exception=True)

        command = UpdateTransactionCommand(
            transaction_id=txn.id,
            owner_id=request.user.id,
            **serializer.validated_data,
        )
        try:
            updated = self.service.update_transaction(command)
            output_serializer = self.get_serializer(updated)
            return Response(output_serializer.data)
        except (ImmutableLedgerError, ValidationError) as e:
            return Response({"error": str(e)}, status=status.HTTP_400_BAD_REQUEST)

    @action(detail=True, methods=["post"])
    def reconcile(self, request, pk=None):
        txn = self.get_object()
        command = ReconcileTransactionCommand(
            transaction_id=txn.id,
            owner_id=request.user.id,
        )
        reconciled = self.service.reconcile_transaction(command)
        serializer = self.get_serializer(reconciled)
        return Response(serializer.data)

    @action(detail=True, methods=["post"])
    def unreconcile(self, request, pk=None):
        txn = self.get_object()
        command = UnreconcileTransactionCommand(
            transaction_id=txn.id,
            owner_id=request.user.id,
        )
        unreconciled = self.service.unreconcile_transaction(command)
        serializer = self.get_serializer(unreconciled)
        return Response(serializer.data)

    @action(detail=False, methods=["post"])
    def income(self, request):
        serializer = CreateIncomeSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)

        command = CreateIncomeCommand(
            owner_id=request.user.id,
            **serializer.validated_data,
        )
        try:
            txn = self.service.create_income(command)
            output_serializer = self.get_serializer(txn)
            return Response(output_serializer.data, status=status.HTTP_201_CREATED)
        except (AccountNotFoundError, CurrencyMismatchError, ValidationError) as e:
            return Response({"error": str(e)}, status=status.HTTP_400_BAD_REQUEST)

    @action(detail=False, methods=["post"])
    def expense(self, request):
        serializer = CreateExpenseSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)

        command = CreateExpenseCommand(
            owner_id=request.user.id,
            **serializer.validated_data,
        )
        try:
            txn = self.service.create_expense(command)
            output_serializer = self.get_serializer(txn)
            return Response(output_serializer.data, status=status.HTTP_201_CREATED)
        except (AccountNotFoundError, CurrencyMismatchError, ValidationError) as e:
            return Response({"error": str(e)}, status=status.HTTP_400_BAD_REQUEST)

    @action(detail=False, methods=["post"])
    def transfer(self, request):
        serializer = CreateTransferSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)

        command = CreateTransferCommand(
            owner_id=request.user.id,
            **serializer.validated_data,
        )
        try:
            from_txn, to_txn = self.service.create_transfer(command)
            return Response({
                "from_transaction": self.get_serializer(from_txn).data,
                "to_transaction": self.get_serializer(to_txn).data,
            }, status=status.HTTP_201_CREATED)
        except (AccountNotFoundError, InsufficientFundsError, CurrencyMismatchError, ValidationError) as e:
            return Response({"error": str(e)}, status=status.HTTP_400_BAD_REQUEST)

    @action(detail=False, methods=["get"])
    def summary(self, request):
        start_date = request.query_params.get("start_date")
        end_date = request.query_params.get("end_date")
        account_id = request.query_params.get("account_id")

        if not start_date or not end_date:
            return Response({"error": "start_date and end_date are required"}, status=status.HTTP_400_BAD_REQUEST)

        query = GetTransactionSummaryQuery(
            owner_id=request.user.id,
            start_date=date.fromisoformat(start_date),
            end_date=date.fromisoformat(end_date),
            account_id=account_id,
        )
        summary = self.service.get_summary(query)
        return Response({
            "total_income": str(summary.total_income),
            "total_expenses": str(summary.total_expenses),
            "net_amount": str(summary.net_amount),
            "transaction_count": summary.transaction_count,
            "period_start": summary.period_start.isoformat(),
            "period_end": summary.period_end.isoformat(),
            "currency_code": summary.currency_code,
            "is_surplus": summary.is_surplus,
        })


class ExchangeRateViewSet(viewsets.ModelViewSet):
    """Exchange rate viewset."""

    serializer_class = ExchangeRateSerializer
    create_serializer_class = CreateExchangeRateSerializer

    def __init__(self, **kwargs):
        super().__init__(**kwargs)
        self.service = ExchangeRateService()

    def get_queryset(self):
        from modules.finance.infrastructure.models import ExchangeRate
        return ExchangeRate.objects.filter(owner=self.request.user, is_deleted=False)

    def list(self, request, *args, **kwargs):
        query = ListExchangeRatesQuery(
            owner_id=request.user.id,
            from_currency_code=request.query_params.get("from_currency_code"),
            to_currency_code=request.query_params.get("to_currency_code"),
            start_date=request.query_params.get("start_date"),
            end_date=request.query_params.get("end_date"),
        )
        response = self.service.list_rates(query)
        serializer = self.get_serializer(response.items, many=True)
        return Response({
            "items": serializer.data,
            "total": response.total,
        })

    def create(self, request, *args, **kwargs):
        serializer = self.create_serializer_class(data=request.data)
        serializer.is_valid(raise_exception=True)

        command = CreateExchangeRateCommand(
            owner_id=request.user.id,
            **serializer.validated_data,
        )
        rate = self.service.create_rate(command)
        output_serializer = self.get_serializer(rate)
        return Response(output_serializer.data, status=status.HTTP_201_CREATED)

    def retrieve(self, request, *args, **kwargs):
        rate = self.get_object()
        serializer = self.get_serializer(rate)
        return Response(serializer.data)

    @action(detail=False, methods=["get"])
    def convert(self, request):
        amount = request.query_params.get("amount")
        from_currency = request.query_params.get("from_currency")
        to_currency = request.query_params.get("to_currency")
        rate_date = request.query_params.get("date")

        if not all([amount, from_currency, to_currency]):
            return Response({"error": "amount, from_currency, and to_currency are required"}, status=status.HTTP_400_BAD_REQUEST)

        try:
            converted = self.service.convert(
                request.user.id,
                Decimal(amount),
                from_currency,
                to_currency,
                date.fromisoformat(rate_date) if rate_date else None,
            )
            return Response({
                "amount": str(amount),
                "from_currency": from_currency,
                "to_currency": to_currency,
                "converted": str(converted),
            })
        except ExchangeRateNotFoundError as e:
            return Response({"error": str(e)}, status=status.HTTP_404_NOT_FOUND)


class BudgetViewSet(viewsets.ModelViewSet):
    """Budget viewset."""

    serializer_class = BudgetSerializer
    create_serializer_class = CreateBudgetSerializer

    def __init__(self, **kwargs):
        super().__init__(**kwargs)
        self.service = BudgetService()

    def get_queryset(self):
        from modules.finance.infrastructure.models import Budget
        return Budget.objects.filter(owner=self.request.user, is_deleted=False).select_related("category")

    def list(self, request, *args, **kwargs):
        query = ListBudgetsQuery(
            owner_id=request.user.id,
            category_id=request.query_params.get("category_id"),
            period=request.query_params.get("period"),
            period_start=request.query_params.get("period_start"),
            period_end=request.query_params.get("period_end"),
            is_active=request.query_params.get("is_active") == "true" if "is_active" in request.query_params else True,
        )
        response = self.service.list_budgets(query)
        serializer = self.get_serializer(response.items, many=True)
        return Response({
            "items": serializer.data,
            "total": response.total,
        })

    def create(self, request, *args, **kwargs):
        serializer = self.create_serializer_class(data=request.data)
        serializer.is_valid(raise_exception=True)

        command = CreateBudgetCommand(
            owner_id=request.user.id,
            **serializer.validated_data,
        )
        budget = self.service.create_budget(command)
        output_serializer = self.get_serializer(budget)
        return Response(output_serializer.data, status=status.HTTP_201_CREATED)

    def retrieve(self, request, *args, **kwargs):
        budget = self.get_object()
        # The read serializer is DTO-shaped (category_name); serialize
        # the service DTO, not the model instance.
        dto = self.service.get_budget(
            GetBudgetQuery(budget_id=budget.id, owner_id=request.user.id)
        )
        serializer = self.get_serializer(dto)
        return Response(serializer.data)

    def update(self, request, *args, **kwargs):
        budget = self.get_object()
        serializer = CreateBudgetSerializer(data=request.data, partial=True)
        serializer.is_valid(raise_exception=True)

        command = UpdateBudgetCommand(
            budget_id=budget.id,
            owner_id=request.user.id,
            **serializer.validated_data,
        )
        updated = self.service.update_budget(command)
        output_serializer = self.get_serializer(updated)
        return Response(output_serializer.data)

    @action(detail=True, methods=["get"])
    def performance(self, request, pk=None):
        budget = self.get_object()
        include_transactions = request.query_params.get("include_transactions") == "true"

        query = GetBudgetPerformanceQuery(
            budget_id=budget.id,
            owner_id=request.user.id,
            include_transactions=include_transactions,
        )
        performance = self.service.get_performance(query)
        serializer = BudgetPerformanceSerializer(performance)
        return Response(serializer.data)


class RecurringTransactionViewSet(viewsets.ModelViewSet):
    """Recurring transaction viewset."""

    serializer_class = RecurringTransactionSerializer
    create_serializer_class = CreateRecurringTransactionSerializer

    def __init__(self, **kwargs):
        super().__init__(**kwargs)
        self.service = RecurringTransactionService()

    def get_queryset(self):
        from modules.finance.infrastructure.models import RecurringTransaction
        return RecurringTransaction.objects.filter(owner=self.request.user, is_deleted=False).select_related("account", "category", "payee")

    def list(self, request, *args, **kwargs):
        query = ListRecurringTransactionsQuery(
            owner_id=request.user.id,
            status=request.query_params.get("status"),
            account_id=request.query_params.get("account_id"),
            is_due=request.query_params.get("is_due") == "true",
            as_of=request.query_params.get("as_of"),
        )
        response = self.service.list_recurring(query)
        serializer = self.get_serializer(response.items, many=True)
        return Response({
            "items": serializer.data,
            "total": response.total,
        })

    def create(self, request, *args, **kwargs):
        serializer = self.create_serializer_class(data=request.data)
        serializer.is_valid(raise_exception=True)

        command = CreateRecurringTransactionCommand(
            owner_id=request.user.id,
            **serializer.validated_data,
        )
        recurring = self.service.create_recurring(command)
        output_serializer = self.get_serializer(recurring)
        return Response(output_serializer.data, status=status.HTTP_201_CREATED)

    def retrieve(self, request, *args, **kwargs):
        recurring = self.get_object()
        # The read serializer is DTO-shaped (account_name); serialize
        # the service DTO, not the model instance.
        dto = self.service.get_recurring(
            GetRecurringTransactionQuery(
                recurring_id=recurring.id, owner_id=request.user.id
            )
        )
        serializer = self.get_serializer(dto)
        return Response(serializer.data)

    def update(self, request, *args, **kwargs):
        recurring = self.get_object()
        serializer = CreateRecurringTransactionSerializer(data=request.data, partial=True)
        serializer.is_valid(raise_exception=True)

        command = UpdateRecurringTransactionCommand(
            recurring_id=recurring.id,
            owner_id=request.user.id,
            **serializer.validated_data,
        )
        updated = self.service.update_recurring(command)
        output_serializer = self.get_serializer(updated)
        return Response(output_serializer.data)

    @action(detail=False, methods=["post"])
    def generate(self, request):
        as_of = request.query_params.get("as_of")
        command = GenerateRecurringTransactionsCommand(
            owner_id=request.user.id,
            as_of=date.fromisoformat(as_of) if as_of else None,
        )
        generated = self.service.generate_due(command)
        serializer = TransactionSerializer(generated, many=True)
        return Response({
            "generated": len(generated),
            "transactions": serializer.data,
        })


class ReconciliationViewSet(viewsets.ModelViewSet):
    """Reconciliation viewset."""

    serializer_class = ReconciliationSerializer
    create_serializer_class = CreateReconciliationSerializer

    def __init__(self, **kwargs):
        super().__init__(**kwargs)
        self.service = ReconciliationService()

    def get_queryset(self):
        from modules.finance.infrastructure.models import Reconciliation
        return Reconciliation.objects.filter(owner=self.request.user, is_deleted=False).select_related("account")

    def list(self, request, *args, **kwargs):
        query = ListReconciliationsQuery(
            owner_id=request.user.id,
            account_id=request.query_params.get("account_id"),
            status=request.query_params.get("status"),
            start_date=request.query_params.get("start_date"),
            end_date=request.query_params.get("end_date"),
        )
        response = self.service.list_reconciliations(query)
        serializer = self.get_serializer(response.items, many=True)
        return Response({
            "items": serializer.data,
            "total": response.total,
        })

    def create(self, request, *args, **kwargs):
        serializer = self.create_serializer_class(data=request.data)
        serializer.is_valid(raise_exception=True)

        command = CreateReconciliationCommand(
            owner_id=request.user.id,
            **serializer.validated_data,
        )
        reconciliation = self.service.create_reconciliation(command)
        output_serializer = self.get_serializer(reconciliation)
        return Response(output_serializer.data, status=status.HTTP_201_CREATED)

    def retrieve(self, request, *args, **kwargs):
        reconciliation = self.get_object()
        # The read serializer is DTO-shaped (account_name/is_balanced);
        # serialize the service DTO, not the model instance.
        dto = self.service.get_reconciliation(
            GetReconciliationQuery(
                reconciliation_id=reconciliation.id, owner_id=request.user.id
            )
        )
        serializer = self.get_serializer(dto)
        return Response(serializer.data)

    def update(self, request, *args, **kwargs):
        reconciliation = self.get_object()
        serializer = CreateReconciliationSerializer(data=request.data, partial=True)
        serializer.is_valid(raise_exception=True)

        command = UpdateReconciliationCommand(
            reconciliation_id=reconciliation.id,
            owner_id=request.user.id,
            **serializer.validated_data,
        )
        updated = self.service.update_reconciliation(command)
        output_serializer = self.get_serializer(updated)
        return Response(output_serializer.data)

    @action(detail=True, methods=["post"])
    def complete(self, request, pk=None):
        reconciliation = self.get_object()
        command = CompleteReconciliationCommand(
            reconciliation_id=reconciliation.id,
            owner_id=request.user.id,
        )
        completed = self.service.complete_reconciliation(command)
        serializer = self.get_serializer(completed)
        return Response(serializer.data)


class ReportingViewSet(viewsets.ViewSet):
    """Financial reporting viewset."""

    def __init__(self, **kwargs):
        super().__init__(**kwargs)
        self.service = ReportingService()

    @action(detail=False, methods=["get"])
    def net_worth(self, request):
        as_of = request.query_params.get("as_of")
        functional_currency = request.query_params.get("functional_currency", "USD")

        query = GetNetWorthQuery(
            owner_id=request.user.id,
            as_of=date.fromisoformat(as_of) if as_of else None,
            functional_currency=functional_currency,
        )
        net_worth = self.service.get_net_worth(query)
        serializer = NetWorthSerializer(net_worth)
        return Response(serializer.data)

    @action(detail=False, methods=["get"])
    def cash_flow(self, request):
        start_date = request.query_params.get("start_date")
        end_date = request.query_params.get("end_date")
        group_by = request.query_params.get("group_by", "month")

        if not start_date or not end_date:
            return Response({"error": "start_date and end_date are required"}, status=status.HTTP_400_BAD_REQUEST)

        query = GetCashFlowQuery(
            owner_id=request.user.id,
            start_date=date.fromisoformat(start_date),
            end_date=date.fromisoformat(end_date),
            group_by=group_by,
        )
        cash_flow = self.service.get_cash_flow(query)
        serializer = CashFlowSerializer(cash_flow)
        return Response(serializer.data)

    @action(detail=False, methods=["get"])
    def spending_by_category(self, request):
        start_date = request.query_params.get("start_date")
        end_date = request.query_params.get("end_date")
        category_type = request.query_params.get("category_type")

        if not start_date or not end_date:
            return Response({"error": "start_date and end_date are required"}, status=status.HTTP_400_BAD_REQUEST)

        query = GetSpendingByCategoryQuery(
            owner_id=request.user.id,
            start_date=date.fromisoformat(start_date),
            end_date=date.fromisoformat(end_date),
            category_type=category_type,
        )
        spending = self.service.get_spending_by_category(query)
        serializer = SpendingByCategorySerializer(spending)
        return Response(serializer.data)