"""
Planner module URLs.
"""
from django.urls import path, include

urlpatterns = [
    path("", include("modules.planner.interfaces.api.urls")),
]
