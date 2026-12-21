"""Finance module URLs."""
from django.urls import path, include
from rest_framework.routers import DefaultRouter
from modules.finance.interfaces.api.views import (
    AccountViewSet,
    PayeeViewSet,
    CategoryViewSet,
    JournalEntryViewSet,
    TransactionViewSet,
    ExchangeRateViewSet,
    BudgetViewSet,
    RecurringTransactionViewSet,
    ReconciliationViewSet,
    ReportingViewSet,
)

router = DefaultRouter()
router.register(r"accounts", AccountViewSet, basename="finance-account")
router.register(r"payees", PayeeViewSet, basename="finance-payee")
router.register(r"categories", CategoryViewSet, basename="finance-category")
router.register(r"journal-entries", JournalEntryViewSet, basename="finance-journal-entry")
router.register(r"transactions", TransactionViewSet, basename="finance-transaction")
router.register(r"exchange-rates", ExchangeRateViewSet, basename="finance-exchange-rate")
router.register(r"budgets", BudgetViewSet, basename="finance-budget")
router.register(r"recurring-transactions", RecurringTransactionViewSet, basename="finance-recurring-transaction")
router.register(r"reconciliations", ReconciliationViewSet, basename="finance-reconciliation")
router.register(r"reports", ReportingViewSet, basename="finance-report")

urlpatterns = [
    path("", include(router.urls)),
]