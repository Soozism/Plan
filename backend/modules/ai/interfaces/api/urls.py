"""AI API URLs. Mounted at /api/v1/ai/."""
from django.urls import include, path
from rest_framework.routers import DefaultRouter

from modules.ai.interfaces.api.views import (
    ApprovalViewSet, AskView, ConversationViewSet, DayPlanAcceptView,
    DayPlanAcceptLatestView, DayPlanDetailView, DayPlanRejectView,
    DayPlanView, WeeklyReviewView)

router = DefaultRouter()
router.register(r"conversations", ConversationViewSet, basename="ai-conversation")
router.register(r"approvals", ApprovalViewSet, basename="ai-approval")

urlpatterns = [
    # Phase 5 (62) agent endpoints.
    path("ask/", AskView.as_view(), name="ai-ask"),
    path("day-plan/", DayPlanView.as_view(), name="ai-day-plan"),
    path("day-plan/accept/", DayPlanAcceptLatestView.as_view(),
         name="ai-day-plan-accept-latest"),
    path("day-plan/<uuid:pk>/", DayPlanDetailView.as_view(),
         name="ai-day-plan-detail"),
    path("day-plan/<uuid:pk>/accept/", DayPlanAcceptView.as_view(),
         name="ai-day-plan-accept"),
    path("day-plan/<uuid:pk>/reject/", DayPlanRejectView.as_view(),
         name="ai-day-plan-reject"),
    path("weekly-review/", WeeklyReviewView.as_view(),
         name="ai-weekly-review"),
    path("", include(router.urls)),
]
