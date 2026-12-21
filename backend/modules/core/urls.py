"""
Core module URLs.
"""
from django.urls import path, include

urlpatterns = [
    path("", include("modules.core.interfaces.api.urls")),
]
