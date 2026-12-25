"""ai module URLs (mounted at /api/v1/ai/)."""
from django.urls import include, path

urlpatterns = [path("", include("modules.ai.interfaces.api.urls"))]
