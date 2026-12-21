"""
Planner API URLs.
"""
from django.urls import path, include
from rest_framework.routers import DefaultRouter
from modules.planner.interfaces.api.views import (
    TaskViewSet, TaskDependencyViewSet, CalendarEventViewSet,
    TimeEntryViewSet, TimeBlockViewSet, ScheduleViewSet,
)

router = DefaultRouter()
router.register(r"tasks", TaskViewSet, basename="tasks")
router.register(r"task-dependencies", TaskDependencyViewSet, basename="task-dependencies")
router.register(r"calendar", CalendarEventViewSet, basename="calendar")
router.register(r"time-entries", TimeEntryViewSet, basename="time-entries")
router.register(r"time-blocks", TimeBlockViewSet, basename="time-blocks")
router.register(r"schedule", ScheduleViewSet, basename="schedule")

urlpatterns = [
    path("", include(router.urls)),
]
