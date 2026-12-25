"""
Tests for identity module.
"""
import pytest
from django.contrib.auth import get_user_model
from modules.identity.application.services import IdentityService
from modules.identity.infrastructure.models import User, EmailVerificationToken, PasswordResetToken, UserSession

UserModel = get_user_model()


@pytest.mark.django_db
class TestUserRegistration:
    """Test user registration."""

    def test_register_user(self):
        """Test registering a new user."""
        service = IdentityService()
        user = service.register_user(
            email="test@example.com",
            password="securepassword123",
            first_name="John",
            last_name="Doe",
        )

        assert user.email == "test@example.com"
        assert user.first_name == "John"
        assert user.last_name == "Doe"
        assert user.is_active is True
        assert user.is_verified is False
        assert user.check_password("securepassword123")

    def test_register_duplicate_email_raises(self):
        """Test that duplicate email raises error."""
        service = IdentityService()
        service.register_user(
            email="test@example.com",
            password="Str0ng-Pass-2026!",
        )

        with pytest.raises(Exception) as exc_info:
            service.register_user(
                email="test@example.com",
                password="Str0ng-Pass-2026!",
            )
        assert "already exists" in str(exc_info.value).lower()


@pytest.mark.django_db
class TestEmailVerification:
    """Test email verification."""

    def test_send_verification_email(self):
        """Test sending verification email creates token."""
        service = IdentityService()
        user = service.register_user(
            email="test@example.com",
            password="Str0ng-Pass-2026!",
        )

        token = service.send_verification_email(user)

        assert token is not None
        assert token.user == user
        assert token.is_valid()

    def test_verify_email(self):
        """Test verifying email with token."""
        service = IdentityService()
        user = service.register_user(
            email="test@example.com",
            password="Str0ng-Pass-2026!",
        )
        token = service.send_verification_email(user)

        verified_user = service.verify_email(token.token)

        assert verified_user.is_verified is True
        token.refresh_from_db()
        assert not token.is_valid()  # Token should be marked used


@pytest.mark.django_db
class TestPasswordReset:
    """Test password reset."""

    def test_request_password_reset(self):
        """Test requesting password reset."""
        service = IdentityService()
        user = service.register_user(
            email="test@example.com",
            password="Str0ng-Pass-2026!",
        )

        # Should not raise even if email doesn't exist
        token = service.request_password_reset("nonexistent@example.com")
        assert token is None

        token = service.request_password_reset("test@example.com")
        assert token is not None
        assert token.user == user
        assert token.is_valid()

    def test_reset_password(self):
        """Test resetting password with token."""
        service = IdentityService()
        user = service.register_user(
            email="test@example.com",
            password="Str0ng-Pass-2026!",
        )
        token = service.request_password_reset("test@example.com")

        updated_user = service.reset_password(token.token, "newpassword123")

        assert updated_user.check_password("newpassword123")
        assert not updated_user.check_password("Str0ng-Pass-2026!")
        token.refresh_from_db()
        assert not token.is_valid()


@pytest.mark.django_db
class TestPasswordChange:
    """Test password change."""

    def test_change_password(self):
        """Test changing password for authenticated user."""
        service = IdentityService()
        user = service.register_user(
            email="test@example.com",
            password="Str0ng-Pass-2026!",
        )

        updated_user = service.change_password(user, "Str0ng-Pass-2026!", "newpassword123")

        assert updated_user.check_password("newpassword123")

    def test_change_password_wrong_current_raises(self):
        """Test changing password with wrong current password raises."""
        service = IdentityService()
        user = service.register_user(
            email="test@example.com",
            password="Str0ng-Pass-2026!",
        )

        with pytest.raises(Exception) as exc_info:
            service.change_password(user, "wrongpassword", "newpassword123")
        assert "incorrect" in str(exc_info.value).lower()


@pytest.mark.django_db
class TestUserSessions:
    """Test user session management."""

    def test_create_session(self):
        """Test creating a user session."""
        service = IdentityService()
        user = service.register_user(
            email="test@example.com",
            password="Str0ng-Pass-2026!",
        )

        session = service.create_session(user, ip_address="127.0.0.1", user_agent="Test Agent")

        assert session.user == user
        assert session.ip_address == "127.0.0.1"
        assert session.user_agent == "Test Agent"
        assert session.is_active()

    def test_revoke_session(self):
        """Test revoking a session."""
        service = IdentityService()
        user = service.register_user(
            email="test@example.com",
            password="Str0ng-Pass-2026!",
        )
        session = service.create_session(user)

        result = service.revoke_session(user, session.session_key)

        assert result is True
        session.refresh_from_db()
        assert not session.is_active()

    def test_revoke_all_sessions(self):
        """Test revoking all sessions."""
        service = IdentityService()
        user = service.register_user(
            email="test@example.com",
            password="Str0ng-Pass-2026!",
        )
        session1 = service.create_session(user)
        session2 = service.create_session(user)

        count = service.revoke_all_sessions(user, except_session=session1.session_key)

        assert count == 1
        session2.refresh_from_db()
        assert not session2.is_active()
        assert session1.is_active()


@pytest.mark.django_db
class TestUserActivation:
    """Test user activation/deactivation."""

    def test_deactivate_user(self):
        """Test deactivating user."""
        service = IdentityService()
        user = service.register_user(
            email="test@example.com",
            password="Str0ng-Pass-2026!",
        )
        service.create_session(user)

        deactivated_user = service.deactivate_user(user)

        assert deactivated_user.is_active is False
        assert UserSession.objects.filter(user=user, revoked_at__isnull=True).count() == 0

    def test_activate_user(self):
        """Test activating user."""
        service = IdentityService()
        user = service.register_user(
            email="test@example.com",
            password="Str0ng-Pass-2026!",
        )
        service.deactivate_user(user)

        activated_user = service.activate_user(user)

        assert activated_user.is_active is True


@pytest.mark.django_db
class TestSessionRevocationBlacklistsTokens:
    """Regression: revoking a session must invalidate its JWTs.

    Previously sessions were decorative: revoking one left the refresh
    token usable and the access token valid until expiry.
    """

    def _login(self, client):
        get_user_model().objects.create_user(
            email="revoke@example.com", password="securepassword123"
        )
        response = client.post(
            "/api/v1/identity/auth/login/",
            {"email": "revoke@example.com", "password": "securepassword123"},
            format="json",
        )
        assert response.status_code == 200, response.content
        return response.data

    def test_login_binds_session_to_refresh_token(self):
        from rest_framework.test import APIClient
        from rest_framework_simplejwt.tokens import RefreshToken

        data = self._login(APIClient())
        session = UserSession.objects.get(session_key=data["session_key"])
        assert session.refresh_jti == RefreshToken(data["refresh"])["jti"]
        assert RefreshToken(data["refresh"])["session_key"] == data["session_key"]

    def test_revoked_session_tokens_are_rejected(self):
        from rest_framework.test import APIClient

        client = APIClient()
        data = self._login(client)
        user = get_user_model().objects.get(email="revoke@example.com")

        IdentityService().revoke_session(user, data["session_key"])

        # Refresh token is blacklisted.
        refresh_response = client.post(
            "/api/v1/identity/auth/token/refresh/",
            {"refresh": data["refresh"]},
            format="json",
        )
        assert refresh_response.status_code == 401

        # Access token carrying the revoked session claim is rejected now,
        # not only at expiry.
        client.credentials(HTTP_AUTHORIZATION=f"Bearer {data['access']}")
        me_response = client.get("/api/v1/identity/me/")
        assert me_response.status_code == 401

    def test_refresh_rotation_keeps_session_binding(self):
        from rest_framework.test import APIClient
        from rest_framework_simplejwt.tokens import RefreshToken

        client = APIClient()
        data = self._login(client)
        response = client.post(
            "/api/v1/identity/auth/token/refresh/",
            {"refresh": data["refresh"]},
            format="json",
        )
        assert response.status_code == 200, response.content
        new_refresh = RefreshToken(response.data["refresh"])
        assert new_refresh["session_key"] == data["session_key"]
        session = UserSession.objects.get(session_key=data["session_key"])
        assert session.refresh_jti == new_refresh["jti"]

    def test_sessions_list_marks_current_session(self):
        # Regression: is_current read getattr(request.auth, "session_key")
        # but request.auth is a SimpleJWT token, so it was always False.
        from rest_framework.test import APIClient

        client = APIClient()
        data = self._login(client)
        user = get_user_model().objects.get(email="revoke@example.com")
        other = IdentityService().create_session(user)

        client.credentials(HTTP_AUTHORIZATION=f"Bearer {data['access']}")
        response = client.get("/api/v1/identity/me/sessions/")

        assert response.status_code == 200, response.content
        by_key = {s["session_key"]: s for s in response.data}
        assert by_key[data["session_key"]]["is_current"] is True
        assert by_key[other.session_key]["is_current"] is False


@pytest.mark.django_db
class TestIdentityAuditRegression:
    """Regression tests from the Slice A audit."""

    def test_register_weak_password_is_400(self):
        from rest_framework.test import APIClient

        response = APIClient().post(
            "/api/v1/identity/auth/register/",
            {
                "email": "weak@example.com",
                "password": "12345678",
                "password_confirm": "12345678",
            },
            format="json",
        )
        assert response.status_code == 400, response.content

    def test_register_duplicate_email_different_case_is_400(self):
        from rest_framework.test import APIClient

        UserModel.objects.create_user(
            email="case@example.com", password="Str0ng-Pass-2026!"
        )
        response = APIClient().post(
            "/api/v1/identity/auth/register/",
            {
                "email": "CASE@example.com",
                "password": "Str0ng-Pass-2026!",
                "password_confirm": "Str0ng-Pass-2026!",
            },
            format="json",
        )
        assert response.status_code == 400, response.content

    def test_login_email_case_insensitive(self):
        from rest_framework.test import APIClient

        UserModel.objects.create_user(
            email="login@example.com", password="Str0ng-Pass-2026!"
        )
        response = APIClient().post(
            "/api/v1/identity/auth/login/",
            {"email": "LOGIN@example.com", "password": "Str0ng-Pass-2026!"},
            format="json",
        )
        assert response.status_code == 200, response.content

    def test_sessions_list_excludes_expired(self):
        from datetime import timedelta

        from django.utils import timezone
        from rest_framework.test import APIClient

        user = UserModel.objects.create_user(
            email="sessions@example.com", password="Str0ng-Pass-2026!"
        )
        UserSession.objects.create(
            user=user, session_key="expired-session",
            expires_at=timezone.now() - timedelta(days=1),
        )
        UserSession.objects.create(
            user=user, session_key="active-session",
            expires_at=timezone.now() + timedelta(days=1),
        )
        client = APIClient()
        client.force_authenticate(user=user)
        response = client.get("/api/v1/identity/me/sessions/")
        assert response.status_code == 200, response.content
        keys = [s["session_key"] for s in response.data]
        assert keys == ["active-session"]

    def test_profile_patch_invalid_timezone_is_400(self):
        from rest_framework.test import APIClient

        user = UserModel.objects.create_user(
            email="profile@example.com", password="Str0ng-Pass-2026!"
        )
        client = APIClient()
        client.force_authenticate(user=user)
        response = client.patch(
            "/api/v1/identity/me/", {"timezone": "Nope/Zone"}, format="json"
        )
        assert response.status_code == 400, response.content
