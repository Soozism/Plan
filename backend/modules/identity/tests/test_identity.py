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
            password="password123",
        )

        with pytest.raises(Exception) as exc_info:
            service.register_user(
                email="test@example.com",
                password="password123",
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
            password="password123",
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
            password="password123",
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
            password="password123",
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
            password="password123",
        )
        token = service.request_password_reset("test@example.com")

        updated_user = service.reset_password(token.token, "newpassword123")

        assert updated_user.check_password("newpassword123")
        assert not updated_user.check_password("password123")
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
            password="password123",
        )

        updated_user = service.change_password(user, "password123", "newpassword123")

        assert updated_user.check_password("newpassword123")

    def test_change_password_wrong_current_raises(self):
        """Test changing password with wrong current password raises."""
        service = IdentityService()
        user = service.register_user(
            email="test@example.com",
            password="password123",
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
            password="password123",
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
            password="password123",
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
            password="password123",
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
            password="password123",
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
            password="password123",
        )
        service.deactivate_user(user)

        activated_user = service.activate_user(user)

        assert activated_user.is_active is True
