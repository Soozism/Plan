"""Goals API URLs."""
from django.urls import path, include
from rest_framework.routers import DefaultRouter
from modules.goals.interfaces.api.views import GoalViewSet, KeyResultViewSet, MilestoneViewSet

router = DefaultRouter()
router.register(r"goals", GoalViewSet, basename="goal")
router.register(r"key-results", KeyResultViewSet, basename="key-result")
router.register(r"milestones", MilestoneViewSet, basename="milestone")

from modules.relations.interfaces.api.phase3_views import GoalTreeView, KPIDetailView, KPIListView, KPIReadingView, KRCheckInView

from modules.relations.interfaces.api.alias_views import ModuleRootView

urlpatterns = [
    path("", ModuleRootView.as_view(
        module="goals", endpoints=["goals/", "key-results/",
                                    "milestones/", "tree/"]),
         name="goals-root"),
    # Frontend alias: check-ins (hyphenated) == checkins.
    path("key-results/<uuid:pk>/check-ins/", KRCheckInView.as_view(),
         name="goals-kr-check-ins"),
    # Phase 3 (20, 41, 42).
    path("tree/", GoalTreeView.as_view(), name="goals-tree"),
    path("key-results/<uuid:pk>/checkins/", KRCheckInView.as_view(),
         name="goals-kr-checkins"),
    path("kpis/", KPIListView.as_view(), name="goals-kpis"),
    path("kpis/<uuid:pk>/", KPIDetailView.as_view(), name="goals-kpi"),
    path("kpis/<uuid:pk>/readings/", KPIReadingView.as_view(),
         name="goals-kpi-readings"),
    path("", include(router.urls)),
]