"""projects module URLs."""
from django.urls import path, include

urlpatterns = [
    path("", include("modules.projects.interfaces.api.urls")),
]
