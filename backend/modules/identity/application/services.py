"""
Identity application services.
"""
import uuid
from datetime import timedelta
from django.utils import timezone
from django.conf import settings
from django.core.mail import send_mail
from modules.identity.infrastructure.models import (
    User, EmailVerificationToken, PasswordResetToken, UserSession
)
from shared.domain.exceptions import ValidationError, NotFoundError, PermissionError
from shared.domain.value_objects import Email


class IdentityService:
    """Identity management service."""

    def register_user(
        self,
        email: str,
        password: str,
        first_name: str = "",
        last_name: str = "",
    ) -> User:
        """Register a new user."""
        email_obj = Email(value=email)

        if User.objects.filter(email=email_obj.value).exists():
            raise ValidationError("User with this email already exists", field="email")

        user = User.objects.create_user(
            email=email_obj.value,
            password=password,
            first_name=first_name,
            last_name=last_name,
        )

        # Send verification email
        self.send_verification_email(user)

        return user

    def send_verification_email(self, user: User) -> EmailVerificationToken:
        """Send email verification token."""
        # Invalidate old tokens
        EmailVerificationToken.objects.filter(user=user, used_at__isnull=True).update(used_at=timezone.now())

        token = EmailVerificationToken.objects.create(
            user=user,
            token=uuid.uuid4().hex,
            expires_at=timezone.now() + timedelta(hours=24),
        )

        # Send email (in production, use async task)
        verification_url = f"{settings.FRONTEND_URL}/verify-email?token={token.token}"
        send_mail(
            subject="Verify your Personal OS account",
            message=f"Click here to verify your email: {verification_url}",
            from_email=settings.DEFAULT_FROM_EMAIL,
            recipient_list=[user.email],
            fail_silently=True,
        )

        return token

    def verify_email(self, token: str) -> User:
        """Verify email with token."""
        try:
            verification_token = EmailVerificationToken.objects.get(token=token)
        except EmailVerificationToken.DoesNotExist:
            raise ValidationError("Invalid verification token")

        if not verification_token.is_valid():
            raise ValidationError("Verification token has expired or been used")

        user = verification_token.user
        user.is_verified = True
        user.save(update_fields=["is_verified", "updated_at"])
        verification_token.mark_used()

        return user

    def request_password_reset(self, email: str) -> PasswordResetToken | None:
        """Request password reset (always returns None to prevent enumeration)."""
        try:
            user = User.objects.get(email=email)
        except User.DoesNotExist:
            return None  # Don't reveal if email exists

        # Invalidate old tokens
        PasswordResetToken.objects.filter(user=user, used_at__isnull=True).update(used_at=timezone.now())

        token = PasswordResetToken.objects.create(
            user=user,
            token=uuid.uuid4().hex,
            expires_at=timezone.now() + timedelta(hours=1),
        )

        # Send email
        reset_url = f"{settings.FRONTEND_URL}/reset-password?token={token.token}"
        send_mail(
            subject="Reset your Personal OS password",
            message=f"Click here to reset your password: {reset_url}",
            from_email=settings.DEFAULT_FROM_EMAIL,
            recipient_list=[user.email],
            fail_silently=True,
        )

        return token

    def reset_password(self, token: str, new_password: str) -> User:
        """Reset password with token."""
        try:
            reset_token = PasswordResetToken.objects.get(token=token)
        except PasswordResetToken.DoesNotExist:
            raise ValidationError("Invalid reset token")

        if not reset_token.is_valid():
            raise ValidationError("Reset token has expired or been used")

        user = reset_token.user
        user.set_password(new_password)
        user.save(update_fields=["password", "updated_at"])
        reset_token.mark_used()

        # Revoke all sessions for security
        UserSession.objects.filter(user=user, revoked_at__isnull=True).update(
            revoked_at=timezone.now(), updated_at=timezone.now()
        )

        return user

    def change_password(self, user: User, current_password: str, new_password: str) -> User:
        """Change password for authenticated user."""
        if not user.check_password(current_password):
            raise ValidationError("Current password is incorrect")

        user.set_password(new_password)
        user.save(update_fields=["password", "updated_at"])

        # Revoke other sessions
        UserSession.objects.filter(user=user, revoked_at__isnull=True).exclude(
            session_key=user.session_key if hasattr(user, "session_key") else ""
        ).update(revoked_at=timezone.now(), updated_at=timezone.now())

        return user

    def create_session(
        self,
        user: User,
        ip_address: str | None = None,
        user_agent: str = "",
    ) -> UserSession:
        """Create a new user session."""
        session = UserSession.objects.create(
            user=user,
            session_key=uuid.uuid4().hex,
            ip_address=ip_address,
            user_agent=user_agent,
            expires_at=timezone.now() + timedelta(days=30),
        )
        user.last_login = timezone.now()
        user.save(update_fields=["last_login", "updated_at"])
        return session

    def revoke_session(self, user: User, session_key: str) -> bool:
        """Revoke a specific session."""
        try:
            session = UserSession.objects.get(user=user, session_key=session_key)
            session.revoke()
            return True
        except UserSession.DoesNotExist:
            return False

    def revoke_all_sessions(self, user: User, except_session: str | None = None) -> int:
        """Revoke all user sessions except optionally one."""
        qs = UserSession.objects.filter(user=user, revoked_at__isnull=True)
        if except_session:
            qs = qs.exclude(session_key=except_session)
        count = qs.count()
        qs.update(revoked_at=timezone.now(), updated_at=timezone.now())
        return count

    def deactivate_user(self, user: User) -> User:
        """Deactivate user account."""
        user.is_active = False
        user.save(update_fields=["is_active", "updated_at"])
        # Revoke all sessions
        self.revoke_all_sessions(user)
        return user

    def activate_user(self, user: User) -> User:
        """Activate user account."""
        user.is_active = True
        user.save(update_fields=["is_active", "updated_at"])
        return user
