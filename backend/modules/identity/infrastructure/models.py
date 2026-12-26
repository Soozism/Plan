"""
Identity infrastructure models.
"""
import uuid
from django.db import models
from django.contrib.auth.models import AbstractBaseUser, BaseUserManager, PermissionsMixin
from django.utils import timezone
from django.utils.translation import gettext_lazy as _
from shared.database.models import UUIDModel, TimestampedModel, SoftDeleteModel


class UserManager(BaseUserManager):
    """Custom user manager."""

    def create_user(self, email, password=None, **extra_fields):
        if not email:
            raise ValueError("Email is required")
        # Emails are case-insensitive identifiers here; store lowercased
        # so uniqueness/login behave consistently.
        email = self.normalize_email(email.strip().lower())
        user = self.model(email=email, **extra_fields)
        user.set_password(password)
        user.save(using=self._db)
        return user

    def get_by_natural_key(self, email):
        # Login must not depend on the case the user typed (or the case
        # stored before emails were lowercased).
        return self.get(email__iexact=email)

    def create_superuser(self, email, password=None, **extra_fields):
        extra_fields.setdefault("is_staff", True)
        extra_fields.setdefault("is_superuser", True)
        extra_fields.setdefault("is_active", True)
        extra_fields.setdefault("is_verified", True)
        return self.create_user(email, password, **extra_fields)


class User(UUIDModel, TimestampedModel, SoftDeleteModel, AbstractBaseUser, PermissionsMixin):
    """Custom user model with email as username."""
    email = models.EmailField(_("email address"), unique=True, db_index=True)
    first_name = models.CharField(_("first name"), max_length=150, blank=True)
    last_name = models.CharField(_("last name"), max_length=150, blank=True)
    is_active = models.BooleanField(_("active"), default=True)
    is_verified = models.BooleanField(_("verified"), default=False)
    is_staff = models.BooleanField(_("staff status"), default=False)
    last_login = models.DateTimeField(_("last login"), null=True, blank=True)
    date_joined = models.DateTimeField(_("date joined"), default=timezone.now)

    # Additional fields
    timezone = models.CharField(max_length=50, default="UTC")
    locale = models.CharField(max_length=10, default="en-US")
    avatar = models.ImageField(upload_to="avatars/", null=True, blank=True)

    objects = UserManager()

    USERNAME_FIELD = "email"
    REQUIRED_FIELDS = ["first_name", "last_name"]

    class Meta:
        db_table = "identity_users"
        ordering = ["-date_joined"]
        indexes = [
            models.Index(fields=["email"]),
            models.Index(fields=["is_active", "is_verified"]),
        ]

    def __str__(self):
        return self.email

    def get_full_name(self):
        return f"{self.first_name} {self.last_name}".strip()

    def get_short_name(self):
        return self.first_name


class EmailVerificationToken(UUIDModel, TimestampedModel):
    """Email verification tokens."""
    user = models.ForeignKey(
        User,
        on_delete=models.CASCADE,
        related_name="verification_tokens",
    )
    token = models.CharField(max_length=255, unique=True, db_index=True)
    expires_at = models.DateTimeField(db_index=True)
    used_at = models.DateTimeField(null=True, blank=True)

    class Meta:
        db_table = "identity_email_verification_tokens"
        ordering = ["-created_at"]

    def is_valid(self) -> bool:
        return self.used_at is None and timezone.now() < self.expires_at

    def mark_used(self):
        self.used_at = timezone.now()
        self.save(update_fields=["used_at", "updated_at"])


class PasswordResetToken(UUIDModel, TimestampedModel):
    """Password reset tokens."""
    user = models.ForeignKey(
        User,
        on_delete=models.CASCADE,
        related_name="password_reset_tokens",
    )
    token = models.CharField(max_length=255, unique=True, db_index=True)
    expires_at = models.DateTimeField(db_index=True)
    used_at = models.DateTimeField(null=True, blank=True)

    class Meta:
        db_table = "identity_password_reset_tokens"
        ordering = ["-created_at"]

    def is_valid(self) -> bool:
        return self.used_at is None and timezone.now() < self.expires_at

    def mark_used(self):
        self.used_at = timezone.now()
        self.save(update_fields=["used_at", "updated_at"])


class UserSession(UUIDModel, TimestampedModel):
    """User session tracking."""
    user = models.ForeignKey(
        User,
        on_delete=models.CASCADE,
        related_name="sessions",
    )
    session_key = models.CharField(max_length=255, unique=True, db_index=True)
    # ``jti`` of the SimpleJWT refresh token issued for this session, so
    # revoking the session can blacklist the actual token (see
    # IdentityService._blacklist_refresh_tokens). Blank for sessions created
    # before this field existed / without a token.
    refresh_jti = models.CharField(max_length=255, blank=True, default="", db_index=True)
    ip_address = models.GenericIPAddressField(null=True, blank=True)
    user_agent = models.TextField(blank=True)
    expires_at = models.DateTimeField(db_index=True)
    revoked_at = models.DateTimeField(null=True, blank=True)

    class Meta:
        db_table = "identity_user_sessions"
        ordering = ["-created_at"]
        indexes = [
            models.Index(fields=["user", "revoked_at"]),
        ]

    def is_active(self) -> bool:
        return self.revoked_at is None and timezone.now() < self.expires_at

    def revoke(self):
        self.revoked_at = timezone.now()
        self.save(update_fields=["revoked_at", "updated_at"])


class PersonalAccessToken(UUIDModel, TimestampedModel):
    """Personal access token for API/MCP clients (e.g. Muse).

    Only a SHA-256 hash of the secret is stored; the plaintext is shown
    exactly once at creation. ``prefix`` is the public lookup part of
    the token (``pos_pat_<prefix>.<secret>``) and is safe to display.
    Scopes: ``read`` (safe methods) and optionally ``write``.
    """

    SCOPE_READ = "read"
    SCOPE_WRITE = "write"
    ALL_SCOPES = (SCOPE_READ, SCOPE_WRITE)

    user = models.ForeignKey(
        User, on_delete=models.CASCADE, related_name="personal_access_tokens"
    )
    name = models.CharField(max_length=120)
    prefix = models.CharField(max_length=32, unique=True, db_index=True)
    token_hash = models.CharField(max_length=64)
    scopes = models.JSONField(default=list)
    expires_at = models.DateTimeField(null=True, blank=True, db_index=True)
    last_used_at = models.DateTimeField(null=True, blank=True)
    revoked_at = models.DateTimeField(null=True, blank=True)

    class Meta:
        db_table = "identity_personal_access_tokens"
        ordering = ["-created_at"]
        indexes = [models.Index(fields=["user", "revoked_at"])]

    def __str__(self):
        return f"{self.name} ({self.prefix})"

    @property
    def is_active_token(self) -> bool:
        if self.revoked_at is not None:
            return False
        return self.expires_at is None or timezone.now() < self.expires_at

    def has_scope(self, scope: str) -> bool:
        return scope in (self.scopes or [])

    def revoke(self):
        self.revoked_at = timezone.now()
        self.save(update_fields=["revoked_at", "updated_at"])


class McpAuditLog(UUIDModel, TimestampedModel):
    """Append-only audit of MCP write/delete actions (no secrets)."""

    user = models.ForeignKey(User, on_delete=models.CASCADE, related_name="mcp_audit_logs")
    token = models.ForeignKey(
        PersonalAccessToken, on_delete=models.SET_NULL, null=True, blank=True,
        related_name="audit_logs",
    )
    tool = models.CharField(max_length=160)
    kind = models.CharField(max_length=16)  # write | delete
    entity = models.CharField(max_length=255, blank=True, default="")
    status = models.CharField(max_length=16, default="ok")  # ok | error
    detail = models.CharField(max_length=255, blank=True, default="")

    class Meta:
        db_table = "identity_mcp_audit_logs"
        ordering = ["-created_at"]
        indexes = [models.Index(fields=["user", "-created_at"])]
