"""Projects API URLs."""
from django.urls import path, include
from rest_framework.routers import DefaultRouter
from modules.projects.interfaces.api.views import (
    ProjectViewSet, ProjectNodeViewSet, MilestoneViewSet,
)

router = DefaultRouter()
router.register(r"projects", ProjectViewSet, basename="projects")
router.register(r"project-nodes", ProjectNodeViewSet, basename="project-nodes")
router.register(r"milestones", MilestoneViewSet, basename="milestones")

from modules.relations.interfaces.api.phase3_views import ProjectHealthView

urlpatterns = [
    # Phase 3 (37).
    path("projects/<uuid:pk>/health-checkins/",
         ProjectHealthView.as_view(), name="projects-health-checkins"),
    path("", include(router.urls)),
]