"""finance module URLs."""
from django.urls import path, include

urlpatterns = [
    path("", include("modules.finance.interfaces.api.urls")),
]
