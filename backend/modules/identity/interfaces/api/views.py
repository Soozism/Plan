"""
Identity API views.
"""
from rest_framework import viewsets, status, mixins
from rest_framework.decorators import action, api_view, permission_classes
from rest_framework.response import Response
from rest_framework.permissions import IsAuthenticated, AllowAny
from django.conf import settings as django_settings
from rest_framework_simplejwt.views import (
    TokenBlacklistView, TokenObtainPairView, TokenRefreshView)
from rest_framework_simplejwt.tokens import AccessToken, RefreshToken
from rest_framework_simplejwt.exceptions import InvalidToken, TokenError
from django.contrib.auth import get_user_model
from django.utils import timezone
from modules.identity.infrastructure.models import McpAuditLog, PersonalAccessToken, User, UserSession
from modules.identity.application.services import IdentityService
from modules.identity.interfaces.api.serializers import (
    UserSerializer, UserRegistrationSerializer, UserLoginSerializer,
    PasswordChangeSerializer, PasswordResetRequestSerializer,
    PasswordResetConfirmSerializer, EmailVerificationSerializer,
    UserSessionSerializer, PersonalAccessTokenSerializer,
    CreatePersonalAccessTokenSerializer,
)

UserModel = get_user_model()


# Phase 6 (69): HttpOnly refresh cookie alongside the bearer flow.
# Login/refresh set it; refresh accepts it when the body has no token;
# blacklist/logout clears it. The JSON body still carries both tokens,
# so existing bearer clients are unaffected.
def _set_refresh_cookie(response, refresh_token):
    if refresh_token:
        response.set_cookie(
            getattr(django_settings, "REFRESH_COOKIE_NAME",
                    "refresh_token"),
            refresh_token,
            max_age=int(django_settings.SIMPLE_JWT[
                "REFRESH_TOKEN_LIFETIME"].total_seconds()),
            path=getattr(django_settings, "REFRESH_COOKIE_PATH",
                         "/api/v1/"),
            httponly=True,
            secure=getattr(django_settings, "REFRESH_COOKIE_SECURE",
                           False),
            samesite=getattr(django_settings, "REFRESH_COOKIE_SAMESITE",
                             "Lax"),
        )
    return response


def _clear_refresh_cookie(response):
    response.delete_cookie(
        getattr(django_settings, "REFRESH_COOKIE_NAME", "refresh_token"),
        path=getattr(django_settings, "REFRESH_COOKIE_PATH", "/api/v1/"))
    return response


class CustomTokenBlacklistView(TokenBlacklistView):
    """Blacklist (logout); also clears the refresh cookie. Accepts the
    refresh token from the cookie when the body is empty."""

    def post(self, request, *args, **kwargs):
        if not request.data.get("refresh"):
            cookie = request.COOKIES.get(getattr(
                django_settings, "REFRESH_COOKIE_NAME", "refresh_token"))
            if cookie:
                request._full_data = {"refresh": cookie}
        response = super().post(request, *args, **kwargs)
        return _clear_refresh_cookie(response)


class CustomTokenObtainPairView(TokenObtainPairView):
    """Token obtain that binds the issued tokens to a UserSession.

    The refresh token's ``jti`` is stored on the session (so revocation can
    blacklist it) and both tokens carry a ``session_key`` claim (so a revoked
    session's access token is rejected immediately; see
    SessionAwareJWTAuthentication).
    """

    def post(self, request, *args, **kwargs):
        serializer = self.get_serializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        user = serializer.user

        refresh = RefreshToken(serializer.validated_data["refresh"])
        access = AccessToken(serializer.validated_data["access"])

        service = IdentityService()
        session = service.create_session(
            user,
            ip_address=request.META.get("REMOTE_ADDR"),
            user_agent=request.META.get("HTTP_USER_AGENT", ""),
            refresh_jti=refresh["jti"],
        )

        refresh["session_key"] = session.session_key
        access["session_key"] = session.session_key

        response = Response({
            "access": str(access),
            "refresh": str(refresh),
            "session_key": session.session_key,
            "user": UserSerializer(user).data,
        })
        return _set_refresh_cookie(response, str(refresh))


class CustomTokenRefreshView(TokenRefreshView):
    """Token refresh that keeps the session binding across rotation."""

    def post(self, request, *args, **kwargs):
        # Cookie refresh: no body token -> use the HttpOnly cookie.
        if not request.data.get("refresh"):
            cookie = request.COOKIES.get(getattr(
                django_settings, "REFRESH_COOKIE_NAME", "refresh_token"))
            if cookie:
                request._full_data = {"refresh": cookie}
        raw_refresh = request.data.get("refresh")
        session = None
        if raw_refresh:
            try:
                old_refresh = RefreshToken(raw_refresh)
            except (InvalidToken, TokenError):
                # e.g. blacklisted after session revocation; let the
                # serializer produce the proper 401 instead of a 500.
                old_refresh = None
            if old_refresh is not None:
                session_key = old_refresh.get("session_key")
                if session_key:
                    session = UserSession.objects.filter(
                        session_key=session_key
                    ).first()
                    if session is None or not session.is_active():
                        raise InvalidToken("Session has been revoked")

        response = super().post(request, *args, **kwargs)

        if session is not None and response.status_code == status.HTTP_200_OK:
            # Rotation issued a new refresh token: rebind the session to it
            # and stamp the session claim onto both new tokens.
            if response.data.get("refresh"):
                new_refresh = RefreshToken(response.data["refresh"])
                new_refresh["session_key"] = session.session_key
                response.data["refresh"] = str(new_refresh)
                session.refresh_jti = new_refresh["jti"]
                session.save(update_fields=["refresh_jti", "updated_at"])
            if response.data.get("access"):
                new_access = AccessToken(response.data["access"])
                new_access["session_key"] = session.session_key
                response.data["access"] = str(new_access)
        if response.status_code == status.HTTP_200_OK:
            _set_refresh_cookie(response, response.data.get("refresh"))
        return response


@api_view(["POST"])
@permission_classes([AllowAny])
def register(request):
    """Register a new user."""
    serializer = UserRegistrationSerializer(data=request.data)
    serializer.is_valid(raise_exception=True)
    user = serializer.save()
    return Response(
        UserSerializer(user).data,
        status=status.HTTP_201_CREATED,
    )


@api_view(["POST"])
@permission_classes([AllowAny])
def verify_email(request):
    """Verify email with token."""
    serializer = EmailVerificationSerializer(data=request.data)
    serializer.is_valid(raise_exception=True)
    service = IdentityService()
    user = service.verify_email(serializer.validated_data["token"])
    return Response(UserSerializer(user).data)


@api_view(["POST"])
@permission_classes([AllowAny])
def request_password_reset(request):
    """Request password reset."""
    serializer = PasswordResetRequestSerializer(data=request.data)
    serializer.is_valid(raise_exception=True)
    service = IdentityService()
    service.request_password_reset(serializer.validated_data["email"])
    # Always return success to prevent email enumeration
    return Response({"message": "If the email exists, a reset link has been sent"})


@api_view(["POST"])
@permission_classes([AllowAny])
def confirm_password_reset(request):
    """Confirm password reset with token."""
    serializer = PasswordResetConfirmSerializer(data=request.data)
    serializer.is_valid(raise_exception=True)
    service = IdentityService()
    user = service.reset_password(
        serializer.validated_data["token"],
        serializer.validated_data["new_password"],
    )
    return Response(UserSerializer(user).data)


class UserViewSet(viewsets.GenericViewSet, mixins.RetrieveModelMixin, mixins.UpdateModelMixin):
    """User profile management."""
    serializer_class = UserSerializer
    permission_classes = [IsAuthenticated]

    def get_object(self):
        return self.request.user

    @action(detail=False, methods=["post"])
    def change_password(self, request):
        """Change password."""
        serializer = PasswordChangeSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        service = IdentityService()
        service.change_password(
            request.user,
            serializer.validated_data["current_password"],
            serializer.validated_data["new_password"],
            except_session=request.auth.get("session_key") if request.auth else None,
        )
        return Response({"message": "Password changed successfully"})

    @action(detail=False, methods=["post"])
    def deactivate(self, request):
        """Deactivate account."""
        service = IdentityService()
        service.deactivate_user(request.user)
        return Response({"message": "Account deactivated"})

    @action(detail=False, methods=["get"])
    def sessions(self, request):
        """List active sessions."""
        sessions = UserSession.objects.filter(
            user=request.user,
            revoked_at__isnull=True,
            expires_at__gt=timezone.now(),
        )
        serializer = UserSessionSerializer(sessions, many=True, context={"request": request})
        return Response(serializer.data)

    @action(detail=False, methods=["delete"])
    def revoke_all_sessions(self, request):
        """Revoke all sessions except current."""
        service = IdentityService()
        current_session = request.auth.get("session_key") if request.auth else None
        count = service.revoke_all_sessions(request.user, except_session=current_session)
        return Response({"message": f"Revoked {count} sessions"})


class UserSessionViewSet(viewsets.GenericViewSet, mixins.DestroyModelMixin):
    """User session management."""
    serializer_class = UserSessionSerializer
    permission_classes = [IsAuthenticated]

    def get_queryset(self):
        return UserSession.objects.filter(user=self.request.user)

    def list(self, request):
        sessions = self.get_queryset().filter(
            revoked_at__isnull=True, expires_at__gt=timezone.now())
        serializer = UserSessionSerializer(
            sessions, many=True, context={"request": request})
        return Response(serializer.data)

    def destroy(self, request, *args, **kwargs):
        session = self.get_object()
        service = IdentityService()
        service.revoke_session(request.user, session.session_key)
        return Response(status=status.HTTP_204_NO_CONTENT)


class PersonalAccessTokenViewSet(viewsets.GenericViewSet):
    """Manage personal access tokens (MCP/API clients).

    Listing/creating/revoking requires a normal login session; PATs
    themselves are blocked by PersonalAccessTokenScopePermission,
    except ``GET /identity/tokens/me/`` self-inspection used by the
    MCP server to learn the token's scopes.
    """

    serializer_class = PersonalAccessTokenSerializer
    permission_classes = [IsAuthenticated]

    def get_queryset(self):
        return PersonalAccessToken.objects.filter(user=self.request.user)

    def list(self, request):
        serializer = self.get_serializer(self.get_queryset(), many=True)
        return Response(serializer.data)

    def create(self, request):
        from datetime import timedelta

        from modules.identity.application.tokens import (
            create_personal_access_token,
        )

        serializer = CreatePersonalAccessTokenSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        days = serializer.validated_data.get("expires_in_days")
        expires_at = timezone.now() + timedelta(days=days) if days else None
        record, plaintext = create_personal_access_token(
            request.user,
            serializer.validated_data["name"],
            serializer.validated_data.get("scopes") or ["read"],
            expires_at=expires_at,
        )
        data = self.get_serializer(record).data
        # Shown exactly once; only the hash is stored.
        data["token"] = plaintext
        return Response(data, status=status.HTTP_201_CREATED)

    def destroy(self, request, pk=None):
        record = self.get_object()
        if record.revoked_at is None:
            record.revoke()
        return Response(status=status.HTTP_204_NO_CONTENT)

    @action(detail=False, methods=["get"], url_path="me")
    def me(self, request):
        auth = getattr(request, "auth", None)
        if not isinstance(auth, PersonalAccessToken):
            return Response(
                {"detail": "Not authenticated with a personal access token."},
                status=status.HTTP_400_BAD_REQUEST,
            )
        data = self.get_serializer(auth).data
        data["user_id"] = str(request.user.id)
        return Response(data)


class McpAuditLogView(__import__("rest_framework.views", fromlist=["APIView"]).APIView):
    """Append/list MCP write+delete audit entries for the token owner."""

    permission_classes = [IsAuthenticated]

    def get(self, request):
        rows = McpAuditLog.objects.filter(user=request.user)[:200]
        return Response([
            {"id": str(r.id), "tool": r.tool, "kind": r.kind,
             "entity": r.entity, "status": r.status, "detail": r.detail,
             "token_id": str(r.token_id) if r.token_id else None,
             "created_at": r.created_at.isoformat()}
            for r in rows
        ])

    def post(self, request):
        auth = getattr(request, "auth", None)
        data = request.data or {}
        row = McpAuditLog.objects.create(
            user=request.user,
            token=auth if isinstance(auth, PersonalAccessToken) else None,
            tool=str(data.get("tool", ""))[:160],
            kind=str(data.get("kind", "write"))[:16],
            entity=str(data.get("entity", ""))[:255],
            status=str(data.get("status", "ok"))[:16],
            detail=str(data.get("detail", ""))[:255],
        )
        return Response({"id": str(row.id)}, status=status.HTTP_201_CREATED)
