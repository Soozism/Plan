"""analytics module URLs (mounted at /api/v1/analytics/)."""
from django.urls import include, path

urlpatterns = [path("", include("modules.analytics.interfaces.api.urls"))]
