"""Finance API serializers."""
from __future__ import annotations
from rest_framework import serializers
from decimal import Decimal
from modules.finance.application.dtos import (
    AccountDTO,
    PayeeDTO,
    CategoryDTO,
    JournalEntryDTO,
    TransactionDTO,
    ExchangeRateDTO,
    BudgetDTO,
    BudgetPerformanceDTO,
    RecurringTransactionDTO,
    ReconciliationDTO,
    NetWorthDTO,
    CashFlowDTO,
    SpendingByCategoryDTO,
)
from modules.finance.application.commands import *
from modules.finance.domain.enums import (
    AccountType,
    TransactionCategory,
    JournalEntryStatus,
    BudgetPeriod,
    ExchangeRateProvider,
    RecurringTransactionStatus,
    ReconciliationStatus,
)


class EnumChoiceField(serializers.ChoiceField):
    """ChoiceField that also serializes DTO enum members as their value.

    Finance DTOs keep enum instances (``use_enum_values=False``) while
    model instances carry the raw string; plain ChoiceField returns the
    enum object untouched. Same pattern as goals serializers.
    """

    def to_representation(self, value):
        return super().to_representation(getattr(value, "value", value))


class _AreaAliasMixin(serializers.Serializer):
    """Accept ``area`` as alias of ``area_id`` on write payloads."""
    area = serializers.UUIDField(required=False, allow_null=True)
    area_id = serializers.UUIDField(required=False, allow_null=True)

    def validate(self, attrs):
        attrs = super().validate(attrs) if hasattr(super(), "validate") else attrs
        if "area" in attrs:
            area = attrs.pop("area")
            attrs.setdefault("area_id", area)
        return attrs


class _AreaReadMixin(serializers.Serializer):
    area = serializers.UUIDField(source="area_id", read_only=True,
                                 allow_null=True)
    area_id = serializers.UUIDField(required=False, allow_null=True)
    area_name = serializers.CharField(read_only=True, required=False,
                                      allow_null=True)
    area_color = serializers.CharField(read_only=True, required=False,
                                       allow_null=True)


class AccountSerializer(_AreaReadMixin):
    id = serializers.UUIDField(read_only=True)
    owner_id = serializers.UUIDField(read_only=True)
    name = serializers.CharField(max_length=200)
    account_type = EnumChoiceField(choices=AccountType.choices())
    currency_code = serializers.CharField(max_length=3, default="IRR")
    current_balance = serializers.DecimalField(max_digits=20, decimal_places=2, read_only=True)
    functional_currency_code = serializers.CharField(max_length=3, default="IRR")
    functional_balance = serializers.DecimalField(max_digits=20, decimal_places=2, read_only=True)
    institution = serializers.CharField(max_length=200, required=False, allow_blank=True)
    account_number = serializers.CharField(max_length=50, required=False, allow_blank=True)
    description = serializers.CharField(required=False, allow_blank=True)
    is_active = serializers.BooleanField(default=True)
    is_hidden = serializers.BooleanField(default=False)
    sort_order = serializers.IntegerField(default=0)
    last_synced = serializers.DateTimeField(read_only=True)
    created_at = serializers.DateTimeField(read_only=True)
    updated_at = serializers.DateTimeField(read_only=True)


class CreateAccountSerializer(_AreaAliasMixin):
    name = serializers.CharField(max_length=200)
    account_type = EnumChoiceField(choices=AccountType.choices())
    currency_code = serializers.CharField(max_length=3, default="IRR")
    initial_balance = serializers.DecimalField(max_digits=20, decimal_places=2, default=Decimal("0"))
    institution = serializers.CharField(max_length=200, required=False, allow_blank=True)
    account_number = serializers.CharField(max_length=50, required=False, allow_blank=True)
    description = serializers.CharField(required=False, allow_blank=True)
    functional_currency_code = serializers.CharField(max_length=3, default="IRR")


class UpdateAccountSerializer(_AreaAliasMixin):
    name = serializers.CharField(max_length=200, required=False)
    account_type = EnumChoiceField(choices=AccountType.choices(), required=False)
    institution = serializers.CharField(max_length=200, required=False, allow_blank=True)
    account_number = serializers.CharField(max_length=50, required=False, allow_blank=True)
    description = serializers.CharField(required=False, allow_blank=True)
    is_active = serializers.BooleanField(required=False)
    is_hidden = serializers.BooleanField(required=False)
    sort_order = serializers.IntegerField(required=False)


class PayeeSerializer(serializers.Serializer):
    id = serializers.UUIDField(read_only=True)
    owner_id = serializers.UUIDField(read_only=True)
    name = serializers.CharField(max_length=200)
    email = serializers.EmailField(required=False, allow_blank=True)
    phone = serializers.CharField(max_length=50, required=False, allow_blank=True)
    address = serializers.CharField(required=False, allow_blank=True)
    notes = serializers.CharField(required=False, allow_blank=True)
    is_active = serializers.BooleanField(default=True)
    contact_id = serializers.UUIDField(required=False, allow_null=True)
    created_at = serializers.DateTimeField(read_only=True)
    updated_at = serializers.DateTimeField(read_only=True)


class CreatePayeeSerializer(serializers.Serializer):
    # Payee = Contact (10): {contact_id} alone derives name/email/phone.
    name = serializers.CharField(max_length=200, required=False, allow_blank=True, default="")
    contact_id = serializers.UUIDField(required=False, allow_null=True)
    email = serializers.EmailField(required=False, allow_blank=True)
    phone = serializers.CharField(max_length=50, required=False, allow_blank=True)
    address = serializers.CharField(required=False, allow_blank=True)
    notes = serializers.CharField(required=False, allow_blank=True)


class CategorySerializer(_AreaReadMixin):
    # List/create/update serialize CategoryDTOs (``parent_id`` plus a
    # nested ``children`` list of DTOs) while retrieve serializes the
    # model instance (``parent`` FK, ``children`` related manager).
    # Read ``parent`` from the ``parent_id`` attname both shapes carry
    # -- the old field looked for a ``parent`` attribute the DTO does
    # not have, so it was always null/missing -- and render children
    # recursively instead of expecting a list of dicts, which crashed
    # as soon as children were populated.
    id = serializers.UUIDField(read_only=True)
    owner_id = serializers.UUIDField(read_only=True)
    name = serializers.CharField(max_length=100)
    category_type = EnumChoiceField(choices=TransactionCategory.choices())
    parent = serializers.UUIDField(
        source="parent_id", read_only=True, allow_null=True
    )
    color = serializers.CharField(max_length=7, default="#6366f1")
    icon = serializers.CharField(max_length=50, required=False, allow_blank=True)
    is_active = serializers.BooleanField(default=True)
    sort_order = serializers.IntegerField(default=0)
    children = serializers.SerializerMethodField()
    created_at = serializers.DateTimeField(read_only=True)
    updated_at = serializers.DateTimeField(read_only=True)

    def get_children(self, obj):
        children = getattr(obj, "children", None)
        if children is None:
            return []
        if hasattr(children, "all"):
            # Model instance: match the DTO path, which only nests
            # active children.
            children = children.filter(is_active=True, is_deleted=False)
        return [
            child if isinstance(child, dict) else CategorySerializer(child).data
            for child in children
        ]


class CreateCategorySerializer(_AreaAliasMixin):
    name = serializers.CharField(max_length=100)
    category_type = EnumChoiceField(choices=TransactionCategory.choices())
    parent_id = serializers.UUIDField(required=False, allow_null=True)
    color = serializers.CharField(max_length=7, default="#6366f1")
    icon = serializers.CharField(max_length=50, required=False, allow_blank=True)
    is_active = serializers.BooleanField(default=True)
    sort_order = serializers.IntegerField(default=0)


class JournalEntryLineSerializer(serializers.Serializer):
    id = serializers.UUIDField(read_only=True)
    account_id = serializers.UUIDField()
    account_name = serializers.CharField(read_only=True)
    debit = serializers.DecimalField(max_digits=20, decimal_places=2, default=Decimal("0"))
    credit = serializers.DecimalField(max_digits=20, decimal_places=2, default=Decimal("0"))
    description = serializers.CharField(max_length=500, required=False, allow_blank=True)


class JournalEntrySerializer(serializers.Serializer):
    id = serializers.UUIDField(read_only=True)
    owner_id = serializers.UUIDField(read_only=True)
    entry_number = serializers.CharField(max_length=50, read_only=True)
    date = serializers.DateField()
    description = serializers.CharField(max_length=500)
    status = EnumChoiceField(choices=JournalEntryStatus.choices())
    functional_currency_code = serializers.CharField(max_length=3, default="IRR")
    reference_id = serializers.UUIDField(required=False, allow_null=True)
    reference_type = serializers.CharField(max_length=50, required=False, allow_blank=True)
    posted_at = serializers.DateTimeField(read_only=True)
    reversed_at = serializers.DateTimeField(read_only=True)
    reversal_reason = serializers.CharField(read_only=True)
    lines = JournalEntryLineSerializer(many=True)
    total_debits = serializers.DecimalField(max_digits=20, decimal_places=2, read_only=True)
    total_credits = serializers.DecimalField(max_digits=20, decimal_places=2, read_only=True)
    is_balanced = serializers.BooleanField(read_only=True)
    created_at = serializers.DateTimeField(read_only=True)
    updated_at = serializers.DateTimeField(read_only=True)


class CreateJournalEntrySerializer(serializers.Serializer):
    entry_number = serializers.CharField(max_length=50, required=False)
    date = serializers.DateField()
    description = serializers.CharField(max_length=500)
    functional_currency_code = serializers.CharField(max_length=3, default="IRR")
    lines = JournalEntryLineSerializer(many=True)
    reference_id = serializers.UUIDField(required=False, allow_null=True)
    reference_type = serializers.CharField(max_length=50, required=False, allow_blank=True)


class PostJournalEntrySerializer(serializers.Serializer):
    entry_id = serializers.UUIDField()


class ReverseJournalEntrySerializer(serializers.Serializer):
    entry_id = serializers.UUIDField(required=False)
    reason = serializers.CharField(max_length=500)
    reversal_date = serializers.DateField(required=False, allow_null=True)


class TransactionSerializer(_AreaReadMixin):
    id = serializers.UUIDField(read_only=True)
    owner_id = serializers.UUIDField(read_only=True)
    account_id = serializers.UUIDField()
    account_name = serializers.CharField(read_only=True)
    category_id = serializers.UUIDField(required=False, allow_null=True)
    category_name = serializers.CharField(read_only=True)
    payee_id = serializers.UUIDField(required=False, allow_null=True)
    payee_name = serializers.CharField(read_only=True)
    amount = serializers.DecimalField(max_digits=20, decimal_places=2)
    currency_code = serializers.CharField(max_length=3, default="IRR")
    transaction_type = EnumChoiceField(choices=TransactionCategory.choices())
    date = serializers.DateField()
    description = serializers.CharField(max_length=500, required=False, allow_blank=True)
    notes = serializers.CharField(required=False, allow_blank=True)
    reference_id = serializers.UUIDField(required=False, allow_null=True)
    reference_type = serializers.CharField(max_length=50, required=False, allow_blank=True)
    journal_entry_id = serializers.UUIDField(read_only=True)
    is_reconciled = serializers.BooleanField(read_only=True)
    reconciled_at = serializers.DateTimeField(read_only=True)
    paired_transaction_id = serializers.UUIDField(read_only=True)
    project_id = serializers.UUIDField(required=False, allow_null=True)
    goal_id = serializers.UUIDField(required=False, allow_null=True)
    contact_id = serializers.UUIDField(required=False, allow_null=True)
    recurring_template_id = serializers.UUIDField(required=False, allow_null=True)
    payee_contact_id = serializers.UUIDField(required=False, allow_null=True)
    created_at = serializers.DateTimeField(read_only=True)
    updated_at = serializers.DateTimeField(read_only=True)


class CreateTransactionSerializer(_AreaAliasMixin):
    account_id = serializers.UUIDField()
    amount = serializers.DecimalField(max_digits=20, decimal_places=2)
    currency_code = serializers.CharField(max_length=3, default="IRR")
    transaction_type = EnumChoiceField(choices=TransactionCategory.choices())
    date = serializers.DateField()
    category_id = serializers.UUIDField(required=False, allow_null=True)
    payee_id = serializers.UUIDField(required=False, allow_null=True)
    description = serializers.CharField(max_length=500, required=False, allow_blank=True)
    notes = serializers.CharField(required=False, allow_blank=True)
    reference_id = serializers.UUIDField(required=False, allow_null=True)
    reference_type = serializers.CharField(max_length=50, required=False, allow_blank=True)
    project_id = serializers.UUIDField(required=False, allow_null=True)
    goal_id = serializers.UUIDField(required=False, allow_null=True)
    contact_id = serializers.UUIDField(required=False, allow_null=True)


class CreateIncomeSerializer(_AreaAliasMixin):
    account_id = serializers.UUIDField()
    amount = serializers.DecimalField(max_digits=20, decimal_places=2)
    currency_code = serializers.CharField(max_length=3, default="IRR")
    date = serializers.DateField()
    category_id = serializers.UUIDField(required=False, allow_null=True)
    payee_id = serializers.UUIDField(required=False, allow_null=True)
    description = serializers.CharField(max_length=500, required=False, allow_blank=True)
    project_id = serializers.UUIDField(required=False, allow_null=True)
    goal_id = serializers.UUIDField(required=False, allow_null=True)
    contact_id = serializers.UUIDField(required=False, allow_null=True)


class CreateExpenseSerializer(_AreaAliasMixin):
    account_id = serializers.UUIDField()
    amount = serializers.DecimalField(max_digits=20, decimal_places=2)
    currency_code = serializers.CharField(max_length=3, default="IRR")
    date = serializers.DateField()
    category_id = serializers.UUIDField(required=False, allow_null=True)
    payee_id = serializers.UUIDField(required=False, allow_null=True)
    description = serializers.CharField(max_length=500, required=False, allow_blank=True)
    project_id = serializers.UUIDField(required=False, allow_null=True)
    goal_id = serializers.UUIDField(required=False, allow_null=True)
    contact_id = serializers.UUIDField(required=False, allow_null=True)


class CreateTransferSerializer(serializers.Serializer):
    from_account_id = serializers.UUIDField()
    to_account_id = serializers.UUIDField()
    amount = serializers.DecimalField(max_digits=20, decimal_places=2)
    currency_code = serializers.CharField(max_length=3, default="IRR")
    date = serializers.DateField()
    description = serializers.CharField(max_length=500, required=False, allow_blank=True)
    fee = serializers.DecimalField(max_digits=20, decimal_places=2, default=Decimal("0"))
    fee_currency_code = serializers.CharField(max_length=3, required=False, allow_null=True)


class ReconcileTransactionSerializer(serializers.Serializer):
    transaction_id = serializers.UUIDField()


class ExchangeRateSerializer(serializers.Serializer):
    id = serializers.UUIDField(read_only=True)
    owner_id = serializers.UUIDField(read_only=True)
    from_currency_code = serializers.CharField(max_length=3)
    to_currency_code = serializers.CharField(max_length=3)
    rate = serializers.DecimalField(max_digits=20, decimal_places=6)
    provider = EnumChoiceField(choices=ExchangeRateProvider.choices())
    date = serializers.DateField()
    is_active = serializers.BooleanField(default=True)
    created_at = serializers.DateTimeField(read_only=True)
    updated_at = serializers.DateTimeField(read_only=True)


class CreateExchangeRateSerializer(serializers.Serializer):
    from_currency_code = serializers.CharField(max_length=3)
    to_currency_code = serializers.CharField(max_length=3)
    rate = serializers.DecimalField(max_digits=20, decimal_places=6)
    date = serializers.DateField()
    provider = EnumChoiceField(choices=ExchangeRateProvider.choices(), default=ExchangeRateProvider.MANUAL.value)


class BudgetSerializer(_AreaReadMixin):
    id = serializers.UUIDField(read_only=True)
    owner_id = serializers.UUIDField(read_only=True)
    name = serializers.CharField(max_length=200)
    category_id = serializers.UUIDField(required=False, allow_null=True)
    category_name = serializers.CharField(read_only=True)
    amount = serializers.DecimalField(max_digits=20, decimal_places=2)
    currency_code = serializers.CharField(max_length=3, default="IRR")
    period = EnumChoiceField(choices=BudgetPeriod.choices())
    period_start = serializers.DateField()
    period_end = serializers.DateField()
    is_active = serializers.BooleanField(default=True)
    rollover = serializers.BooleanField(default=False)
    alert_threshold = serializers.DecimalField(max_digits=3, decimal_places=2, default=Decimal("0.80"))
    description = serializers.CharField(required=False, allow_blank=True)
    goal_id = serializers.UUIDField(required=False, allow_null=True)
    project_id = serializers.UUIDField(required=False, allow_null=True)
    spent = serializers.DecimalField(max_digits=20, decimal_places=2, required=False, allow_null=True)
    remaining = serializers.DecimalField(max_digits=20, decimal_places=2, required=False, allow_null=True)
    percent_used = serializers.FloatField(required=False, allow_null=True)
    funding_status = serializers.CharField(read_only=True, required=False)
    alert = serializers.BooleanField(read_only=True, required=False)
    created_at = serializers.DateTimeField(read_only=True)
    updated_at = serializers.DateTimeField(read_only=True)


class CreateBudgetSerializer(_AreaAliasMixin):
    name = serializers.CharField(max_length=200)
    amount = serializers.DecimalField(max_digits=20, decimal_places=2)
    currency_code = serializers.CharField(max_length=3, default="IRR")
    period = EnumChoiceField(choices=BudgetPeriod.choices(), default=BudgetPeriod.MONTHLY.value)
    period_start = serializers.DateField()
    period_end = serializers.DateField()
    category_id = serializers.UUIDField(required=False, allow_null=True)
    is_active = serializers.BooleanField(default=True)
    rollover = serializers.BooleanField(default=False)
    alert_threshold = serializers.DecimalField(max_digits=3, decimal_places=2, default=Decimal("0.80"))
    description = serializers.CharField(required=False, allow_blank=True)
    goal_id = serializers.UUIDField(required=False, allow_null=True)
    project_id = serializers.UUIDField(required=False, allow_null=True)


class BudgetPerformanceSerializer(serializers.Serializer):
    budget = BudgetSerializer()
    spent = serializers.DecimalField(max_digits=20, decimal_places=2)
    remaining = serializers.DecimalField(max_digits=20, decimal_places=2)
    percentage_used = serializers.DecimalField(max_digits=5, decimal_places=2)
    is_over_budget = serializers.BooleanField()
    is_near_limit = serializers.BooleanField()
    transactions = TransactionSerializer(many=True)


class RecurringTransactionSerializer(serializers.Serializer):
    id = serializers.UUIDField(read_only=True)
    owner_id = serializers.UUIDField(read_only=True)
    name = serializers.CharField(max_length=200)
    account_id = serializers.UUIDField()
    account_name = serializers.CharField(read_only=True)
    category_id = serializers.UUIDField(required=False, allow_null=True)
    payee_id = serializers.UUIDField(required=False, allow_null=True)
    amount = serializers.DecimalField(max_digits=20, decimal_places=2)
    currency_code = serializers.CharField(max_length=3, default="IRR")
    transaction_type = EnumChoiceField(choices=TransactionCategory.choices())
    frequency = serializers.CharField(max_length=100)
    next_date = serializers.DateField()
    end_date = serializers.DateField(required=False, allow_null=True)
    description = serializers.CharField(max_length=500, required=False, allow_blank=True)
    status = EnumChoiceField(choices=RecurringTransactionStatus.choices())
    last_generated = serializers.DateField(required=False, allow_null=True)
    last_error = serializers.CharField(read_only=True)
    project_id = serializers.UUIDField(required=False, allow_null=True)
    goal_id = serializers.UUIDField(required=False, allow_null=True)
    contact_id = serializers.UUIDField(required=False, allow_null=True)
    created_at = serializers.DateTimeField(read_only=True)
    updated_at = serializers.DateTimeField(read_only=True)


class CreateRecurringTransactionSerializer(serializers.Serializer):
    name = serializers.CharField(max_length=200)
    account_id = serializers.UUIDField()
    amount = serializers.DecimalField(max_digits=20, decimal_places=2)
    currency_code = serializers.CharField(max_length=3, default="IRR")
    transaction_type = EnumChoiceField(choices=TransactionCategory.choices())
    frequency = serializers.CharField(max_length=100)
    next_date = serializers.DateField()
    category_id = serializers.UUIDField(required=False, allow_null=True)
    payee_id = serializers.UUIDField(required=False, allow_null=True)
    end_date = serializers.DateField(required=False, allow_null=True)
    description = serializers.CharField(max_length=500, required=False, allow_blank=True)
    status = EnumChoiceField(choices=RecurringTransactionStatus.choices(), default=RecurringTransactionStatus.ACTIVE.value)
    project_id = serializers.UUIDField(required=False, allow_null=True)
    goal_id = serializers.UUIDField(required=False, allow_null=True)
    contact_id = serializers.UUIDField(required=False, allow_null=True)


class ReconciliationSerializer(serializers.Serializer):
    id = serializers.UUIDField(read_only=True)
    owner_id = serializers.UUIDField(read_only=True)
    account_id = serializers.UUIDField()
    account_name = serializers.CharField(read_only=True)
    statement_date = serializers.DateField()
    statement_balance = serializers.DecimalField(max_digits=20, decimal_places=2)
    calculated_balance = serializers.DecimalField(max_digits=20, decimal_places=2)
    difference = serializers.DecimalField(max_digits=20, decimal_places=2)
    status = EnumChoiceField(choices=ReconciliationStatus.choices())
    reconciled_at = serializers.DateTimeField(read_only=True)
    notes = serializers.CharField(required=False, allow_blank=True)
    is_balanced = serializers.BooleanField(read_only=True)
    created_at = serializers.DateTimeField(read_only=True)
    updated_at = serializers.DateTimeField(read_only=True)


class CreateReconciliationSerializer(serializers.Serializer):
    account_id = serializers.UUIDField()
    statement_date = serializers.DateField()
    statement_balance = serializers.DecimalField(max_digits=20, decimal_places=2)
    notes = serializers.CharField(required=False, allow_blank=True)


class NetWorthSerializer(serializers.Serializer):
    owner_id = serializers.UUIDField(read_only=True)
    total_assets = serializers.DecimalField(max_digits=20, decimal_places=2)
    total_liabilities = serializers.DecimalField(max_digits=20, decimal_places=2)
    net_worth = serializers.DecimalField(max_digits=20, decimal_places=2)
    functional_currency = serializers.CharField(max_length=3)
    as_of = serializers.DateField()
    accounts = AccountSerializer(many=True)


class CashFlowPointSerializer(serializers.Serializer):
    period = serializers.CharField()
    income = serializers.DecimalField(max_digits=20, decimal_places=2)
    expenses = serializers.DecimalField(max_digits=20, decimal_places=2)
    net = serializers.DecimalField(max_digits=20, decimal_places=2)
    currency_code = serializers.CharField(max_length=3)


class CashFlowSerializer(serializers.Serializer):
    owner_id = serializers.UUIDField(read_only=True)
    start_date = serializers.DateField()
    end_date = serializers.DateField()
    group_by = serializers.CharField()
    points = CashFlowPointSerializer(many=True)
    total_income = serializers.DecimalField(max_digits=20, decimal_places=2)
    total_expenses = serializers.DecimalField(max_digits=20, decimal_places=2)
    net_cash_flow = serializers.DecimalField(max_digits=20, decimal_places=2)
    currency_code = serializers.CharField(max_length=3)


class CategorySpendingSerializer(serializers.Serializer):
    category_id = serializers.UUIDField()
    category_name = serializers.CharField()
    category_type = EnumChoiceField(choices=TransactionCategory.choices())
    amount = serializers.DecimalField(max_digits=20, decimal_places=2)
    currency_code = serializers.CharField(max_length=3)
    transaction_count = serializers.IntegerField()
    percentage = serializers.DecimalField(max_digits=5, decimal_places=2)


class SpendingByCategorySerializer(serializers.Serializer):
    owner_id = serializers.UUIDField(read_only=True)
    start_date = serializers.DateField()
    end_date = serializers.DateField()
    items = CategorySpendingSerializer(many=True)
    total = serializers.DecimalField(max_digits=20, decimal_places=2)
    currency_code = serializers.CharField(max_length=3)

class UpdateTransactionSerializer(_AreaAliasMixin):
    """Writable fields for PATCH/PUT transactions (UpdateTransactionCommand).

    Reusing CreateTransactionSerializer here fed account_id/currency_code/
    reference_* into a command that does not accept them (TypeError 500).
    """

    amount = serializers.DecimalField(max_digits=20, decimal_places=2, required=False)
    transaction_type = EnumChoiceField(choices=TransactionCategory.choices(), required=False)
    date = serializers.DateField(required=False)
    category_id = serializers.UUIDField(required=False, allow_null=True)
    payee_id = serializers.UUIDField(required=False, allow_null=True)
    description = serializers.CharField(max_length=500, required=False, allow_blank=True)
    notes = serializers.CharField(required=False, allow_blank=True)
    project_id = serializers.UUIDField(required=False, allow_null=True)
    goal_id = serializers.UUIDField(required=False, allow_null=True)
    contact_id = serializers.UUIDField(required=False, allow_null=True)


class UpdateJournalEntrySerializer(serializers.Serializer):
    date = serializers.DateField(required=False)
    description = serializers.CharField(max_length=500, required=False)
    functional_currency_code = serializers.CharField(max_length=3, required=False)
    reference_id = serializers.UUIDField(required=False, allow_null=True)
    reference_type = serializers.CharField(max_length=50, required=False, allow_blank=True)


class UpdateExchangeRateSerializer(serializers.Serializer):
    from_currency_code = serializers.CharField(max_length=3, required=False)
    to_currency_code = serializers.CharField(max_length=3, required=False)
    rate = serializers.DecimalField(max_digits=20, decimal_places=6, required=False)
    date = serializers.DateField(required=False)
    provider = EnumChoiceField(choices=ExchangeRateProvider.choices(), required=False)
    is_active = serializers.BooleanField(required=False)
