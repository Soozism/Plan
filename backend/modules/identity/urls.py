"""
Identity module URLs.
"""
from django.urls import path, include

urlpatterns = [
    path("", include("modules.identity.interfaces.api.urls")),
]
