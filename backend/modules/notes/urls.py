"""notes module URLs (mounted at /api/v1/notes/)."""
from django.urls import include, path

urlpatterns = [path("", include("modules.notes.interfaces.api.urls"))]
