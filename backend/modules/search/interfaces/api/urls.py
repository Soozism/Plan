"""Search API URLs. Mounted at /api/v1/search/."""
from django.urls import path

from modules.search.interfaces.api.views import SearchView

urlpatterns = [path("", SearchView.as_view(), name="search")]
