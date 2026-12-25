"""
Identity application services.
"""
import uuid
from datetime import timedelta
from django.utils import timezone
from django.conf import settings
from django.contrib.auth.password_validation import validate_password
from django.core.exceptions import ValidationError as DjangoValidationError
from django.core.mail import send_mail
from modules.identity.infrastructure.models import (
    User, EmailVerificationToken, PasswordResetToken, UserSession
)
from shared.domain.exceptions import ValidationError, NotFoundError, PermissionError
from shared.domain.value_objects import Email


def _validate_new_password(password, user=None):
    """Apply settings.AUTH_PASSWORD_VALIDATORS (previously unused)."""
    try:
        validate_password(password, user=user)
    except DjangoValidationError as exc:
        raise ValidationError(
            "Password does not meet the password policy",
            field="password",
            messages=list(exc.messages),
        )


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
        try:
            email_obj = Email(value=email)
        except ValueError:
            raise ValidationError("Invalid email address", field="email")

        if User.objects.filter(email__iexact=email_obj.value).exists():
            raise ValidationError("User with this email already exists", field="email")

        _validate_new_password(
            password,
            user=User(email=email_obj.value, first_name=first_name,
                      last_name=last_name),
        )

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
            user = User.objects.get(email__iexact=(email or "").strip())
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
        _validate_new_password(new_password, user=user)
        user.set_password(new_password)
        user.save(update_fields=["password", "updated_at"])
        reset_token.mark_used()

        # Revoke all sessions (and blacklist their refresh tokens)
        self.revoke_all_sessions(user)

        return user

    def change_password(
        self,
        user: User,
        current_password: str,
        new_password: str,
        except_session: str | None = None,
    ) -> User:
        """Change password for authenticated user."""
        if not user.check_password(current_password):
            raise ValidationError("Current password is incorrect")

        _validate_new_password(new_password, user=user)
        user.set_password(new_password)
        user.save(update_fields=["password", "updated_at"])

        # Revoke other sessions (and blacklist their refresh tokens)
        self.revoke_all_sessions(user, except_session=except_session)

        return user

    def create_session(
        self,
        user: User,
        ip_address: str | None = None,
        user_agent: str = "",
        refresh_jti: str = "",
    ) -> UserSession:
        """Create a new user session, bound to the issued refresh token."""
        session = UserSession.objects.create(
            user=user,
            session_key=uuid.uuid4().hex,
            refresh_jti=refresh_jti,
            ip_address=ip_address,
            user_agent=user_agent,
            expires_at=timezone.now() + timedelta(days=30),
        )
        user.last_login = timezone.now()
        user.save(update_fields=["last_login", "updated_at"])
        return session

    @staticmethod
    def _blacklist_refresh_tokens(refresh_jtis) -> None:
        """Blacklist SimpleJWT refresh tokens by ``jti``.

        ``rest_framework_simplejwt.token_blacklist`` is in INSTALLED_APPS and
        ROTATE_REFRESH_TOKENS/BLACKLIST_AFTER_ROTATION are on, so a
        blacklisted refresh token can no longer mint access tokens. Access
        tokens carrying the ``session_key`` claim are rejected immediately by
        SessionAwareJWTAuthentication; legacy access tokens without the claim
        simply expire (<= JWT_ACCESS_TOKEN_LIFETIME_MINUTES).
        """
        jtis = [jti for jti in refresh_jtis if jti]
        if not jtis:
            return
        from rest_framework_simplejwt.token_blacklist.models import (
            BlacklistedToken,
            OutstandingToken,
        )

        for outstanding in OutstandingToken.objects.filter(jti__in=jtis):
            BlacklistedToken.objects.get_or_create(token=outstanding)

    def revoke_session(self, user: User, session_key: str) -> bool:
        """Revoke a specific session and blacklist its refresh token."""
        try:
            session = UserSession.objects.get(user=user, session_key=session_key)
        except UserSession.DoesNotExist:
            return False
        self._blacklist_refresh_tokens([session.refresh_jti])
        session.revoke()
        return True

    def revoke_all_sessions(self, user: User, except_session: str | None = None) -> int:
        """Revoke all user sessions except optionally one, blacklisting tokens."""
        qs = UserSession.objects.filter(user=user, revoked_at__isnull=True)
        if except_session:
            qs = qs.exclude(session_key=except_session)
        refresh_jtis = list(qs.values_list("refresh_jti", flat=True))
        count = qs.update(revoked_at=timezone.now(), updated_at=timezone.now())
        self._blacklist_refresh_tokens(refresh_jtis)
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
