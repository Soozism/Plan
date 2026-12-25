"""
Main URL configuration for Personal OS.
"""
from django.contrib import admin
from django.urls import path, include
from django.conf import settings
from django.conf.urls.static import static
from drf_spectacular.views import (
    SpectacularAPIView,
    SpectacularSwaggerView,
    SpectacularRedocView,
)
from rest_framework_simplejwt.views import TokenVerifyView
from modules.identity.interfaces.api.views import (
    CustomTokenBlacklistView,
    CustomTokenObtainPairView,
    CustomTokenRefreshView,
)

from modules.relations.interfaces.api.alias_views import ModuleRootView

urlpatterns = [
    # Admin
    path("admin/", admin.site.urls),

    # Health check
    path("api/health/", include("shared.health.urls")),

    # Authentication (JWT)
    path("api/v1/auth/token/", CustomTokenObtainPairView.as_view(), name="token_obtain_pair"),
    path("api/v1/auth/token/refresh/", CustomTokenRefreshView.as_view(), name="token_refresh"),
    path("api/v1/auth/token/verify/", TokenVerifyView.as_view(), name="token_verify"),
    path("api/v1/auth/token/blacklist/", CustomTokenBlacklistView.as_view(), name="token_blacklist"),
    path("api/v1/auth/token/refresh-cookie/", CustomTokenRefreshView.as_view(), name="token_refresh_cookie"),

    # API Documentation
    path("api/schema/", SpectacularAPIView.as_view(), name="schema"),
    path("api/docs/", SpectacularSwaggerView.as_view(url_name="schema"), name="swagger-ui"),
    path("api/redoc/", SpectacularRedocView.as_view(url_name="schema"), name="redoc"),

    # No-slash module roots (frontend root constants resolve).
    path("api/v1/finance", ModuleRootView.as_view(module="finance"),
         name="finance-root-noslash"),
    path("api/v1/goals", ModuleRootView.as_view(module="goals"),
         name="goals-root-noslash"),
    path("api/v1/habits", ModuleRootView.as_view(module="habits"),
         name="habits-root-noslash"),

    # Module APIs
    path("api/v1/core/", include("modules.core.urls")),
    path("api/v1/identity/", include("modules.identity.urls")),
    path("api/v1/planner/", include("modules.planner.urls")),
    path("api/v1/projects/", include("modules.projects.urls")),
    path("api/v1/people/", include("modules.people.urls")),
    path("api/v1/finance/", include("modules.finance.urls")),
    path("api/v1/goals/", include("modules.goals.urls")),
    path("api/v1/habits/", include("modules.habits.urls")),
    path("api/v1/notes/", include("modules.notes.urls")),
    path("api/v1/attachments/", include("modules.attachments.urls")),
    path("api/v1/ai/", include("modules.ai.urls")),
    path("api/v1/voice/", include("modules.voice.urls")),
    path("api/v1/analytics/", include("modules.analytics.urls")),
    path("api/v1/notifications/", include("modules.notifications.urls")),
    path("api/v1/search/", include("modules.search.urls")),
    path("api/v1/relations/", include("modules.relations.urls")),
]

# Static and media files in development
if settings.DEBUG:
    urlpatterns += static(settings.STATIC_URL, document_root=settings.STATIC_ROOT)
    urlpatterns += static(settings.MEDIA_URL, document_root=settings.MEDIA_ROOT)
    if "debug_toolbar" in settings.INSTALLED_APPS:
        urlpatterns += [path("__debug__/", include("debug_toolbar.urls"))]

# Custom error handlers
handler400 = "shared.exceptions.bad_request"
handler403 = "shared.exceptions.permission_denied"
handler404 = "shared.exceptions.not_found"
handler500 = "shared.exceptions.server_error"
