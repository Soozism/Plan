"""Finance infrastructure models."""
from __future__ import annotations
import uuid
from decimal import Decimal
from django.db import models
from django.conf import settings
from django.utils import timezone
from shared.database.models import BaseModel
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


class FinancialAccount(BaseModel):
    """Financial account model."""

    owner = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name="financial_accounts",
    )
    name = models.CharField(max_length=200)
    account_type = models.CharField(
        max_length=20,
        choices=AccountType.choices(),
        default=AccountType.CHECKING.value,
    )
    currency_code = models.CharField(max_length=3, default="IRR")
    current_balance = models.DecimalField(
        max_digits=20, decimal_places=2, default=Decimal("0")
    )
    institution = models.CharField(max_length=200, blank=True)
    account_number = models.CharField(max_length=50, blank=True)
    description = models.TextField(blank=True)
    is_active = models.BooleanField(default=True)
    is_hidden = models.BooleanField(default=False)
    sort_order = models.IntegerField(default=0)
    # Multi-currency: store balance in functional currency too
    functional_currency_code = models.CharField(max_length=3, default="IRR")
    functional_balance = models.DecimalField(
        max_digits=20, decimal_places=2, default=Decimal("0")
    )
    last_synced = models.DateTimeField(null=True, blank=True)
    area = models.ForeignKey(
        "core.Area", on_delete=models.SET_NULL, null=True, blank=True,
        related_name="financial_accounts",
    )

    class Meta:
        db_table = "finance_accounts"
        ordering = ["sort_order", "name"]
        indexes = [
            models.Index(fields=["owner", "account_type"]),
            models.Index(fields=["owner", "currency_code"]),
            models.Index(fields=["owner", "is_active"]),
            models.Index(fields=["owner", "area"]),
        ]

    def __str__(self):
        return f"{self.name} ({self.currency_code})"

    def get_balance(self) -> Decimal:
        return self.current_balance

    def update_balance(self, amount: Decimal) -> None:
        self.current_balance += amount
        self.save(update_fields=["current_balance", "updated_at"])


class Payee(BaseModel):
    """Payee/Counterparty model."""

    owner = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name="payees",
    )
    name = models.CharField(max_length=200)
    email = models.EmailField(blank=True)
    phone = models.CharField(max_length=50, blank=True)
    address = models.TextField(blank=True)
    notes = models.TextField(blank=True)
    is_active = models.BooleanField(default=True)
    # Phase 2 (10): Payee = Contact unification (optional real FK;
    # creating a payee with contact_id links, never duplicates).
    contact = models.ForeignKey(
        "people.Contact", on_delete=models.SET_NULL, null=True,
        blank=True, related_name="payees")

    class Meta:
        db_table = "finance_payees"
        ordering = ["name"]
        indexes = [
            models.Index(fields=["owner", "name"]),
        ]

    def __str__(self):
        return self.name


class Category(BaseModel):
    """Financial category model."""

    owner = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name="finance_categories",
    )
    name = models.CharField(max_length=100)
    category_type = models.CharField(
        max_length=20,
        choices=TransactionCategory.choices(),
        default=TransactionCategory.EXPENSE.value,
    )
    parent = models.ForeignKey(
        "self",
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name="children",
    )
    color = models.CharField(max_length=7, default="#6366f1")
    icon = models.CharField(max_length=50, blank=True)
    is_active = models.BooleanField(default=True)
    sort_order = models.IntegerField(default=0)
    tags = models.ManyToManyField(
        "core.Tag", related_name="finance_categories", blank=True)
    legacy_tags = models.ManyToManyField(
        "database.Tag", related_name="finance_categories_legacy", blank=True)
    area = models.ForeignKey(
        "core.Area", on_delete=models.SET_NULL, null=True, blank=True,
        related_name="finance_categories",
    )

    class Meta:
        db_table = "finance_categories"
        unique_together = [["owner", "parent", "name"]]
        ordering = ["sort_order", "name"]
        indexes = [
            models.Index(fields=["owner", "category_type", "is_active"]),
            models.Index(fields=["owner", "parent"]),
            models.Index(fields=["owner", "area"]),
        ]

    def __str__(self):
        return f"{self.name} ({self.category_type})"

    def get_ancestors(self):
        ancestors = []
        current = self.parent
        while current:
            ancestors.append(current)
            current = current.parent
        return ancestors

    def get_descendants(self):
        descendants = []
        for child in self.children.all():
            descendants.append(child)
            descendants.extend(child.get_descendants())
        return descendants


class JournalEntry(BaseModel):
    """Journal entry model for double-entry accounting."""

    owner = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name="journal_entries",
    )
    entry_number = models.CharField(max_length=50, unique=True)
    date = models.DateField(db_index=True)
    description = models.CharField(max_length=500)
    status = models.CharField(
        max_length=20,
        choices=JournalEntryStatus.choices(),
        default=JournalEntryStatus.DRAFT.value,
    )
    functional_currency_code = models.CharField(max_length=3, default="IRR")
    reference_id = models.UUIDField(null=True, blank=True)
    reference_type = models.CharField(max_length=50, blank=True)
    posted_at = models.DateTimeField(null=True, blank=True)
    reversed_at = models.DateTimeField(null=True, blank=True)
    reversal_reason = models.TextField(blank=True)
    reversed_entry = models.ForeignKey(
        "self",
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name="reversal_of",
    )

    class Meta:
        db_table = "finance_journal_entries"
        ordering = ["-date", "-created_at"]
        indexes = [
            models.Index(fields=["owner", "date"]),
            models.Index(fields=["owner", "status"]),
            models.Index(fields=["owner", "entry_number"]),
            models.Index(fields=["reference_id", "reference_type"]),
        ]

    def __str__(self):
        return f"JE-{self.entry_number}: {self.description}"

    def is_posted(self) -> bool:
        return self.status == JournalEntryStatus.POSTED.value

    @property
    def is_reversed(self) -> bool:
        return self.status == JournalEntryStatus.REVERSED.value

    def post(self) -> None:
        if self.status != JournalEntryStatus.DRAFT.value:
            raise ValueError(f"Cannot post entry with status {self.status}")
        self.status = JournalEntryStatus.POSTED.value
        self.posted_at = timezone.now()
        self.save(update_fields=["status", "posted_at", "updated_at"])

    def reverse(self, reason: str, reversal_date=None) -> "JournalEntry":
        if self.status != JournalEntryStatus.POSTED.value:
            raise ValueError(f"Cannot reverse entry with status {self.status}")

        # Create reversal lines
        reversal_lines = []
        for line in self.lines.all():
            reversal_lines.append(
                JournalEntryLine(
                    owner=self.owner,
                    journal_entry=None,  # Will set after creation
                    account=line.account,
                    debit=line.credit,
                    credit=line.debit,
                    description=f"Reversal: {line.description}",
                )
            )

        from django.utils import timezone as dj_timezone
        reversal = JournalEntry.objects.create(
            owner=self.owner,
            entry_number=f"{self.entry_number}-R",
            date=reversal_date or timezone.now().date(),
            description=f"Reversal of {self.entry_number}: {reason}",
            functional_currency_code=self.functional_currency_code,
            reference_id=self.id,
            reference_type="reversal",
            status=JournalEntryStatus.POSTED.value,
            posted_at=dj_timezone.now(),
        )

        for rline in reversal_lines:
            rline.journal_entry = reversal
            rline.save()

        self.status = JournalEntryStatus.REVERSED.value
        self.reversed_at = dj_timezone.now()
        self.reversal_reason = reason
        self.reversed_entry = reversal
        self.save(update_fields=["status", "reversed_at", "reversal_reason", "reversed_entry", "updated_at"])

        return reversal

    def void(self, reason: str) -> None:
        if self.status not in (JournalEntryStatus.DRAFT.value, JournalEntryStatus.POSTED.value):
            raise ValueError(f"Cannot void entry with status {self.status}")
        self.status = JournalEntryStatus.VOIDED.value
        self.save(update_fields=["status", "updated_at"])


class JournalEntryLine(BaseModel):
    """Journal entry line model."""

    owner = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name="journal_entry_lines",
    )
    journal_entry = models.ForeignKey(
        JournalEntry,
        on_delete=models.CASCADE,
        related_name="lines",
    )
    account = models.ForeignKey(
        FinancialAccount,
        on_delete=models.PROTECT,
        related_name="journal_lines",
    )
    debit = models.DecimalField(max_digits=20, decimal_places=2, default=Decimal("0"))
    credit = models.DecimalField(max_digits=20, decimal_places=2, default=Decimal("0"))
    description = models.CharField(max_length=500, blank=True)

    class Meta:
        db_table = "finance_journal_entry_lines"
        ordering = ["created_at"]
        indexes = [
            models.Index(fields=["owner", "account"]),
        ]

    def __str__(self):
        if self.debit > 0:
            return f"Dr {self.debit} - {self.account}"
        return f"Cr {self.credit} - {self.account}"

    @property
    def net_amount(self) -> Decimal:
        return self.debit - self.credit


class Transaction(BaseModel):
    """Transaction model (income, expense, transfer)."""

    owner = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name="transactions",
    )
    account = models.ForeignKey(
        FinancialAccount,
        on_delete=models.PROTECT,
        related_name="transactions",
    )
    category = models.ForeignKey(
        Category,
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name="transactions",
    )
    payee = models.ForeignKey(
        Payee,
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name="transactions",
    )
    amount = models.DecimalField(max_digits=20, decimal_places=2)
    currency_code = models.CharField(max_length=3, default="IRR")
    transaction_type = models.CharField(
        max_length=20,
        choices=TransactionCategory.choices(),
        default=TransactionCategory.EXPENSE.value,
    )
    date = models.DateField(db_index=True)
    description = models.CharField(max_length=500, blank=True)
    notes = models.TextField(blank=True)
    reference_id = models.UUIDField(null=True, blank=True)
    reference_type = models.CharField(max_length=50, blank=True)
    journal_entry = models.ForeignKey(
        JournalEntry,
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name="transactions",
    )
    is_reconciled = models.BooleanField(default=False)
    reconciled_at = models.DateTimeField(null=True, blank=True)
    # For transfers: the paired transaction
    # Phase 2 (10): money attached to project/goal/person (real FKs;
    # funds/involves Links are also written for the relations graph).
    project = models.ForeignKey(
        "projects.Project", on_delete=models.SET_NULL, null=True,
        blank=True, related_name="transactions")
    goal = models.ForeignKey(
        "goals.Goal", on_delete=models.SET_NULL, null=True, blank=True,
        related_name="transactions")
    contact = models.ForeignKey(
        "people.Contact", on_delete=models.SET_NULL, null=True,
        blank=True, related_name="transactions")
    area = models.ForeignKey(
        "core.Area", on_delete=models.SET_NULL, null=True, blank=True,
        related_name="transactions")
    recurring_template = models.ForeignKey(
        "RecurringTransaction", on_delete=models.SET_NULL, null=True,
        blank=True, related_name="generated_transactions")
    paired_transaction = models.ForeignKey(
        "self",
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name="pair_of",
    )

    class Meta:
        db_table = "finance_transactions"
        ordering = ["-date", "-created_at"]
        indexes = [
            models.Index(fields=["owner", "date"]),
            models.Index(fields=["owner", "account", "date"]),
            models.Index(fields=["owner", "category"]),
            models.Index(fields=["owner", "payee"]),
            models.Index(fields=["owner", "transaction_type"]),
            models.Index(fields=["owner", "is_reconciled"]),
            models.Index(fields=["reference_id", "reference_type"]),
            models.Index(fields=["owner", "area"]),
        ]

    def __str__(self):
        return f"{self.transaction_type}: {self.amount} {self.currency_code}"

    def to_money(self):
        from shared.domain.value_objects import Money, Currency
        currency = Currency(code=self.currency_code, name="", symbol="")
        return Money(amount=self.amount, currency=currency)


class ExchangeRate(BaseModel):
    """Exchange rate model."""

    owner = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name="exchange_rates",
    )
    from_currency_code = models.CharField(max_length=3)
    to_currency_code = models.CharField(max_length=3)
    rate = models.DecimalField(max_digits=20, decimal_places=6)
    provider = models.CharField(
        max_length=30,
        choices=ExchangeRateProvider.choices(),
        default=ExchangeRateProvider.MANUAL.value,
    )
    date = models.DateField(db_index=True)
    is_active = models.BooleanField(default=True)

    class Meta:
        db_table = "finance_exchange_rates"
        unique_together = [["owner", "from_currency_code", "to_currency_code", "date"]]
        ordering = ["-date"]
        indexes = [
            models.Index(fields=["owner", "from_currency_code", "to_currency_code", "date"]),
        ]

    def __str__(self):
        return f"1 {self.from_currency_code} = {self.rate} {self.to_currency_code}"


class Budget(BaseModel):
    """Budget model."""

    owner = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name="budgets",
    )
    name = models.CharField(max_length=200)
    category = models.ForeignKey(
        Category,
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name="budgets",
    )
    amount = models.DecimalField(max_digits=20, decimal_places=2)
    currency_code = models.CharField(max_length=3, default="IRR")
    period = models.CharField(
        max_length=20,
        choices=BudgetPeriod.choices(),
        default=BudgetPeriod.MONTHLY.value,
    )
    period_start = models.DateField()
    period_end = models.DateField()
    is_active = models.BooleanField(default=True)
    rollover = models.BooleanField(default=False)
    alert_threshold = models.DecimalField(max_digits=3, decimal_places=2, default=Decimal("0.80"))
    description = models.TextField(blank=True)
    area = models.ForeignKey(
        "core.Area", on_delete=models.SET_NULL, null=True, blank=True,
        related_name="budgets",
    )
    # Phase 2 (10/12): envelope attached to goal/project (KR source).
    goal = models.ForeignKey(
        "goals.Goal", on_delete=models.SET_NULL, null=True, blank=True,
        related_name="budgets")
    project = models.ForeignKey(
        "projects.Project", on_delete=models.SET_NULL, null=True,
        blank=True, related_name="budgets")

    class Meta:
        db_table = "finance_budgets"
        ordering = ["-period_start"]
        indexes = [
            models.Index(fields=["owner", "period_start", "period_end"]),
            models.Index(fields=["owner", "category"]),
            models.Index(fields=["owner", "is_active"]),
        ]

    def __str__(self):
        return f"{self.name}: {self.amount} {self.currency_code}"


class RecurringTransaction(BaseModel):
    """Recurring transaction model."""

    owner = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name="recurring_transactions",
    )
    name = models.CharField(max_length=200)
    account = models.ForeignKey(
        FinancialAccount,
        on_delete=models.PROTECT,
        related_name="recurring_transactions",
    )
    category = models.ForeignKey(
        Category,
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name="recurring_transactions",
    )
    payee = models.ForeignKey(
        Payee,
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name="recurring_transactions",
    )
    amount = models.DecimalField(max_digits=20, decimal_places=2)
    currency_code = models.CharField(max_length=3, default="IRR")
    transaction_type = models.CharField(
        max_length=20,
        choices=TransactionCategory.choices(),
        default=TransactionCategory.EXPENSE.value,
    )
    frequency = models.CharField(max_length=100)  # RRULE string
    next_date = models.DateField(db_index=True)
    end_date = models.DateField(null=True, blank=True)
    description = models.CharField(max_length=500, blank=True)
    status = models.CharField(
        max_length=20,
        choices=RecurringTransactionStatus.choices(),
        default=RecurringTransactionStatus.ACTIVE.value,
    )
    last_generated = models.DateField(null=True, blank=True)
    last_error = models.TextField(blank=True)
    # Phase 2 (55): template links copied to generated transactions.
    project = models.ForeignKey(
        "projects.Project", on_delete=models.SET_NULL, null=True,
        blank=True, related_name="recurring_transactions")
    goal = models.ForeignKey(
        "goals.Goal", on_delete=models.SET_NULL, null=True, blank=True,
        related_name="recurring_transactions")
    contact = models.ForeignKey(
        "people.Contact", on_delete=models.SET_NULL, null=True,
        blank=True, related_name="recurring_transactions")

    class Meta:
        db_table = "finance_recurring_transactions"
        ordering = ["next_date"]
        indexes = [
            models.Index(fields=["owner", "status", "next_date"]),
            models.Index(fields=["owner", "account"]),
        ]

    def __str__(self):
        return f"{self.name} ({self.frequency})"


class Reconciliation(BaseModel):
    """Account reconciliation model."""

    owner = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name="reconciliations",
    )
    account = models.ForeignKey(
        FinancialAccount,
        on_delete=models.CASCADE,
        related_name="reconciliations",
    )
    statement_date = models.DateField()
    statement_balance = models.DecimalField(max_digits=20, decimal_places=2)
    calculated_balance = models.DecimalField(max_digits=20, decimal_places=2, default=Decimal("0"))
    difference = models.DecimalField(max_digits=20, decimal_places=2, default=Decimal("0"))
    status = models.CharField(
        max_length=20,
        choices=ReconciliationStatus.choices(),
        default=ReconciliationStatus.UNRECONCILED.value,
    )
    reconciled_at = models.DateTimeField(null=True, blank=True)
    notes = models.TextField(blank=True)

    class Meta:
        db_table = "finance_reconciliations"
        unique_together = [["owner", "account", "statement_date"]]
        ordering = ["-statement_date"]
        indexes = [
            models.Index(fields=["owner", "account", "statement_date"]),
        ]

    def __str__(self):
        return f"Reconciliation {self.account} - {self.statement_date}"

    @property
    def is_balanced(self) -> bool:
        return self.difference == 0


class Envelope(BaseModel):
    """Phase 3 (50-53): YNAB-style envelope goal.

    Kinds: ``refill`` (top up to target every Jalali month),
    ``save_by`` (save target by a Jalali/Gregorian date),
    ``sinking`` (irregular known expense, same math as save_by),
    ``debt_payoff`` (pay target down by date). Balance is computed
    from EnvelopeEntry rows, never stored. ``monthly_share`` is the
    auto-computed Jalali-monthly funding amount unless overridden.
    """

    name = models.CharField(max_length=200)
    kind = models.CharField(
        max_length=20, default="save_by", db_index=True,
        choices=[("refill", "Refill monthly"), ("save_by", "Save by date"),
                 ("sinking", "Sinking fund"),
                 ("debt_payoff", "Debt payoff")])
    target_amount = models.DecimalField(
        max_digits=20, decimal_places=2, default=Decimal("0"))
    currency_code = models.CharField(max_length=3, default="IRR")
    refill_amount = models.DecimalField(
        max_digits=20, decimal_places=2, null=True, blank=True)
    save_by_date = models.DateField(null=True, blank=True)
    monthly_share_override = models.DecimalField(
        max_digits=20, decimal_places=2, null=True, blank=True)
    area = models.ForeignKey(
        "core.Area", on_delete=models.SET_NULL, null=True, blank=True,
        related_name="envelopes")
    goal = models.ForeignKey(
        "goals.Goal", on_delete=models.SET_NULL, null=True, blank=True,
        related_name="envelopes")
    key_result = models.ForeignKey(
        "goals.KeyResult", on_delete=models.SET_NULL, null=True,
        blank=True, related_name="envelopes")
    category = models.ForeignKey(
        Category, on_delete=models.SET_NULL, null=True, blank=True,
        related_name="envelopes")
    is_active = models.BooleanField(default=True, db_index=True)
    sort_order = models.IntegerField(default=0)
    # Jalali "YYYY-MM" of the last auto-created funding task (51).
    last_funding_task_month = models.CharField(max_length=7, blank=True)

    class Meta:
        db_table = "finance_envelopes"
        ordering = ["sort_order", "name"]
        indexes = [models.Index(fields=["owner", "is_active", "kind"])]

    def __str__(self):
        return self.name


class EnvelopeEntry(BaseModel):
    """Signed ledger row for an envelope (allocation +, spend -,
    cover pair, refill +). Zero-based accounting reads these sums."""

    envelope = models.ForeignKey(
        Envelope, on_delete=models.CASCADE, related_name="entries")
    amount = models.DecimalField(max_digits=20, decimal_places=2)
    kind = models.CharField(
        max_length=20, default="allocation", db_index=True,
        choices=[("allocation", "Allocation"), ("spend", "Spend"),
                 ("cover_in", "Cover in"), ("cover_out", "Cover out"),
                 ("refill", "Refill"), ("adjustment", "Adjustment")])
    date = models.DateField(db_index=True)
    transaction = models.ForeignKey(
        Transaction, on_delete=models.SET_NULL, null=True, blank=True,
        related_name="envelope_entries")
    note = models.CharField(max_length=500, blank=True)

    class Meta:
        db_table = "finance_envelope_entries"
        ordering = ["-date", "-created_at"]
        indexes = [models.Index(fields=["owner", "envelope", "date"])]

    def __str__(self):
        return f"{self.envelope} {self.kind} {self.amount}"
