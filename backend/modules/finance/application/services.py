"""Finance application services."""
from __future__ import annotations
from datetime import date, datetime
from decimal import Decimal, ROUND_HALF_UP
from typing import Optional, List
import uuid
from django.db import transaction as db_transaction
from django.utils import timezone
from django.db import models
from shared.application.services import ApplicationService, ReadOnlyService
from shared.domain.exceptions import ValidationError, NotFoundError, ConflictError
from modules.finance.domain.enums import (
    AccountType,
    TransactionCategory,
    JournalEntryStatus,
    BudgetPeriod,
    ExchangeRateProvider,
    RecurringTransactionStatus,
    ReconciliationStatus,
)
from modules.finance.domain.exceptions import (
    AccountNotFoundError,
    InsufficientFundsError,
    JournalEntryImbalanceError,
    ImmutableLedgerError,
    ExchangeRateNotFoundError,
    BudgetExceededError,
    ReconciliationError,
    AccountNotEmptyError,
    CurrencyMismatchError,
    TransferError,
)
from modules.finance.infrastructure.repositories import (
    FinancialAccountRepository,
    PayeeRepository,
    CategoryRepository,
    JournalEntryRepository,
    JournalEntryLineRepository,
    TransactionRepository,
    ExchangeRateRepository,
    BudgetRepository,
    RecurringTransactionRepository,
    ReconciliationRepository,
)
from modules.finance.application.commands import *
from modules.finance.application.queries import *
from modules.finance.application.dtos import *


def _to_enum(enum_cls, value):
    """Convert a stored value to ``enum_cls``.

    Tolerates legacy rows where ``str(enum_member)`` (e.g.
    ``"ReconciliationStatus.UNRECONCILED"``) was stored instead of the
    enum value, because some model defaults used the member itself.
    """
    if isinstance(value, enum_cls):
        return value
    if isinstance(value, str) and "." in value:
        member = value.rsplit(".", 1)[-1]
        if member in enum_cls.__members__:
            return enum_cls[member]
    return enum_cls(value)


def _validate_area(owner_id, area_id):
    """Area must belong to the owner (else 400, finance pattern)."""
    if area_id:
        from modules.core.infrastructure.models import Area
        if not Area.objects.filter(
                id=area_id, owner_id=owner_id, is_deleted=False).exists():
            raise ValidationError("Area not found")


def _area_dto_fields(obj):
    area = getattr(obj, "area", None) if getattr(obj, "area_id", None) else None
    return {
        "area_id": getattr(obj, "area_id", None),
        "area_name": getattr(area, "name", None),
        "area_color": getattr(area, "color", None),
    }


class AccountService(ApplicationService):
    """Financial account service."""

    def __init__(self):
        super().__init__()
        self.account_repo = FinancialAccountRepository()
        self.txn_repo = TransactionRepository()

    def create_account(self, command: CreateAccountCommand) -> AccountDTO:
        from modules.finance.infrastructure.models import FinancialAccount
        from shared.domain.value_objects import Currency

        currency = Currency(code=command.currency_code, name="", symbol="")
        functional_currency = Currency(code=command.functional_currency_code, name="", symbol="")

        _validate_area(command.owner_id, getattr(command, "area_id", None))
        with db_transaction.atomic():
            account = FinancialAccount.objects.create(
                owner_id=command.owner_id,
                name=command.name,
                account_type=command.account_type.value,
                currency_code=command.currency_code,
                current_balance=command.initial_balance,
                functional_currency_code=command.functional_currency_code,
                functional_balance=command.initial_balance,
                institution=command.institution,
                account_number=command.account_number,
                description=command.description,
                area_id=getattr(command, "area_id", None),
            )

        self._record_event("account_created", {"account_id": str(account.id), "name": account.name})
        return self._account_to_dto(account)

    def update_account(self, command: UpdateAccountCommand) -> AccountDTO:
        account = self.account_repo.get_by_id(command.account_id, command.owner_id)
        if not account:
            raise AccountNotFoundError(str(command.account_id))

        if command.name is not None:
            account.name = command.name
        if command.account_type is not None:
            account.account_type = command.account_type.value
        if command.institution is not None:
            account.institution = command.institution
        if command.account_number is not None:
            account.account_number = command.account_number
        if command.description is not None:
            account.description = command.description
        if command.is_active is not None:
            account.is_active = command.is_active
        if command.is_hidden is not None:
            account.is_hidden = command.is_hidden
        if command.sort_order is not None:
            account.sort_order = command.sort_order
        if "area_id" in (getattr(command, "fields_set", frozenset()) or frozenset()) \
                or getattr(command, "area_id", None) is not None:
            _validate_area(command.owner_id, command.area_id)
            account.area_id = command.area_id

        account.save()
        self._record_event("account_updated", {"account_id": str(account.id)})
        return self._account_to_dto(account)

    def delete_account(self, command: DeleteAccountCommand) -> None:
        account = self.account_repo.get_by_id(command.account_id, command.owner_id)
        if not account:
            raise AccountNotFoundError(str(command.account_id))

        if account.current_balance != 0 and not command.force:
            raise AccountNotEmptyError(str(account.id), str(account.current_balance))

        # Check for transactions
        txn_count = self.txn_repo.model.objects.filter(account=account).count()
        if txn_count > 0 and not command.force:
            raise ConflictError(f"Account has {txn_count} transactions. Use force=True to delete.")

        from django.db.models import ProtectedError
        try:
            account.hard_delete()
        except ProtectedError:
            raise ConflictError(
                "Account is referenced by transactions or journal lines "
                "and cannot be deleted."
            )
        self._record_event("account_deleted", {"account_id": str(command.account_id)})

    def get_account(self, query: GetAccountQuery) -> AccountDTO:
        account = self.account_repo.get_by_id(query.account_id, query.owner_id)
        if not account:
            raise AccountNotFoundError(str(query.account_id))
        return self._account_to_dto(account)

    def list_accounts(self, query: ListAccountsQuery) -> AccountListResponse:
        filters = {}
        if query.account_type:
            filters["account_type"] = query.account_type.value
        if query.currency_code:
            filters["currency_code"] = query.currency_code
        if query.is_active is not None:
            filters["is_active"] = query.is_active
        if not query.include_hidden:
            filters["is_hidden"] = False
        if getattr(query, "area_id", None):
            filters["area_id"] = query.area_id

        items, total = self.account_repo.list(query.owner_id, filters=filters)
        return AccountListResponse(
            items=[self._account_to_dto(a) for a in items],
            total=total,
            page=1,
            page_size=total,
            total_pages=1,
        )

    def get_balance(self, query: GetAccountBalanceQuery) -> Money:
        account = self.account_repo.get_by_id(query.account_id, query.owner_id)
        if not account:
            raise AccountNotFoundError(str(query.account_id))

        if query.as_of:
            # Calculate balance as of date using journal entries
            from modules.finance.infrastructure.repositories import JournalEntryLineRepository
            line_repo = JournalEntryLineRepository()
            balance = line_repo.get_account_balance(query.owner_id, query.account_id, query.as_of)
            from shared.domain.value_objects import Currency, Money
            currency = Currency(code=account.currency_code, name="", symbol="")
            return Money(amount=balance, currency=currency)

        from shared.domain.value_objects import Currency, Money
        currency = Currency(code=account.currency_code, name="", symbol="")
        return Money(amount=account.current_balance, currency=currency)

    def _account_to_dto(self, account) -> AccountDTO:
        return AccountDTO(
            id=account.id,
            owner_id=account.owner_id,
            name=account.name,
            account_type=_to_enum(AccountType, account.account_type),
            currency_code=account.currency_code,
            current_balance=account.current_balance,
            functional_currency_code=account.functional_currency_code,
            functional_balance=account.functional_balance,
            institution=account.institution,
            account_number=account.account_number,
            description=account.description,
            is_active=account.is_active,
            is_hidden=account.is_hidden,
            sort_order=account.sort_order,
            **_area_dto_fields(account),
            last_synced=account.last_synced,
            created_at=account.created_at,
            updated_at=account.updated_at,
        )


class PayeeService(ApplicationService):
    """Payee service."""

    def __init__(self):
        super().__init__()
        self.payee_repo = PayeeRepository()

    def create_payee(self, command: CreatePayeeCommand) -> PayeeDTO:
        from modules.finance.infrastructure.models import Payee

        name, email, phone, address = (command.name, command.email,
                                       command.phone, command.address)
        if getattr(command, "contact_id", None):
            from modules.people.infrastructure.models import Contact
            contact = Contact.objects.filter(
                id=command.contact_id, owner_id=command.owner_id,
                is_deleted=False).first()
            if not contact:
                raise ValidationError("Contact not found")
            existing = Payee.objects.filter(
                owner_id=command.owner_id, contact=contact,
                is_deleted=False).first()
            if existing:
                return self._payee_to_dto(existing)
            name = name or contact.display_name
            email = email or contact.email
            phone = phone or contact.phone
            address = address or contact.address
        if not name:
            raise ValidationError("Payee name or contact_id is required")
        payee = Payee.objects.create(
            owner_id=command.owner_id,
            name=name,
            email=email,
            phone=phone,
            address=address,
            notes=command.notes,
            contact_id=getattr(command, "contact_id", None),
        )
        self._record_event("payee_created", {"payee_id": str(payee.id), "name": payee.name})
        return self._payee_to_dto(payee)

    def update_payee(self, command: UpdatePayeeCommand) -> PayeeDTO:
        payee = self.payee_repo.get_by_id(command.payee_id, command.owner_id)
        if not payee:
            raise NotFoundError("Payee not found")

        if command.name is not None:
            payee.name = command.name
        if command.email is not None:
            payee.email = command.email
        if command.phone is not None:
            payee.phone = command.phone
        if command.address is not None:
            payee.address = command.address
        if command.notes is not None:
            payee.notes = command.notes
        if command.is_active is not None:
            payee.is_active = command.is_active
        if getattr(command, "contact_id", None) is not None:
            payee.contact_id = command.contact_id

        payee.save()
        self._record_event("payee_updated", {"payee_id": str(payee.id)})
        return self._payee_to_dto(payee)

    def get_payee(self, query: GetPayeeQuery) -> PayeeDTO:
        payee = self.payee_repo.get_by_id(query.payee_id, query.owner_id)
        if not payee:
            raise NotFoundError("Payee not found")
        return self._payee_to_dto(payee)

    def list_payees(self, query: ListPayeesQuery) -> PayeeListResponse:
        if query.search:
            items = self.payee_repo.search(query.owner_id, query.search)
            total = len(items)
        else:
            filters = {}
            if query.is_active is not None:
                filters["is_active"] = query.is_active
            items, total = self.payee_repo.list(query.owner_id, filters=filters)

        return PayeeListResponse(
            items=[self._payee_to_dto(p) for p in items],
            total=total,
            page=1,
            page_size=total,
            total_pages=1,
        )

    def _payee_to_dto(self, payee) -> PayeeDTO:
        return PayeeDTO(
            id=payee.id,
            owner_id=payee.owner_id,
            name=payee.name,
            email=payee.email,
            phone=payee.phone,
            address=payee.address,
            notes=payee.notes,
            is_active=payee.is_active,
            contact_id=getattr(payee, "contact_id", None),
            created_at=payee.created_at,
            updated_at=payee.updated_at,
        )


class CategoryService(ApplicationService):
    """Financial category service."""

    def __init__(self):
        super().__init__()
        self.category_repo = CategoryRepository()

    def create_category(self, command: CreateCategoryCommand) -> CategoryDTO:
        from modules.finance.infrastructure.models import Category

        if command.parent_id and not self.category_repo.get_by_id(
            command.parent_id, command.owner_id
        ):
            raise ValidationError("Parent category not found")

        # unique_together(owner, parent, name) does not fire when parent
        # is NULL, so enforce duplicates explicitly.
        if Category.objects.filter(
            owner_id=command.owner_id,
            parent_id=command.parent_id,
            name=command.name,
            is_deleted=False,
        ).exists():
            raise ConflictError(
                f"Category '{command.name}' already exists"
            )

        _validate_area(command.owner_id, getattr(command, "area_id", None))
        category = Category.objects.create(
            owner_id=command.owner_id,
            name=command.name,
            category_type=command.category_type.value,
            parent_id=command.parent_id,
            color=command.color,
            icon=command.icon,
            is_active=command.is_active,
            sort_order=command.sort_order,
            area_id=getattr(command, "area_id", None),
        )
        self._record_event("category_created", {"category_id": str(category.id), "name": category.name})
        return self._category_to_dto(category)

    def update_category(self, command: UpdateCategoryCommand) -> CategoryDTO:
        category = self.category_repo.get_by_id(command.category_id, command.owner_id)
        if not category:
            raise NotFoundError("Category not found")

        if command.name is not None:
            category.name = command.name
        if command.category_type is not None:
            category.category_type = command.category_type.value
        if command.parent_id is not None:
            if str(command.parent_id) == str(category.id):
                raise ValidationError("Category cannot be its own parent")
            if not self.category_repo.get_by_id(command.parent_id, command.owner_id):
                raise ValidationError("Parent category not found")
            # Reject cycles: parent must not be a descendant.
            ancestor = self.category_repo.get_by_id(command.parent_id, command.owner_id)
            while ancestor is not None:
                if str(ancestor.id) == str(category.id):
                    raise ValidationError("Category parent would create a cycle")
                ancestor = (
                    self.category_repo.get_by_id(ancestor.parent_id, command.owner_id)
                    if ancestor.parent_id else None
                )
            category.parent_id = command.parent_id
        if command.color is not None:
            category.color = command.color
        if command.icon is not None:
            category.icon = command.icon
        if command.is_active is not None:
            category.is_active = command.is_active
        if command.sort_order is not None:
            category.sort_order = command.sort_order
        if "area_id" in (getattr(command, "fields_set", frozenset()) or frozenset()) \
                or getattr(command, "area_id", None) is not None:
            _validate_area(command.owner_id, command.area_id)
            category.area_id = command.area_id

        category.save()
        self._record_event("category_updated", {"category_id": str(category.id)})
        return self._category_to_dto(category)

    def get_category(self, query: GetCategoryQuery) -> CategoryDTO:
        category = self.category_repo.get_by_id(query.category_id, query.owner_id)
        if not category:
            raise NotFoundError("Category not found")
        return self._category_to_dto(category)

    def list_categories(self, query: ListCategoriesQuery) -> CategoryListResponse:
        filters = {}
        if query.category_type:
            filters["category_type"] = query.category_type.value
        if query.parent_id:
            filters["parent_id"] = query.parent_id
        elif not query.include_children and not getattr(query, "area_id", None):
            # An area filter must not hide child categories in that area.
            filters["parent__isnull"] = True
        if getattr(query, "area_id", None):
            filters["area_id"] = query.area_id
        if query.is_active is not None:
            filters["is_active"] = query.is_active

        items, total = self.category_repo.list(query.owner_id, filters=filters)
        return CategoryListResponse(
            items=[self._category_to_dto(c) for c in items],
            total=total,
            page=1,
            page_size=total,
            total_pages=1,
        )

    def _category_to_dto(self, category) -> CategoryDTO:
        children = []
        if hasattr(category, "children"):
            children = [self._category_to_dto(c) for c in category.children.all() if c.is_active and not c.is_deleted]
        return CategoryDTO(
            id=category.id,
            owner_id=category.owner_id,
            name=category.name,
            category_type=_to_enum(TransactionCategory, category.category_type),
            parent_id=category.parent_id,
            color=category.color,
            icon=category.icon,
            is_active=category.is_active,
            sort_order=category.sort_order,
            **_area_dto_fields(category),
            created_at=category.created_at,
            updated_at=category.updated_at,
            children=children,
        )


class JournalEntryService(ApplicationService):
    """Journal entry service."""

    def __init__(self):
        super().__init__()
        self.je_repo = JournalEntryRepository()
        self.line_repo = JournalEntryLineRepository()
        self.account_repo = FinancialAccountRepository()

    def create_journal_entry(self, command: CreateJournalEntryCommand) -> JournalEntryDTO:
        from modules.finance.infrastructure.models import JournalEntry, JournalEntryLine
        from modules.finance.domain.value_objects import JournalLine

        lines = command.lines or []
        if not lines:
            raise ValidationError("Journal entry requires at least one line")
        for line in lines:
            if not self.account_repo.get_by_id(line.get("account_id"), command.owner_id):
                raise ValidationError("Journal line account not found")

        # Validate lines balance
        total_debits = sum(Decimal(str(line.get("debit", 0))) for line in lines)
        total_credits = sum(Decimal(str(line.get("credit", 0))) for line in lines)

        if total_debits != total_credits:
            raise JournalEntryImbalanceError(str(total_debits), str(total_credits))

        with db_transaction.atomic():
            entry = JournalEntry.objects.create(
                owner_id=command.owner_id,
                entry_number=command.entry_number or f"JE-{uuid.uuid4().hex[:12].upper()}",
                date=command.date,
                description=command.description,
                functional_currency_code=command.functional_currency_code,
                reference_id=command.reference_id,
                reference_type=command.reference_type,
                status=JournalEntryStatus.DRAFT.value,
            )

            for line_data in lines:
                JournalEntryLine.objects.create(
                    owner_id=command.owner_id,
                    journal_entry=entry,
                    account_id=line_data["account_id"],
                    debit=Decimal(str(line_data.get("debit", 0))),
                    credit=Decimal(str(line_data.get("credit", 0))),
                    description=line_data.get("description", ""),
                )

        self._record_event("journal_entry_created", {"entry_id": str(entry.id), "entry_number": entry.entry_number})
        return self._entry_to_dto(entry)

    def post_journal_entry(self, command: PostJournalEntryCommand) -> JournalEntryDTO:
        entry = self.je_repo.get_by_id(command.entry_id, command.owner_id)
        if not entry:
            raise NotFoundError("Journal entry not found")

        # Validate balance
        lines = self.line_repo.get_for_entry(command.entry_id)
        total_debits = sum(line.debit for line in lines)
        total_credits = sum(line.credit for line in lines)

        if total_debits != total_credits:
            raise JournalEntryImbalanceError(str(total_debits), str(total_credits))

        # Post the entry
        entry.post()

        # Update account balances
        for line in lines:
            account = line.account
            if line.debit > 0:
                account.update_balance(line.debit)
            elif line.credit > 0:
                account.update_balance(-line.credit)

        self._record_event("journal_entry_posted", {"entry_id": str(entry.id), "entry_number": entry.entry_number})
        return self._entry_to_dto(entry)

    def reverse_journal_entry(self, command: ReverseJournalEntryCommand) -> JournalEntryDTO:
        entry = self.je_repo.get_by_id(command.entry_id, command.owner_id)
        if not entry:
            raise NotFoundError("Journal entry not found")

        if entry.status != JournalEntryStatus.POSTED.value:
            raise ValidationError(f"Cannot reverse entry with status {entry.status}")

        reversal = entry.reverse(command.reason, command.reversal_date)
        self._record_event("journal_entry_reversed", {"entry_id": str(entry.id), "reversal_id": str(reversal.id)})
        return self._entry_to_dto(reversal)

    def void_journal_entry(self, command: VoidJournalEntryCommand) -> JournalEntryDTO:
        entry = self.je_repo.get_by_id(command.entry_id, command.owner_id)
        if not entry:
            raise NotFoundError("Journal entry not found")

        if entry.status not in (JournalEntryStatus.DRAFT.value, JournalEntryStatus.POSTED.value):
            raise ValidationError(f"Cannot void entry with status {entry.status}")

        entry.void(command.reason)
        self._record_event("journal_entry_voided", {"entry_id": str(entry.id)})
        return self._entry_to_dto(entry)

    def update_journal_entry(self, command: UpdateJournalEntryCommand) -> JournalEntryDTO:
        entry = self.je_repo.get_by_id(command.entry_id, command.owner_id)
        if not entry:
            raise NotFoundError("Journal entry not found")
        if entry.status != JournalEntryStatus.DRAFT.value:
            raise ImmutableLedgerError("update", "journal entry", str(entry.id))
        if command.date is not None:
            entry.date = command.date
        if command.description is not None:
            entry.description = command.description
        if command.functional_currency_code is not None:
            entry.functional_currency_code = command.functional_currency_code.upper()
        if command.reference_id is not None:
            entry.reference_id = command.reference_id
        if command.reference_type is not None:
            entry.reference_type = command.reference_type
        entry.save()
        return self._entry_to_dto(entry)

    def get_journal_entry(self, query: GetJournalEntryQuery) -> JournalEntryDTO:
        entry = self.je_repo.get_by_id(query.entry_id, query.owner_id)
        if not entry:
            raise NotFoundError("Journal entry not found")
        return self._entry_to_dto(entry)

    def list_journal_entries(self, query: ListJournalEntriesQuery) -> JournalEntryListResponse:
        filters = {}
        if query.status:
            filters["status"] = query.status.value
        if query.start_date:
            filters["date__gte"] = query.start_date
        if query.end_date:
            filters["date__lte"] = query.end_date
        if query.reference_id:
            filters["reference_id"] = query.reference_id
        if query.reference_type:
            filters["reference_type"] = query.reference_type

        items, total = self.je_repo.list(query.owner_id, filters=filters)
        return JournalEntryListResponse(
            items=[self._entry_to_dto(e) for e in items],
            total=total,
            page=1,
            page_size=total,
            total_pages=1,
        )

    def _entry_to_dto(self, entry) -> JournalEntryDTO:
        lines = self.line_repo.get_for_entry(entry.id)
        return JournalEntryDTO(
            id=entry.id,
            owner_id=entry.owner_id,
            entry_number=entry.entry_number,
            date=entry.date,
            description=entry.description,
            status=_to_enum(JournalEntryStatus, entry.status),
            functional_currency_code=entry.functional_currency_code,
            reference_id=entry.reference_id,
            reference_type=entry.reference_type,
            posted_at=entry.posted_at,
            reversed_at=entry.reversed_at,
            reversal_reason=entry.reversal_reason,
            lines=[
                JournalEntryLineDTO(
                    id=line.id,
                    account_id=line.account_id,
                    account_name=line.account.name,
                    debit=line.debit,
                    credit=line.credit,
                    description=line.description,
                )
                for line in lines
            ],
            created_at=entry.created_at,
            updated_at=entry.updated_at,
        )


class TransactionService(ApplicationService):
    """Transaction service."""

    def __init__(self):
        super().__init__()
        self.txn_repo = TransactionRepository()
        self.account_repo = FinancialAccountRepository()
        self.je_repo = JournalEntryRepository()
        self.line_repo = JournalEntryLineRepository()
        self.category_repo = CategoryRepository()
        self.payee_repo = PayeeRepository()

    def create_transaction(self, command: CreateTransactionCommand) -> TransactionDTO:
        return self._create_transaction(
            owner_id=command.owner_id,
            account_id=command.account_id,
            amount=command.amount,
            currency_code=command.currency_code,
            transaction_type=command.transaction_type,
            date=command.date,
            category_id=command.category_id,
            payee_id=command.payee_id,
            description=command.description,
            notes=command.notes,
            reference_id=command.reference_id,
            reference_type=command.reference_type,
            project_id=command.project_id,
            goal_id=command.goal_id,
            contact_id=command.contact_id,
            area_id=getattr(command, "area_id", None),
        )

    def create_income(self, command: CreateIncomeCommand) -> TransactionDTO:
        return self._create_transaction(
            owner_id=command.owner_id,
            account_id=command.account_id,
            amount=command.amount,
            currency_code=command.currency_code,
            transaction_type=TransactionCategory.INCOME,
            date=command.date,
            category_id=command.category_id,
            payee_id=command.payee_id,
            description=command.description,
            area_id=getattr(command, "area_id", None),
            project_id=getattr(command, "project_id", None),
            goal_id=getattr(command, "goal_id", None),
            contact_id=getattr(command, "contact_id", None),
        )

    def create_expense(self, command: CreateExpenseCommand) -> TransactionDTO:
        return self._create_transaction(
            owner_id=command.owner_id,
            account_id=command.account_id,
            amount=command.amount,
            currency_code=command.currency_code,
            transaction_type=TransactionCategory.EXPENSE,
            date=command.date,
            category_id=command.category_id,
            payee_id=command.payee_id,
            description=command.description,
            area_id=getattr(command, "area_id", None),
            project_id=getattr(command, "project_id", None),
            goal_id=getattr(command, "goal_id", None),
            contact_id=getattr(command, "contact_id", None),
        )

    def create_transfer(self, command: CreateTransferCommand) -> tuple[TransactionDTO, TransactionDTO]:
        from_account = self.account_repo.get_by_id(command.from_account_id, command.owner_id)
        to_account = self.account_repo.get_by_id(command.to_account_id, command.owner_id)

        if not from_account or not to_account:
            raise AccountNotFoundError("One or both accounts not found")

        if from_account.currency_code != command.currency_code:
            raise CurrencyMismatchError(command.currency_code, from_account.currency_code, "transfer from")
        if to_account.currency_code != command.currency_code:
            raise CurrencyMismatchError(command.currency_code, to_account.currency_code, "transfer to")

        # Check sufficient funds
        if from_account.current_balance < command.amount + command.fee:
            raise InsufficientFundsError(
                str(command.from_account_id),
                str(from_account.current_balance),
                str(command.amount + command.fee),
            )

        with db_transaction.atomic():
            # Create transfer out
            from_txn = self.txn_repo.model.objects.create(
                owner_id=command.owner_id,
                account=from_account,
                amount=command.amount + command.fee,
                currency_code=command.currency_code,
                transaction_type=TransactionCategory.TRANSFER.value,
                date=command.date,
                description=command.description,
                reference_id=command.to_account_id,
                reference_type="transfer_out",
            )

            # Create transfer in
            to_txn = self.txn_repo.model.objects.create(
                owner_id=command.owner_id,
                account=to_account,
                amount=command.amount,
                currency_code=command.currency_code,
                transaction_type=TransactionCategory.TRANSFER.value,
                date=command.date,
                description=command.description,
                reference_id=command.from_account_id,
                reference_type="transfer_in",
            )

            # Link them
            from_txn.paired_transaction = to_txn
            from_txn.save(update_fields=["paired_transaction"])

            # Update balances
            from_account.update_balance(-(command.amount + command.fee))
            to_account.update_balance(command.amount)

            # The fee is already included in the from-transaction amount;
            # no separate fee transaction (one in a different currency
            # against this account would always currency-mismatch).

        self._record_event("transfer_created", {
            "from_txn_id": str(from_txn.id),
            "to_txn_id": str(to_txn.id),
            "amount": str(command.amount),
        })

        return self._txn_to_dto(from_txn), self._txn_to_dto(to_txn)

    def _create_transaction(self, **kwargs) -> TransactionDTO:
        from modules.finance.infrastructure.models import Transaction

        account = self.account_repo.get_by_id(kwargs["account_id"], kwargs["owner_id"])
        if not account:
            raise AccountNotFoundError(str(kwargs["account_id"]))

        if account.currency_code != kwargs["currency_code"]:
            raise CurrencyMismatchError(kwargs["currency_code"], account.currency_code, "transaction")

        if kwargs.get("category_id") and not self.category_repo.get_by_id(
            kwargs["category_id"], kwargs["owner_id"]
        ):
            raise ValidationError("Category not found")
        _validate_area(kwargs["owner_id"], kwargs.get("area_id"))
        if kwargs.get("payee_id") and not self.payee_repo.get_by_id(
            kwargs["payee_id"], kwargs["owner_id"]
        ):
            raise ValidationError("Payee not found")
        # Validate link targets before writing anything.
        link_targets = []
        if kwargs.get("project_id"):
            link_targets.append(("project", kwargs["project_id"], "funds"))
        if kwargs.get("goal_id"):
            link_targets.append(("goal", kwargs["goal_id"], "funds"))
        if kwargs.get("contact_id"):
            link_targets.append(("contact", kwargs["contact_id"], "involves"))
        if link_targets:
            from django.contrib.auth import get_user_model
            from modules.relations.application import registry
            owner = get_user_model().objects.get(id=kwargs["owner_id"])
            for entity_type, entity_id, _rel in link_targets:
                registry.resolve(owner, entity_type, entity_id)

        with db_transaction.atomic():
            txn = Transaction.objects.create(
                owner_id=kwargs["owner_id"],
                account=account,
                category_id=kwargs.get("category_id"),
                payee_id=kwargs.get("payee_id"),
                amount=kwargs["amount"],
                currency_code=kwargs["currency_code"],
                transaction_type=kwargs["transaction_type"].value,
                date=kwargs["date"],
                description=kwargs.get("description", ""),
                notes=kwargs.get("notes", ""),
                reference_id=kwargs.get("reference_id"),
                reference_type=kwargs.get("reference_type", ""),
                project_id=kwargs.get("project_id"),
                goal_id=kwargs.get("goal_id"),
                contact_id=kwargs.get("contact_id"),
                area_id=kwargs.get("area_id"),
                recurring_template_id=kwargs.get("recurring_template_id"),
            )

            # Update account balance
            if kwargs["transaction_type"] == TransactionCategory.INCOME:
                account.update_balance(kwargs["amount"])
            elif kwargs["transaction_type"] == TransactionCategory.EXPENSE:
                account.update_balance(-kwargs["amount"])
            # Transfers handled separately
            if link_targets:
                from django.contrib.auth import get_user_model
                from modules.relations.application import services as link_svc
                owner = get_user_model().objects.get(id=kwargs["owner_id"])
                for entity_type, entity_id, relation in link_targets:
                    link_svc.create_link(
                        owner, "transaction", txn.id,
                        entity_type, entity_id, relation)

        self._record_event("transaction_created", {"txn_id": str(txn.id), "type": kwargs["transaction_type"].value})
        return self._txn_to_dto(txn)

    def update_transaction(self, command: UpdateTransactionCommand) -> TransactionDTO:
        txn = self.txn_repo.get_by_id(command.transaction_id, command.owner_id)
        if not txn:
            raise NotFoundError("Transaction not found")

        if txn.is_reconciled:
            raise ImmutableLedgerError("update", "transaction", str(txn.id))

        old_amount = txn.amount
        old_type = txn.transaction_type
        old_reference_type = txn.reference_type

        if command.amount is not None:
            txn.amount = command.amount
        if command.transaction_type is not None:
            txn.transaction_type = command.transaction_type.value
        if command.category_id is not None:
            if not self.category_repo.get_by_id(command.category_id, command.owner_id):
                raise ValidationError("Category not found")
            txn.category_id = command.category_id
        if command.payee_id is not None:
            if not self.payee_repo.get_by_id(command.payee_id, command.owner_id):
                raise ValidationError("Payee not found")
            txn.payee_id = command.payee_id
        if command.description is not None:
            txn.description = command.description
        if command.notes is not None:
            txn.notes = command.notes
        if command.date is not None:
            txn.date = command.date
        fields_set = getattr(command, "fields_set", frozenset()) or frozenset()
        _validate_area(command.owner_id, getattr(command, "area_id", None))
        for field in ("project_id", "goal_id", "contact_id", "area_id"):
            if field in fields_set or getattr(command, field, None) is not None:
                setattr(txn, field, getattr(command, field, None))

        with db_transaction.atomic():
            txn.save()
            # Adjust the account balance by the delta of the change
            # (recomputing from journal lines zeroed it: transactions
            # do not create journal lines, and the initial balance is
            # not derivable from transactions alone).
            if command.amount is not None or command.transaction_type is not None:
                account = txn.account
                self._apply_balance_effect(
                    account, old_type, old_reference_type, old_amount, sign=-1
                )
                self._apply_balance_effect(
                    account, txn.transaction_type, txn.reference_type,
                    txn.amount, sign=1,
                )

        # Mirror attachments as links (funds/involves) for rollups.
        try:
            from django.contrib.auth import get_user_model
            from modules.relations.application import services as link_svc
            owner = get_user_model().objects.get(id=command.owner_id)
            for entity_type, entity_id, relation in (
                    ("project", txn.project_id, "funds"),
                    ("goal", txn.goal_id, "funds"),
                    ("contact", txn.contact_id, "involves")):
                if entity_id:
                    link_svc.create_link(owner, "transaction", txn.id,
                                         entity_type, entity_id, relation)
        except Exception:
            pass
        self._record_event("transaction_updated", {"txn_id": str(txn.id)})
        return self._txn_to_dto(txn)

    def reconcile_transaction(self, command: ReconcileTransactionCommand) -> TransactionDTO:
        txn = self.txn_repo.get_by_id(command.transaction_id, command.owner_id)
        if not txn:
            raise NotFoundError("Transaction not found")

        txn.is_reconciled = True
        txn.reconciled_at = timezone.now()
        txn.save(update_fields=["is_reconciled", "reconciled_at", "updated_at"])

        self._record_event("transaction_reconciled", {"txn_id": str(txn.id)})
        return self._txn_to_dto(txn)

    def unreconcile_transaction(self, command: UnreconcileTransactionCommand) -> TransactionDTO:
        txn = self.txn_repo.get_by_id(command.transaction_id, command.owner_id)
        if not txn:
            raise NotFoundError("Transaction not found")

        txn.is_reconciled = False
        txn.reconciled_at = None
        txn.save(update_fields=["is_reconciled", "reconciled_at", "updated_at"])

        self._record_event("transaction_unreconciled", {"txn_id": str(txn.id)})
        return self._txn_to_dto(txn)

    def get_transaction(self, query: GetTransactionQuery) -> TransactionDTO:
        txn = self.txn_repo.get_by_id(query.transaction_id, query.owner_id)
        if not txn:
            raise NotFoundError("Transaction not found")
        return self._txn_to_dto(txn)

    def list_transactions(self, query: ListTransactionsQuery) -> TransactionListResponse:
        from shared.pagination import PaginationParams

        filters = {}
        if query.account_id:
            filters["account_id"] = query.account_id
        if query.category_id:
            filters["category_id"] = query.category_id
        if query.payee_id:
            filters["payee_id"] = query.payee_id
        if query.transaction_type:
            filters["transaction_type"] = query.transaction_type.value
        if query.start_date:
            filters["date__gte"] = query.start_date
        if query.end_date:
            filters["date__lte"] = query.end_date
        if query.is_reconciled is not None:
            filters["is_reconciled"] = query.is_reconciled
        if query.min_amount:
            filters["amount__gte"] = query.min_amount
        if query.max_amount:
            filters["amount__lte"] = query.max_amount
        if getattr(query, "area_id", None):
            filters["area_id"] = query.area_id
        if getattr(query, "project_id", None):
            filters["project_id"] = query.project_id

        items, total = self.txn_repo.list(query.owner_id, filters=filters)
        return TransactionListResponse(
            items=[self._txn_to_dto(t) for t in items],
            total=total,
            page=1,
            page_size=total,
            total_pages=1,
        )

    def get_summary(self, query: GetTransactionSummaryQuery) -> TransactionSummaryDTO:
        totals = self.txn_repo.get_totals_for_period(
            query.owner_id, query.start_date, query.end_date,
            account_id=query.account_id, category_id=query.category_id,
        )
        # Count transactions in the same scope as the totals
        from modules.finance.infrastructure.models import Transaction
        count_qs = Transaction.objects.filter(
            owner_id=query.owner_id,
            is_deleted=False,
            date__gte=query.start_date,
            date__lte=query.end_date,
        )
        if query.account_id:
            count_qs = count_qs.filter(account_id=query.account_id)
        if query.category_id:
            count_qs = count_qs.filter(category_id=query.category_id)
        count = count_qs.count()

        currency_code = "IRR"
        if query.account_id:
            account = self.account_repo.get_by_id(query.account_id, query.owner_id)
            if account:
                currency_code = account.currency_code

        return TransactionSummaryDTO(
            total_income=totals["income"],
            total_expenses=totals["expenses"],
            net_amount=totals["net"],
            transaction_count=count,
            period_start=query.start_date,
            period_end=query.end_date,
            currency_code=currency_code,
        )

    @staticmethod
    def _apply_balance_effect(account, transaction_type, reference_type, amount, sign=1):
        """Apply (sign=1) or reverse (sign=-1) a transaction's balance effect."""
        if transaction_type == TransactionCategory.INCOME.value:
            account.update_balance(sign * amount)
        elif transaction_type == TransactionCategory.EXPENSE.value:
            account.update_balance(-sign * amount)
        elif transaction_type == TransactionCategory.TRANSFER.value:
            if reference_type == "transfer_in":
                account.update_balance(sign * amount)
            elif reference_type == "transfer_out":
                account.update_balance(-sign * amount)

    def delete_transaction(self, command: DeleteTransactionCommand) -> None:
        txn = self.txn_repo.get_by_id(command.transaction_id, command.owner_id)
        if not txn:
            raise NotFoundError("Transaction not found")
        if txn.is_reconciled:
            raise ImmutableLedgerError("delete", "transaction", str(txn.id))
        with db_transaction.atomic():
            # Deleting one side of a transfer deletes the pair, so the
            # two account balances stay consistent.
            paired = txn.paired_transaction
            if paired is None:
                paired = txn.pair_of.filter(is_deleted=False).first()
            self._apply_balance_effect(
                txn.account, txn.transaction_type, txn.reference_type,
                txn.amount, sign=-1,
            )
            txn.delete()
            if paired is not None and not paired.is_deleted:
                self._apply_balance_effect(
                    paired.account, paired.transaction_type,
                    paired.reference_type, paired.amount, sign=-1,
                )
                paired.delete()
        self._record_event("transaction_deleted", {"txn_id": str(command.transaction_id)})

    def _txn_to_dto(self, txn) -> TransactionDTO:
        category_name = None
        if txn.category:
            category_name = txn.category.name
        payee_name = None
        if txn.payee:
            payee_name = txn.payee.name

        return TransactionDTO(
            id=txn.id,
            owner_id=txn.owner_id,
            account_id=txn.account_id,
            account_name=txn.account.name,
            category_id=txn.category_id,
            category_name=category_name,
            payee_id=txn.payee_id,
            payee_name=payee_name,
            amount=txn.amount,
            currency_code=txn.currency_code,
            transaction_type=_to_enum(TransactionCategory, txn.transaction_type),
            date=txn.date,
            description=txn.description,
            notes=txn.notes,
            reference_id=txn.reference_id,
            reference_type=txn.reference_type,
            journal_entry_id=txn.journal_entry_id,
            is_reconciled=txn.is_reconciled,
            reconciled_at=txn.reconciled_at,
            paired_transaction_id=txn.paired_transaction_id,
            project_id=getattr(txn, "project_id", None),
            goal_id=getattr(txn, "goal_id", None),
            contact_id=getattr(txn, "contact_id", None),
            **_area_dto_fields(txn),
            recurring_template_id=getattr(txn, "recurring_template_id", None),
            payee_contact_id=(txn.payee.contact_id
                              if txn.payee_id else None),
            created_at=txn.created_at,
            updated_at=txn.updated_at,
        )


class ExchangeRateService(ApplicationService):
    """Exchange rate service."""

    def __init__(self):
        super().__init__()
        self.rate_repo = ExchangeRateRepository()

    def create_rate(self, command: CreateExchangeRateCommand) -> ExchangeRateDTO:
        from modules.finance.infrastructure.models import ExchangeRate

        rate = ExchangeRate.objects.create(
            owner_id=command.owner_id,
            from_currency_code=command.from_currency_code.upper(),
            to_currency_code=command.to_currency_code.upper(),
            rate=command.rate,
            provider=command.provider.value,
            date=command.date,
            is_active=True,
        )

        # Create inverse rate
        inverse_rate = (Decimal("1") / command.rate).quantize(Decimal("0.000001"))
        ExchangeRate.objects.update_or_create(
            owner_id=command.owner_id,
            from_currency_code=command.to_currency_code.upper(),
            to_currency_code=command.from_currency_code.upper(),
            date=command.date,
            defaults={
                "rate": inverse_rate,
                "provider": "manual",
                "is_active": True,
            },
        )

        self._record_event("exchange_rate_created", {"rate_id": str(rate.id)})
        return self._rate_to_dto(rate)

    def update_rate(self, command: UpdateExchangeRateCommand) -> ExchangeRateDTO:
        rate = self.rate_repo.get_by_id(command.rate_id, command.owner_id)
        if not rate:
            raise ExchangeRateNotFoundError("", "", None)
        if command.from_currency_code is not None:
            rate.from_currency_code = command.from_currency_code.upper()
        if command.to_currency_code is not None:
            rate.to_currency_code = command.to_currency_code.upper()
        if command.rate is not None:
            rate.rate = command.rate
        if command.date is not None:
            rate.date = command.date
        if command.provider is not None:
            rate.provider = command.provider.value
        if command.is_active is not None:
            rate.is_active = command.is_active
        rate.save()
        return self._rate_to_dto(rate)

    def get_rate(self, query: GetExchangeRateQuery) -> ExchangeRateDTO:
        rate = self.rate_repo.get_latest_rate(
            query.owner_id, query.from_currency_code, query.to_currency_code
        )
        if query.date:
            rate = self.rate_repo.get_rate_for_date(
                query.owner_id, query.from_currency_code, query.to_currency_code, query.date
            )

        if not rate:
            raise ExchangeRateNotFoundError(
                query.from_currency_code, query.to_currency_code,
                str(query.date) if query.date else None,
            )

        return self._rate_to_dto(rate)

    def list_rates(self, query: ListExchangeRatesQuery) -> ExchangeRateListResponse:
        filters = {}
        if query.from_currency_code:
            filters["from_currency_code"] = query.from_currency_code.upper()
        if query.to_currency_code:
            filters["to_currency_code"] = query.to_currency_code.upper()
        if query.start_date:
            filters["date__gte"] = query.start_date
        if query.end_date:
            filters["date__lte"] = query.end_date

        items, total = self.rate_repo.list(query.owner_id, filters=filters)
        return ExchangeRateListResponse(
            items=[self._rate_to_dto(r) for r in items],
            total=total,
            page=1,
            page_size=total,
            total_pages=1,
        )

    def convert(self, owner_id: uuid.UUID, amount: Decimal, from_currency: str, to_currency: str, rate_date: date = None) -> Decimal:
        rate_dto = self.get_rate(GetExchangeRateQuery(
            owner_id=owner_id,
            from_currency_code=from_currency,
            to_currency_code=to_currency,
            date=rate_date,
        ))
        return (amount * rate_dto.rate).quantize(Decimal("0.01"), rounding=ROUND_HALF_UP)

    def _rate_to_dto(self, rate) -> ExchangeRateDTO:
        return ExchangeRateDTO(
            id=rate.id,
            owner_id=rate.owner_id,
            from_currency_code=rate.from_currency_code,
            to_currency_code=rate.to_currency_code,
            rate=rate.rate,
            provider=_to_enum(ExchangeRateProvider, rate.provider),
            date=rate.date,
            is_active=rate.is_active,
            created_at=rate.created_at,
            updated_at=rate.updated_at,
        )


class BudgetService(ApplicationService):
    """Budget service."""

    def __init__(self):
        super().__init__()
        self.budget_repo = BudgetRepository()
        self.txn_repo = TransactionRepository()

    def create_budget(self, command: CreateBudgetCommand) -> BudgetDTO:
        from modules.finance.infrastructure.models import Budget

        if command.category_id and not CategoryRepository().get_by_id(
            command.category_id, command.owner_id
        ):
            raise ValidationError("Category not found")

        _validate_area(command.owner_id, command.area_id)
        budget = Budget.objects.create(
            owner_id=command.owner_id,
            name=command.name,
            category_id=command.category_id,
            area_id=command.area_id,
            amount=command.amount,
            currency_code=command.currency_code,
            period=command.period.value,
            period_start=command.period_start,
            period_end=command.period_end,
            is_active=command.is_active,
            rollover=command.rollover,
            alert_threshold=command.alert_threshold,
            description=command.description,
            goal_id=getattr(command, "goal_id", None),
            project_id=getattr(command, "project_id", None),
        )
        self._record_event("budget_created", {"budget_id": str(budget.id), "name": budget.name})
        return self._budget_to_dto(budget)

    def update_budget(self, command: UpdateBudgetCommand) -> BudgetDTO:
        budget = self.budget_repo.get_by_id(command.budget_id, command.owner_id)
        if not budget:
            raise NotFoundError("Budget not found")

        if command.name is not None:
            budget.name = command.name
        if command.amount is not None:
            budget.amount = command.amount
        if command.period_start is not None:
            budget.period_start = command.period_start
        if command.period_end is not None:
            budget.period_end = command.period_end
        if command.is_active is not None:
            budget.is_active = command.is_active
        if command.rollover is not None:
            budget.rollover = command.rollover
        if command.alert_threshold is not None:
            budget.alert_threshold = command.alert_threshold
        if command.description is not None:
            budget.description = command.description
        if command.currency_code is not None:
            budget.currency_code = command.currency_code.upper()
        if command.period is not None:
            budget.period = command.period.value
        if command.category_id is not None:
            if not CategoryRepository().get_by_id(command.category_id, command.owner_id):
                raise ValidationError("Category not found")
            budget.category_id = command.category_id
        if "area_id" in (getattr(command, "fields_set", frozenset()) or frozenset()) \
                or command.area_id is not None:
            _validate_area(command.owner_id, command.area_id)
            budget.area_id = command.area_id
        if getattr(command, "goal_id", None) is not None:
            budget.goal_id = command.goal_id
        if getattr(command, "project_id", None) is not None:
            budget.project_id = command.project_id

        budget.save()
        self._record_event("budget_updated", {"budget_id": str(budget.id)})
        return self._budget_to_dto(budget)

    def get_budget(self, query: GetBudgetQuery) -> BudgetDTO:
        budget = self.budget_repo.get_by_id(query.budget_id, query.owner_id)
        if not budget:
            raise NotFoundError("Budget not found")
        return self._budget_to_dto(budget)

    def list_budgets(self, query: ListBudgetsQuery) -> BudgetListResponse:
        filters = {}
        if query.category_id:
            filters["category_id"] = query.category_id
        if query.period:
            filters["period"] = query.period.value
        if query.period_start:
            filters["period_start__gte"] = query.period_start
        if query.period_end:
            filters["period_end__lte"] = query.period_end
        if query.is_active is not None:
            filters["is_active"] = query.is_active
        if getattr(query, "area_id", None):
            filters["area_id"] = query.area_id

        items, total = self.budget_repo.list(query.owner_id, filters=filters)
        return BudgetListResponse(
            items=[self._budget_to_dto(b) for b in items],
            total=total,
            page=1,
            page_size=total,
            total_pages=1,
        )

    def get_performance(self, query: GetBudgetPerformanceQuery) -> BudgetPerformanceDTO:
        budget = self.budget_repo.get_by_id(query.budget_id, query.owner_id)
        if not budget:
            raise NotFoundError("Budget not found")

        # Calculate spent amount
        txns = self.txn_repo.get_for_period(
            query.owner_id, budget.period_start, budget.period_end, budget.category_id, TransactionCategory.EXPENSE
        )
        spent = sum(t.amount for t in txns)

        percentage = (spent / budget.amount * 100) if budget.amount > 0 else Decimal("0")
        remaining = budget.amount - spent
        is_over = spent > budget.amount
        is_near = percentage >= (budget.alert_threshold * 100)

        return BudgetPerformanceDTO(
            budget=self._budget_to_dto(budget),
            spent=spent,
            remaining=remaining,
            percentage_used=percentage.quantize(Decimal("0.01")),
            is_over_budget=is_over,
            is_near_limit=is_near,
            transactions=[self._txn_to_dto(t) for t in txns] if query.include_transactions else [],
        )

    def _budget_to_dto(self, budget) -> BudgetDTO:
        category_name = None
        if budget.category:
            category_name = budget.category.name
        perf = {}
        try:
            from django.contrib.auth import get_user_model
            from modules.relations.application.phase2 import budget_performance
            owner = get_user_model().objects.get(id=budget.owner_id)
            perf = budget_performance(owner, budget)
        except Exception:
            perf = {}
        return BudgetDTO(
            id=budget.id,
            owner_id=budget.owner_id,
            name=budget.name,
            category_id=budget.category_id,
            category_name=category_name,
            area_id=getattr(budget, "area_id", None),
            area_name=(budget.area.name
                       if getattr(budget, "area_id", None) else None),
            area_color=(budget.area.color
                        if getattr(budget, "area_id", None) else None),
            amount=budget.amount,
            currency_code=budget.currency_code,
            period=_to_enum(BudgetPeriod, budget.period),
            period_start=budget.period_start,
            period_end=budget.period_end,
            is_active=budget.is_active,
            rollover=budget.rollover,
            alert_threshold=budget.alert_threshold,
            description=budget.description,
            goal_id=getattr(budget, "goal_id", None),
            project_id=getattr(budget, "project_id", None),
            spent=Decimal(perf["spent"]) if perf else None,
            remaining=Decimal(perf["remaining"]) if perf else None,
            percent_used=perf.get("percent_used") if perf else None,
            funding_status=perf.get("funding_status", "") if perf else "",
            alert=bool(perf.get("alert")) if perf else False,
            created_at=budget.created_at,
            updated_at=budget.updated_at,
        )

    def _txn_to_dto(self, txn) -> TransactionDTO:
        from modules.finance.application.services import TransactionService
        svc = TransactionService()
        return svc._txn_to_dto(txn)


class RecurringTransactionService(ApplicationService):
    """Recurring transaction service."""

    def __init__(self):
        super().__init__()
        self.recurring_repo = RecurringTransactionRepository()
        self.txn_svc = TransactionService()

    def create_recurring(self, command: CreateRecurringTransactionCommand) -> RecurringTransactionDTO:
        from modules.finance.infrastructure.models import RecurringTransaction

        if not FinancialAccountRepository().get_by_id(command.account_id, command.owner_id):
            raise AccountNotFoundError(str(command.account_id))
        if command.category_id and not CategoryRepository().get_by_id(
            command.category_id, command.owner_id
        ):
            raise ValidationError("Category not found")
        if command.payee_id and not PayeeRepository().get_by_id(
            command.payee_id, command.owner_id
        ):
            raise ValidationError("Payee not found")

        recurring = RecurringTransaction.objects.create(
            owner_id=command.owner_id,
            name=command.name,
            account_id=command.account_id,
            category_id=command.category_id,
            payee_id=command.payee_id,
            amount=command.amount,
            currency_code=command.currency_code,
            transaction_type=command.transaction_type.value,
            frequency=command.frequency,
            next_date=command.next_date,
            end_date=command.end_date,
            description=command.description,
            status=command.status.value,
            project_id=getattr(command, "project_id", None),
            goal_id=getattr(command, "goal_id", None),
            contact_id=getattr(command, "contact_id", None),
        )
        self._record_event("recurring_created", {"recurring_id": str(recurring.id), "name": recurring.name})
        return self._recurring_to_dto(recurring)

    def update_recurring(self, command: UpdateRecurringTransactionCommand) -> RecurringTransactionDTO:
        recurring = self.recurring_repo.get_by_id(command.recurring_id, command.owner_id)
        if not recurring:
            raise NotFoundError("Recurring transaction not found")

        if command.name is not None:
            recurring.name = command.name
        if command.amount is not None:
            recurring.amount = command.amount
        if command.frequency is not None:
            recurring.frequency = command.frequency
        if command.next_date is not None:
            recurring.next_date = command.next_date
        if command.end_date is not None:
            recurring.end_date = command.end_date
        if command.status is not None:
            recurring.status = command.status.value
        if command.description is not None:
            recurring.description = command.description
        if command.account_id is not None:
            if not FinancialAccountRepository().get_by_id(command.account_id, command.owner_id):
                raise AccountNotFoundError(str(command.account_id))
            recurring.account_id = command.account_id
        if command.category_id is not None:
            if not CategoryRepository().get_by_id(command.category_id, command.owner_id):
                raise ValidationError("Category not found")
            recurring.category_id = command.category_id
        if command.payee_id is not None:
            if not PayeeRepository().get_by_id(command.payee_id, command.owner_id):
                raise ValidationError("Payee not found")
            recurring.payee_id = command.payee_id
        if command.currency_code is not None:
            recurring.currency_code = command.currency_code.upper()
        if command.transaction_type is not None:
            recurring.transaction_type = command.transaction_type.value
        for field in ("project_id", "goal_id", "contact_id"):
            if getattr(command, field, None) is not None:
                setattr(recurring, field, getattr(command, field))

        recurring.save()
        self._record_event("recurring_updated", {"recurring_id": str(recurring.id)})
        return self._recurring_to_dto(recurring)

    def generate_due(self, command: GenerateRecurringTransactionsCommand) -> List[TransactionDTO]:
        """Catch-up generation (55): every missed occurrence up to as_of.

        Idempotent per (recurring_template, date): an existing generated
        transaction for that date is not duplicated. Generated rows carry
        recurring_template + project/goal/contact FKs and funds/involves
        links (via _create_transaction).
        """
        from dateutil.rrule import rrulestr
        from modules.finance.infrastructure.models import Transaction

        if getattr(command, "recurring_id", None):
            item = self.recurring_repo.get_by_id(
                command.recurring_id, command.owner_id)
            due_items = [item] if item else []
        else:
            due_items = self.recurring_repo.get_due(
                command.owner_id, command.as_of)
        generated = []

        for recurring in due_items:
            if recurring is None or recurring.status != "active":
                continue
            try:
                guard = 0
                while recurring.next_date <= command.as_of and guard < 366:
                    guard += 1
                    if recurring.end_date and recurring.next_date > recurring.end_date:
                        recurring.status = RecurringTransactionStatus.COMPLETED.value
                        recurring.save(update_fields=["status", "updated_at"])
                        break
                    occ_date = recurring.next_date
                    exists = Transaction.objects.filter(
                        owner_id=recurring.owner_id,
                        recurring_template=recurring, date=occ_date,
                        is_deleted=False).exists()
                    if not exists:
                        txn = self.txn_svc._create_transaction(
                            owner_id=recurring.owner_id,
                            account_id=recurring.account_id,
                            amount=recurring.amount,
                            currency_code=recurring.currency_code,
                            transaction_type=(
                                TransactionCategory.INCOME
                                if recurring.transaction_type
                                == TransactionCategory.INCOME.value
                                else TransactionCategory.EXPENSE
                            ),
                            date=occ_date,
                            category_id=recurring.category_id,
                            payee_id=recurring.payee_id,
                            description=recurring.description or recurring.name,
                            project_id=getattr(recurring, "project_id", None),
                            goal_id=getattr(recurring, "goal_id", None),
                            contact_id=getattr(recurring, "contact_id", None),
                            recurring_template_id=recurring.id,
                        )
                        generated.append(txn)
                    frequency = recurring.frequency or ""
                    if "FREQ=" not in frequency.upper():
                        frequency = f"FREQ={frequency.upper()}"
                    rule = rrulestr(
                        frequency,
                        dtstart=datetime.combine(
                            occ_date, datetime.min.time()),
                    )
                    following = rule.after(
                        datetime.combine(occ_date, datetime.min.time()))
                    if not following:
                        recurring.status = RecurringTransactionStatus.COMPLETED.value
                        recurring.last_generated = occ_date
                        recurring.save(update_fields=[
                            "status", "last_generated", "updated_at"])
                        break
                    recurring.last_generated = occ_date
                    recurring.next_date = following.date()
                    recurring.save(update_fields=[
                        "last_generated", "next_date", "updated_at"])
                if (recurring.end_date
                        and recurring.next_date > recurring.end_date
                        and recurring.status == "active"):
                    recurring.status = RecurringTransactionStatus.COMPLETED.value
                    recurring.save(update_fields=["status", "updated_at"])
            except Exception as e:
                recurring.last_error = str(e)
                recurring.save(update_fields=["last_error", "updated_at"])

        self._record_event("recurring_generated", {"count": len(generated)})
        return generated

    def get_recurring(self, query: GetRecurringTransactionQuery) -> RecurringTransactionDTO:
        recurring = self.recurring_repo.get_by_id(query.recurring_id, query.owner_id)
        if not recurring:
            raise NotFoundError("Recurring transaction not found")
        return self._recurring_to_dto(recurring)

    def list_recurring(self, query: ListRecurringTransactionsQuery) -> RecurringTransactionListResponse:
        filters = {}
        if query.status:
            filters["status"] = query.status.value
        if query.account_id:
            filters["account_id"] = query.account_id

        items, total = self.recurring_repo.list(query.owner_id, filters=filters)

        if query.is_due:
            as_of = query.as_of or date.today()
            items = [r for r in items if r.next_date <= as_of]
            total = len(items)

        return RecurringTransactionListResponse(
            items=[self._recurring_to_dto(r) for r in items],
            total=total,
            page=1,
            page_size=total,
            total_pages=1,
        )

    def _recurring_to_dto(self, recurring) -> RecurringTransactionDTO:
        return RecurringTransactionDTO(
            id=recurring.id,
            owner_id=recurring.owner_id,
            name=recurring.name,
            account_id=recurring.account_id,
            account_name=recurring.account.name,
            category_id=recurring.category_id,
            payee_id=recurring.payee_id,
            amount=recurring.amount,
            currency_code=recurring.currency_code,
            transaction_type=_to_enum(TransactionCategory, recurring.transaction_type),
            frequency=recurring.frequency,
            next_date=recurring.next_date,
            end_date=recurring.end_date,
            description=recurring.description,
            status=_to_enum(RecurringTransactionStatus, recurring.status),
            last_generated=recurring.last_generated,
            last_error=recurring.last_error,
            project_id=getattr(recurring, "project_id", None),
            goal_id=getattr(recurring, "goal_id", None),
            contact_id=getattr(recurring, "contact_id", None),
            created_at=recurring.created_at,
            updated_at=recurring.updated_at,
        )


class ReconciliationService(ApplicationService):
    """Reconciliation service."""

    def __init__(self):
        super().__init__()
        self.recon_repo = ReconciliationRepository()
        self.account_repo = FinancialAccountRepository()
        self.txn_repo = TransactionRepository()

    def create_reconciliation(self, command: CreateReconciliationCommand) -> ReconciliationDTO:
        from modules.finance.infrastructure.models import Reconciliation

        # Calculate current balance from transactions
        account = self.account_repo.get_by_id(command.account_id, command.owner_id)
        if not account:
            raise AccountNotFoundError(str(command.account_id))

        reconciliation = Reconciliation.objects.create(
            owner_id=command.owner_id,
            account=account,
            statement_date=command.statement_date,
            statement_balance=command.statement_balance,
            calculated_balance=account.current_balance,
            difference=command.statement_balance - account.current_balance,
            notes=command.notes,
        )

        self._record_event("reconciliation_created", {"reconciliation_id": str(reconciliation.id)})
        return self._reconciliation_to_dto(reconciliation)

    def complete_reconciliation(self, command: CompleteReconciliationCommand) -> ReconciliationDTO:
        reconciliation = self.recon_repo.get_by_id(command.reconciliation_id, command.owner_id)
        if not reconciliation:
            raise NotFoundError("Reconciliation not found")

        reconciliation.status = ReconciliationStatus.RECONCILED.value
        reconciliation.reconciled_at = timezone.now()
        reconciliation.save(update_fields=["status", "reconciled_at", "updated_at"])

        # Mark all transactions in period as reconciled
        self.txn_repo.model.objects.filter(
            owner_id=command.owner_id,
            account_id=reconciliation.account_id,
            date__lte=reconciliation.statement_date,
            is_reconciled=False,
        ).update(is_reconciled=True, reconciled_at=timezone.now())

        self._record_event("reconciliation_completed", {"reconciliation_id": str(reconciliation.id)})
        return self._reconciliation_to_dto(reconciliation)

    def update_reconciliation(self, command: UpdateReconciliationCommand) -> ReconciliationDTO:
        reconciliation = self.recon_repo.get_by_id(command.reconciliation_id, command.owner_id)
        if not reconciliation:
            raise NotFoundError("Reconciliation not found")

        if command.calculated_balance is not None:
            reconciliation.calculated_balance = command.calculated_balance
            reconciliation.difference = reconciliation.statement_balance - command.calculated_balance
        if command.notes is not None:
            reconciliation.notes = command.notes
        if command.account_id is not None:
            account = self.account_repo.get_by_id(command.account_id, command.owner_id)
            if not account:
                raise AccountNotFoundError(str(command.account_id))
            reconciliation.account = account
        if command.statement_date is not None:
            reconciliation.statement_date = command.statement_date
        if command.statement_balance is not None:
            reconciliation.statement_balance = command.statement_balance
            reconciliation.difference = (
                command.statement_balance - reconciliation.calculated_balance
            )

        reconciliation.save()
        self._record_event("reconciliation_updated", {"reconciliation_id": str(reconciliation.id)})
        return self._reconciliation_to_dto(reconciliation)

    def get_reconciliation(self, query: GetReconciliationQuery) -> ReconciliationDTO:
        reconciliation = self.recon_repo.get_by_id(query.reconciliation_id, query.owner_id)
        if not reconciliation:
            raise NotFoundError("Reconciliation not found")
        return self._reconciliation_to_dto(reconciliation)

    def list_reconciliations(self, query: ListReconciliationsQuery) -> ReconciliationListResponse:
        filters = {}
        if query.account_id:
            filters["account_id"] = query.account_id
        if query.status:
            filters["status"] = query.status.value
        if query.start_date:
            filters["statement_date__gte"] = query.start_date
        if query.end_date:
            filters["statement_date__lte"] = query.end_date

        items, total = self.recon_repo.list(query.owner_id, filters=filters)
        return ReconciliationListResponse(
            items=[self._reconciliation_to_dto(r) for r in items],
            total=total,
            page=1,
            page_size=total,
            total_pages=1,
        )

    def _reconciliation_to_dto(self, reconciliation) -> ReconciliationDTO:
        return ReconciliationDTO(
            id=reconciliation.id,
            owner_id=reconciliation.owner_id,
            account_id=reconciliation.account_id,
            account_name=reconciliation.account.name,
            statement_date=reconciliation.statement_date,
            statement_balance=reconciliation.statement_balance,
            calculated_balance=reconciliation.calculated_balance,
            difference=reconciliation.difference,
            status=_to_enum(ReconciliationStatus, reconciliation.status),
            reconciled_at=reconciliation.reconciled_at,
            notes=reconciliation.notes,
            created_at=reconciliation.created_at,
            updated_at=reconciliation.updated_at,
        )


class ReportingService(ReadOnlyService):
    """Financial reporting service."""

    def __init__(self):
        super().__init__()
        self.account_repo = FinancialAccountRepository()
        self.txn_repo = TransactionRepository()
        self.rate_svc = ExchangeRateService()

    def get_net_worth(self, query: GetNetWorthQuery) -> NetWorthDTO:
        as_of = query.as_of or date.today()
        functional_currency = query.functional_currency

        accounts = self.account_repo.get_active_for_owner(query.owner_id)
        total_assets = Decimal("0")
        total_liabilities = Decimal("0")
        account_dtos = []

        for account in accounts:
            balance = account.current_balance
            # Convert to functional currency if needed
            if account.currency_code != functional_currency:
                try:
                    balance = self.rate_svc.convert(
                        query.owner_id, balance, account.currency_code, functional_currency, as_of
                    )
                except ExchangeRateNotFoundError:
                    pass  # Use original balance

            if account.account_type in (AccountType.CREDIT_CARD.value, AccountType.LOAN.value):
                total_liabilities += balance
            else:
                total_assets += balance

            account_dtos.append(AccountService()._account_to_dto(account))

        return NetWorthDTO(
            owner_id=query.owner_id,
            total_assets=total_assets,
            total_liabilities=total_liabilities,
            net_worth=total_assets - total_liabilities,
            functional_currency=functional_currency,
            as_of=as_of,
            accounts=account_dtos,
        )

    def get_cash_flow(self, query: GetCashFlowQuery) -> CashFlowDTO:
        from dateutil.relativedelta import relativedelta
        from collections import defaultdict

        totals = defaultdict(lambda: {"income": Decimal("0"), "expenses": Decimal("0")})
        current = query.start_date

        while current <= query.end_date:
            if query.group_by == "day":
                period_key = current.strftime("%Y-%m-%d")
                next_date = current + relativedelta(days=1)
            elif query.group_by == "week":
                period_key = current.strftime("%Y-W%U")
                next_date = current + relativedelta(weeks=1)
            elif query.group_by == "month":
                period_key = current.strftime("%Y-%m")
                next_date = current + relativedelta(months=1)
            elif query.group_by == "quarter":
                quarter = (current.month - 1) // 3 + 1
                period_key = f"{current.year}-Q{quarter}"
                next_date = current + relativedelta(months=3)
            elif query.group_by == "year":
                period_key = str(current.year)
                next_date = current + relativedelta(years=1)
            else:
                period_key = current.strftime("%Y-%m")
                next_date = current + relativedelta(months=1)

            period_end = min(next_date - relativedelta(days=1), query.end_date)
            period_totals = self.txn_repo.get_totals_for_period(query.owner_id, current, period_end)

            totals[period_key]["income"] += period_totals["income"]
            totals[period_key]["expenses"] += period_totals["expenses"]

            current = next_date

        points = []
        total_income = Decimal("0")
        total_expenses = Decimal("0")

        for period_key, values in sorted(totals.items()):
            net = values["income"] - values["expenses"]
            points.append(CashFlowPointDTO(
                period=period_key,
                income=values["income"],
                expenses=values["expenses"],
                net=net,
                currency_code="IRR",
            ))
            total_income += values["income"]
            total_expenses += values["expenses"]

        return CashFlowDTO(
            owner_id=query.owner_id,
            start_date=query.start_date,
            end_date=query.end_date,
            group_by=query.group_by,
            points=points,
            total_income=total_income,
            total_expenses=total_expenses,
            net_cash_flow=total_income - total_expenses,
        )

    def get_spending_by_category(self, query: GetSpendingByCategoryQuery) -> SpendingByCategoryDTO:
        from modules.finance.infrastructure.models import Transaction, Category
        from django.db.models import Sum

        txns = Transaction.objects.filter(
            owner_id=query.owner_id,
            date__gte=query.start_date,
            date__lte=query.end_date,
            transaction_type=query.category_type.value if query.category_type else TransactionCategory.EXPENSE.value,
        )

        category_totals = txns.values("category_id", "category__name", "category__category_type").annotate(
            total=Sum("amount"),
            count=models.Count("id"),
        ).order_by("-total")

        items = []
        total = Decimal("0")
        for ct in category_totals:
            amount = ct["total"] or Decimal("0")
            total += amount
            items.append(CategorySpendingDTO(
                category_id=ct["category_id"] or uuid.uuid4(),
                category_name=ct["category__name"] or "Uncategorized",
                category_type=_to_enum(TransactionCategory, ct["category__category_type"] or "expense"),
                amount=amount,
                currency_code="IRR",
                transaction_count=ct["count"],
                percentage=Decimal("0"),  # Will calculate below
            ))

        # Calculate percentages
        for item in items:
            if total > 0:
                item.percentage = (item.amount / total * 100).quantize(Decimal("0.01"))

        return SpendingByCategoryDTO(
            owner_id=query.owner_id,
            start_date=query.start_date,
            end_date=query.end_date,
            items=items,
            total=total,
        )