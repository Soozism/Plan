"""
Core API URLs.
"""
from django.urls import path, include
from rest_framework.routers import DefaultRouter
from modules.core.interfaces.api.views import (
    AreaViewSet, DailySummaryViewSet, SavedViewViewSet,
    UserSettingsViewSet, TagViewSet, CategoryViewSet,
)

router = DefaultRouter()
router.register(r"settings", UserSettingsViewSet, basename="settings")
router.register(r"areas", AreaViewSet, basename="areas")
router.register(r"tags", TagViewSet, basename="tags")
router.register(r"categories", CategoryViewSet, basename="categories")
router.register(r"saved-views", SavedViewViewSet, basename="saved-views")
router.register(r"daily-summaries", DailySummaryViewSet, basename="daily-summaries")

from modules.relations.interfaces.api.phase3_views import (
    AreaBalanceView, CaptureInboxView, CaptureListView, CaptureRulesView,
    CaptureTriageView, DailyPageView, KPIListView, KPIDetailView,
    KPIReadingView,
)
from modules.core.interfaces.api.phase6_views import (
    BackupStatusView, ExportModuleCsvView, ExportView,
    SecurityStatusView)
from modules.relations.interfaces.api.alias_views import (
    CaptureInboxItemView, CaptureInboxTriageView, RuleByIdDetailView,
    RuleByIdRunLogView, RuleByIdRunView, RuleByIdToggleView)
from modules.relations.interfaces.api.phase4_views import RuleListView

urlpatterns = [
    # Frontend aliases + phase 6 export (literal segments first).
    path("settings/", UserSettingsViewSet.as_view(
        {"get": "retrieve", "put": "update",
         "patch": "partial_update"}), name="core-settings-root"),
    path("inbox/", CaptureInboxView.as_view(), name="core-inbox"),
    path("inbox/<uuid:pk>/", CaptureInboxItemView.as_view(),
         name="core-inbox-item"),
    path("inbox/<uuid:pk>/triage/", CaptureInboxTriageView.as_view(),
         name="core-inbox-triage"),
    path("rules/", RuleListView.as_view(), name="core-rules"),
    path("rules/<str:key>/", RuleByIdDetailView.as_view(),
         name="core-rule"),
    path("rules/<str:key>/toggle/", RuleByIdToggleView.as_view(),
         name="core-rule-toggle"),
    path("rules/<str:key>/run/", RuleByIdRunView.as_view(),
         name="core-rule-run"),
    path("rules/<str:key>/run-log/", RuleByIdRunLogView.as_view(),
         name="core-rule-run-log"),
    path("standing-kpis/", KPIListView.as_view(),
         name="core-standing-kpis"),
    path("standing-kpis/<uuid:pk>/", KPIDetailView.as_view(),
         name="core-standing-kpi"),
    path("standing-kpis/<uuid:pk>/readings/", KPIReadingView.as_view(),
         name="core-standing-kpi-readings"),
    path("export/", ExportView.as_view(), name="core-export"),
    path("backup-status/", BackupStatusView.as_view(),
         name="core-backup-status"),
    path("security-status/", SecurityStatusView.as_view(),
         name="core-security-status"),
    path("export/<str:module>.csv", ExportModuleCsvView.as_view(),
         name="core-export-module-csv"),
    path("export/<str:module>/<str:model>.csv",
         ExportModuleCsvView.as_view(), name="core-export-model-csv"),
    path("export/<str:module>/", ExportModuleCsvView.as_view(),
         name="core-export-module"),
    # Phase 3 (26, 27, 63) — literal segments before router <pk>.
    path("daily-page/", DailyPageView.as_view(), name="core-daily-page"),
    path("areas/balance/", AreaBalanceView.as_view(),
         name="core-area-balance"),
    path("capture/", CaptureListView.as_view(), name="core-capture"),
    path("capture/inbox/", CaptureInboxView.as_view(),
         name="core-capture-inbox"),
    path("capture/rules/", CaptureRulesView.as_view(),
         name="core-capture-rules"),
    path("capture/<uuid:pk>/triage/", CaptureTriageView.as_view(),
         name="core-capture-triage"),
    path("", include(router.urls)),
]
