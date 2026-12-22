"""habits module URLs."""
from django.urls import path, include

urlpatterns = [
    path("", include("modules.habits.interfaces.api.urls")),
]
