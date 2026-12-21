"""Goals API URLs."""
from django.urls import path, include
from rest_framework.routers import DefaultRouter
from modules.goals.interfaces.api.views import GoalViewSet, KeyResultViewSet, MilestoneViewSet

router = DefaultRouter()
router.register(r"goals", GoalViewSet, basename="goal")
router.register(r"key-results", KeyResultViewSet, basename="key-result")
router.register(r"milestones", MilestoneViewSet, basename="milestone")

urlpatterns = [
    path("", include(router.urls)),
]