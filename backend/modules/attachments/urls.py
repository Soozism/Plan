"""attachments module URLs (mounted at /api/v1/attachments/)."""
from django.urls import include, path

urlpatterns = [path("", include("modules.attachments.interfaces.api.urls"))]
