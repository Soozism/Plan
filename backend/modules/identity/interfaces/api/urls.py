"""
Identity API URLs.
"""
from django.urls import path, include
from rest_framework.routers import DefaultRouter
from modules.identity.interfaces.api.views import (
    CustomTokenBlacklistView, CustomTokenObtainPairView,
    CustomTokenRefreshView,
    register, verify_email, request_password_reset, confirm_password_reset,
    UserViewSet, UserSessionViewSet, PersonalAccessTokenViewSet, McpAuditLogView,
)

router = DefaultRouter()
router.register(r"me", UserViewSet, basename="me")
router.register(r"sessions", UserSessionViewSet, basename="sessions")
router.register(r"tokens", PersonalAccessTokenViewSet, basename="tokens")

urlpatterns = [
    path("auth/register/", register, name="register"),
    path("auth/login/", CustomTokenObtainPairView.as_view(), name="login"),
    path("auth/token/refresh/", CustomTokenRefreshView.as_view(), name="token_refresh"),
    # Phase 6 (69): cookie refresh + logout/blacklist (clears cookie).
    path("auth/token/refresh-cookie/", CustomTokenRefreshView.as_view(),
         name="token_refresh_cookie"),
    path("auth/token/blacklist/", CustomTokenBlacklistView.as_view(),
         name="token_blacklist"),
    path("auth/logout/", CustomTokenBlacklistView.as_view(),
         name="logout"),
    path("auth/verify-email/", verify_email, name="verify_email"),
    path("auth/password-reset/", request_password_reset, name="password_reset"),
    path("auth/password-reset/confirm/", confirm_password_reset, name="password_reset_confirm"),
    # Current-user profile: the router only generates me/<pk>/ for the
    # retrieve/update mixins, but clients call GET/PATCH /identity/me/.
    path(
        "me/",
        UserViewSet.as_view(
            {"get": "retrieve", "put": "update", "patch": "partial_update"}
        ),
        name="me",
    ),
    path("mcp-audit/", McpAuditLogView.as_view(), name="mcp_audit"),
    path("", include(router.urls)),
]
