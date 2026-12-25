"""search module URLs (mounted at /api/v1/search/)."""
from django.urls import include, path

urlpatterns = [path("", include("modules.search.interfaces.api.urls"))]
