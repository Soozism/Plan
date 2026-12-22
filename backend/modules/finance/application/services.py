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

        account.hard_delete()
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

        payee = Payee.objects.create(
            owner_id=command.owner_id,
            name=command.name,
            email=command.email,
            phone=command.phone,
            address=command.address,
            notes=command.notes,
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

        category = Category.objects.create(
            owner_id=command.owner_id,
            name=command.name,
            category_type=command.category_type.value,
            parent_id=command.parent_id,
            color=command.color,
            icon=command.icon,
            is_active=command.is_active,
            sort_order=command.sort_order,
        )
        self._record_event("category_created", {"category_id": str(category.id), "name": category.name})
        return self._category_to_dto(category)

    def update_category(self, command: UpdateCategoryCommand) -> CategoryDTO:
        category = self.category_repo.get_by_id(command.category_id, command.owner_id)
        if not category:
            raise NotFoundError("Category not found")

        if command.name is not None:
            category.name = command.name
        if command.parent_id is not None:
            category.parent_id = command.parent_id
        if command.color is not None:
            category.color = command.color
        if command.icon is not None:
            category.icon = command.icon
        if command.is_active is not None:
            category.is_active = command.is_active
        if command.sort_order is not None:
            category.sort_order = command.sort_order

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
        elif not query.include_children:
            filters["parent__isnull"] = True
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
            children = [self._category_to_dto(c) for c in category.children.all() if c.is_active]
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

        # Validate lines balance
        total_debits = sum(Decimal(str(line.get("debit", 0))) for line in command.lines)
        total_credits = sum(Decimal(str(line.get("credit", 0))) for line in command.lines)

        if total_debits != total_credits:
            raise JournalEntryImbalanceError(str(total_debits), str(total_credits))

        with db_transaction.atomic():
            entry = JournalEntry.objects.create(
                owner_id=command.owner_id,
                entry_number=command.entry_number,
                date=command.date,
                description=command.description,
                functional_currency_code=command.functional_currency_code,
                reference_id=command.reference_id,
                reference_type=command.reference_type,
                status=JournalEntryStatus.DRAFT.value,
            )

            for line_data in command.lines:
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
                transaction_type=TransactionCategory.TRANSFER,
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
                transaction_type=TransactionCategory.TRANSFER,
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

            # Handle fee if different currency
            if command.fee > 0 and command.fee_currency_code and command.fee_currency_code != command.currency_code:
                # Create a separate fee expense transaction
                self._create_transaction(
                    owner_id=command.owner_id,
                    account_id=command.from_account_id,
                    amount=command.fee,
                    currency_code=command.fee_currency_code,
                    transaction_type=TransactionCategory.EXPENSE,
                    date=command.date,
                    description=f"Transfer fee: {command.description}",
                    reference_type="transfer_fee",
                )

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
            )

            # Update account balance
            if kwargs["transaction_type"] == TransactionCategory.INCOME:
                account.update_balance(kwargs["amount"])
            elif kwargs["transaction_type"] == TransactionCategory.EXPENSE:
                account.update_balance(-kwargs["amount"])
            # Transfers handled separately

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

        if command.amount is not None:
            txn.amount = command.amount
        if command.category_id is not None:
            txn.category_id = command.category_id
        if command.payee_id is not None:
            txn.payee_id = command.payee_id
        if command.description is not None:
            txn.description = command.description
        if command.notes is not None:
            txn.notes = command.notes
        if command.date is not None:
            txn.date = command.date

        txn.save()

        # Recalculate balance if amount or type changed
        if command.amount is not None or command.transaction_type is not None:
            self._recalculate_account_balance(txn.account_id, txn.owner_id)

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

        items, total = self.txn_repo.list(query.owner_id, filters=filters)
        return TransactionListResponse(
            items=[self._txn_to_dto(t) for t in items],
            total=total,
            page=1,
            page_size=total,
            total_pages=1,
        )

    def get_summary(self, query: GetTransactionSummaryQuery) -> TransactionSummaryDTO:
        totals = self.txn_repo.get_totals_for_period(query.owner_id, query.start_date, query.end_date)
        # Count transactions
        from modules.finance.infrastructure.models import Transaction
        count = Transaction.objects.filter(
            owner_id=query.owner_id,
            date__gte=query.start_date,
            date__lte=query.end_date,
        ).count()

        currency_code = "USD"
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

    def _recalculate_account_balance(self, account_id: uuid.UUID, owner_id: uuid.UUID) -> None:
        account = self.account_repo.get_by_id(account_id, owner_id)
        if not account:
            return

        lines = self.line_repo.get_account_balance(owner_id, account_id)
        account.current_balance = lines
        account.save(update_fields=["current_balance", "updated_at"])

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

        budget = Budget.objects.create(
            owner_id=command.owner_id,
            name=command.name,
            category_id=command.category_id,
            amount=command.amount,
            currency_code=command.currency_code,
            period=command.period.value,
            period_start=command.period_start,
            period_end=command.period_end,
            is_active=command.is_active,
            rollover=command.rollover,
            alert_threshold=command.alert_threshold,
            description=command.description,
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
        return BudgetDTO(
            id=budget.id,
            owner_id=budget.owner_id,
            name=budget.name,
            category_id=budget.category_id,
            category_name=category_name,
            amount=budget.amount,
            currency_code=budget.currency_code,
            period=_to_enum(BudgetPeriod, budget.period),
            period_start=budget.period_start,
            period_end=budget.period_end,
            is_active=budget.is_active,
            rollover=budget.rollover,
            alert_threshold=budget.alert_threshold,
            description=budget.description,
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

        recurring.save()
        self._record_event("recurring_updated", {"recurring_id": str(recurring.id)})
        return self._recurring_to_dto(recurring)

    def generate_due(self, command: GenerateRecurringTransactionsCommand) -> List[TransactionDTO]:
        from dateutil.rrule import rrulestr

        due_items = self.recurring_repo.get_due(command.owner_id, command.as_of)
        generated = []

        for recurring in due_items:
            try:
                if recurring.end_date and recurring.next_date > recurring.end_date:
                    recurring.status = RecurringTransactionStatus.COMPLETED.value
                    recurring.save(update_fields=["status", "updated_at"])
                    continue

                # Generate transaction
                if recurring.transaction_type == TransactionCategory.INCOME.value:
                    cmd = CreateIncomeCommand(
                        owner_id=recurring.owner_id,
                        account_id=recurring.account_id,
                        amount=recurring.amount,
                        currency_code=recurring.currency_code,
                        date=recurring.next_date,
                        category_id=recurring.category_id,
                        payee_id=recurring.payee_id,
                        description=recurring.description,
                    )
                else:
                    cmd = CreateExpenseCommand(
                        owner_id=recurring.owner_id,
                        account_id=recurring.account_id,
                        amount=recurring.amount,
                        currency_code=recurring.currency_code,
                        date=recurring.next_date,
                        category_id=recurring.category_id,
                        payee_id=recurring.payee_id,
                        description=recurring.description,
                    )

                txn = self.txn_svc._create_transaction(
                    owner_id=cmd.owner_id,
                    account_id=cmd.account_id,
                    amount=cmd.amount,
                    currency_code=cmd.currency_code,
                    transaction_type=cmd.transaction_type,
                    date=cmd.date,
                    category_id=cmd.category_id,
                    payee_id=cmd.payee_id,
                    description=cmd.description,
                )
                generated.append(txn)

                # Advance to next occurrence
                rule = rrulestr(recurring.frequency)
                next_dates = list(rule.between(recurring.next_date, recurring.next_date, inc=True))
                if next_dates:
                    next_date = next_dates[0]
                else:
                    next_date = recurring.next_date

                recurring.last_generated = date.today()
                recurring.next_date = next_date
                recurring.save(update_fields=["last_generated", "next_date", "updated_at"])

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
                currency_code="USD",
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
                currency_code="USD",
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