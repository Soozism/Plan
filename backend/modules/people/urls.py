"""people module URLs."""
from django.urls import path, include

urlpatterns = [
    path("", include("modules.people.interfaces.api.urls")),
]
