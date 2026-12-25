"""notifications module URLs (mounted at /api/v1/notifications/)."""
from django.urls import include, path

urlpatterns = [path("", include("modules.notifications.interfaces.api.urls"))]
