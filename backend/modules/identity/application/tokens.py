"""Personal access token creation/verification.

Token format: ``pos_pat_<prefix>.<secret>``. Only the SHA-256 hash of
the secret is stored. The plaintext is returned once at creation and
must never be logged.
"""
import hashlib
import hmac
import secrets

from django.utils import timezone

from modules.identity.infrastructure.models import PersonalAccessToken

TOKEN_PREFIX = "pos_pat_"


def _hash_secret(secret: str) -> str:
    return hashlib.sha256(secret.encode("utf-8")).hexdigest()


def create_personal_access_token(user, name, scopes, expires_at=None):
    """Create a token; returns (record, plaintext_shown_once)."""
    clean_scopes = [s for s in PersonalAccessToken.ALL_SCOPES if s in (scopes or [])]
    if PersonalAccessToken.SCOPE_READ not in clean_scopes:
        clean_scopes.insert(0, PersonalAccessToken.SCOPE_READ)
    prefix = secrets.token_hex(6)
    while PersonalAccessToken.objects.filter(prefix=prefix).exists():
        prefix = secrets.token_hex(6)
    secret = secrets.token_urlsafe(32)
    record = PersonalAccessToken.objects.create(
        user=user,
        name=name.strip()[:120] or "MCP token",
        prefix=prefix,
        token_hash=_hash_secret(secret),
        scopes=clean_scopes,
        expires_at=expires_at,
    )
    return record, f"{TOKEN_PREFIX}{prefix}.{secret}"


def verify_personal_access_token(raw: str):
    """Return the token record if ``raw`` is valid, else None."""
    if not raw or not raw.startswith(TOKEN_PREFIX):
        return None
    body = raw[len(TOKEN_PREFIX):]
    prefix, dot, secret = body.partition(".")
    if not dot or not prefix or not secret:
        return None
    record = (
        PersonalAccessToken.objects.select_related("user")
        .filter(prefix=prefix)
        .first()
    )
    if record is None:
        return None
    if not hmac.compare_digest(record.token_hash, _hash_secret(secret)):
        return None
    if not record.is_active_token or not record.user.is_active:
        return None
    # Throttled last-used bookkeeping (at most one write per minute).
    now = timezone.now()
    if record.last_used_at is None or (now - record.last_used_at).total_seconds() > 60:
        PersonalAccessToken.objects.filter(pk=record.pk).update(last_used_at=now)
        record.last_used_at = now
    return record
