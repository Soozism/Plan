"""Analytics API URLs. Mounted at /api/v1/analytics/."""
from django.urls import path

from modules.analytics.interfaces.api.views import (
    ChartView, DashboardView, InsightsView)
from modules.relations.interfaces.api.phase4_views import (
    AgeOfMoneyView, DailyCorrelationView, EstimateBiasView,
    EstimatePadView, PlanAdherenceView, PlanAdherenceSettingsView,
    SankeyView, TreemapView, YearHeatmapView)

urlpatterns = [
    path("", DashboardView.as_view(), name="analytics-root"),
    # Frontend aliases.
    path("adherence/", PlanAdherenceView.as_view(),
         name="analytics-adherence"),
    path("year-heatmap/", YearHeatmapView.as_view(),
         name="analytics-year-heatmap"),
    path("dashboard/", DashboardView.as_view(), name="analytics-dashboard"),
    path("insights/", InsightsView.as_view(), name="analytics-insights"),
    # Phase 4 (33/54/66/67) — before the generic chart route.
    path("charts/sankey/", SankeyView.as_view(),
         name="analytics-chart-sankey"),
    path("charts/treemap/", TreemapView.as_view(),
         name="analytics-chart-treemap"),
    path("charts/age-of-money-rial/", AgeOfMoneyView.as_view(),
         name="analytics-chart-age-of-money-rial"),
    path("age-of-money/", AgeOfMoneyView.as_view(),
         name="analytics-age-of-money"),
    path("sankey/", SankeyView.as_view(), name="analytics-sankey"),
    path("treemap/", TreemapView.as_view(), name="analytics-treemap"),
    path("estimate-bias/", EstimateBiasView.as_view(),
         name="analytics-estimate-bias"),
    path("estimate-pad/", EstimatePadView.as_view(),
         name="analytics-estimate-pad"),
    path("daily-summary/correlation/", DailyCorrelationView.as_view(),
         name="analytics-daily-correlation"),
    path("correlation/", DailyCorrelationView.as_view(),
         name="analytics-correlation"),
    path("heatmap/", YearHeatmapView.as_view(),
         name="analytics-heatmap"),
    path("daily-summary/heatmap/", YearHeatmapView.as_view(),
         name="analytics-daily-heatmap"),
    path("plan-adherence/", PlanAdherenceView.as_view(),
         name="analytics-plan-adherence"),
    path("plan-adherence/settings/",
         PlanAdherenceSettingsView.as_view(),
         name="analytics-plan-adherence-settings"),
    path("charts/<str:chart>/", ChartView.as_view(), name="analytics-chart"),
]
