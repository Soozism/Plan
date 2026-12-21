"""
Core API URLs.
"""
from django.urls import path, include
from rest_framework.routers import DefaultRouter
from modules.core.interfaces.api.views import UserSettingsViewSet, TagViewSet, CategoryViewSet

router = DefaultRouter()
router.register(r"settings", UserSettingsViewSet, basename="settings")
router.register(r"tags", TagViewSet, basename="tags")
router.register(r"categories", CategoryViewSet, basename="categories")

urlpatterns = [
    path("", include(router.urls)),
]
