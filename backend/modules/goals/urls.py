"""goals module URLs."""
from django.urls import path, include

urlpatterns = [
    path("", include("modules.goals.interfaces.api.urls")),
]
