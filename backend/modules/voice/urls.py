"""voice module URLs (mounted at /api/v1/voice/)."""
from django.urls import include, path

urlpatterns = [path("", include("modules.voice.interfaces.api.urls"))]
