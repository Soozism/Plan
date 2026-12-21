"""finance module URLs."""
from django.urls import path, include

urlpatterns = [
    path("api/v1/finance/", include("modules.finance.interfaces.api.urls")),
]
