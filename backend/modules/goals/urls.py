"""goals module URLs."""
from django.urls import path, include

urlpatterns = [
    path("api/v1/goals/", include("modules.goals.interfaces.api.urls")),
]
