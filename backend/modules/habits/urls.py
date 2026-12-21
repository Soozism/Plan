"""habits module URLs."""
from django.urls import path, include

urlpatterns = [
    path("api/v1/habits/", include("modules.habits.interfaces.api.urls")),
]
