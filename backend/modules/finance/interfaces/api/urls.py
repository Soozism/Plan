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

from modules.relations.interfaces.api.phase3_views import (
    AllocationView, EnvelopeActionView, EnvelopeDetailView,
    EnvelopeListView, ZeroBasedView,
)

from modules.relations.interfaces.api.phase4_views import (
    AgeOfMoneyView, SankeyView, TreemapView,
)

from modules.analytics.interfaces.api.views import ChartView
from modules.relations.interfaces.api.alias_views import ModuleRootView

urlpatterns = [
    path("", ModuleRootView.as_view(
        module="finance",
        endpoints=["accounts/", "transactions/", "envelopes/",
                   "reports/", "export via /core/export/finance.csv"]),
         name="finance-root"),
    path("reports/", ModuleRootView.as_view(
        module="finance/reports",
        endpoints=["net_worth/", "cash_flow/",
                   "spending_by_category/"]),
         name="finance-reports-root"),
    # Frontend series aliases == analytics charts.
    path("cashflow-series/", ChartView.as_view(),
         {"chart": "cashflow"}, name="finance-cashflow-series"),
    path("net-worth/", ChartView.as_view(), {"chart": "net-worth"},
         name="finance-net-worth-series"),
    path("spend-by-category/", ChartView.as_view(),
         {"chart": "spend-by-category"},
         name="finance-spend-by-category"),
    path("spend-by-project/", ChartView.as_view(),
         {"chart": "spend-by-project"},
         name="finance-spend-by-project"),
    path("unassigned/", ZeroBasedView.as_view(),
         name="finance-unassigned"),
    # Phase 4 (54).
    path("age-of-money/", AgeOfMoneyView.as_view(),
         name="finance-age-of-money"),
    path("sankey/", SankeyView.as_view(), name="finance-sankey"),
    path("treemap/", TreemapView.as_view(), name="finance-treemap"),
    # Phase 3 (50-53).
    path("zero-based/", ZeroBasedView.as_view(), name="finance-zero-based"),
    path("allocations/", AllocationView.as_view(),
         name="finance-allocations"),
    path("envelopes/", EnvelopeListView.as_view(),
         name="finance-envelopes"),
    path("envelopes/<uuid:pk>/", EnvelopeDetailView.as_view(),
         name="finance-envelope"),
    path("envelopes/<uuid:pk>/allocate/",
         EnvelopeActionView.as_view(action="allocate"),
         name="finance-envelope-allocate"),
    path("envelopes/<uuid:pk>/spend/",
         EnvelopeActionView.as_view(action="spend"),
         name="finance-envelope-spend"),
    path("envelopes/<uuid:pk>/cover/",
         EnvelopeActionView.as_view(action="cover"),
         name="finance-envelope-cover"),
    path("envelopes/<uuid:pk>/funding-task/",
         EnvelopeActionView.as_view(action="funding-task"),
         name="finance-envelope-funding-task"),
    path("", include(router.urls)),
]