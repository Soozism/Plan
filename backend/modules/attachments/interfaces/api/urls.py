"""Attachments API URLs. Mounted at /api/v1/attachments/."""
from django.urls import include, path
from rest_framework.routers import DefaultRouter

from modules.attachments.interfaces.api.views import AttachmentViewSet

router = DefaultRouter()
router.register(r"", AttachmentViewSet, basename="attachment")

urlpatterns = [path("", include(router.urls))]
