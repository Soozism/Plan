"""Notifications API URLs. Mounted at /api/v1/notifications/."""
from django.urls import include, path
from rest_framework.routers import DefaultRouter

from modules.notifications.interfaces.api.views import NotificationViewSet
from modules.relations.interfaces.api.phase4_views import (
    DigestGenerateView, DigestView, NotificationSettingsView)

router = DefaultRouter()
router.register(r"", NotificationViewSet, basename="notification")

urlpatterns = [
    # Phase 4 (61) — literal segments before the router <pk>.
    path("settings/", NotificationSettingsView.as_view(),
         name="notification-settings"),
    path("digest/", DigestView.as_view(), name="notification-digest"),
    path("digest/generate/", DigestGenerateView.as_view(),
         name="notification-digest-generate"),
    path("", include(router.urls)),
]
