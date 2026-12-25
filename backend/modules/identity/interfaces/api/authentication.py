"""Session-aware JWT authentication.

Access tokens issued at login carry a ``session_key`` claim bound to a
``UserSession`` row. If that session has been revoked (logout-everywhere,
password change/reset, deactivation, explicit session revoke), the access
token is rejected immediately instead of staying valid until expiry.

Tokens without the claim (issued before this binding existed, or minted
outside the login flow) are accepted as before and simply expire; their
refresh tokens are still blacklisted on revocation when bound to a session.
"""
from rest_framework.exceptions import AuthenticationFailed, PermissionDenied
from rest_framework_simplejwt.authentication import JWTAuthentication

from modules.identity.infrastructure.models import UserSession


class SessionAwareJWTAuthentication(JWTAuthentication):
    def get_user(self, validated_token):
        user = super().get_user(validated_token)
        session_key = validated_token.get("session_key")
        if session_key:
            session = UserSession.objects.filter(
                user=user, session_key=session_key
            ).first()
            if session is None or not session.is_active():
                raise AuthenticationFailed(
                    "Session has been revoked", code="session_revoked"
                )
        return user


class PersonalAccessTokenAuthentication:
    """Bearer personal-access-token auth for API/MCP clients.

    Only engages for tokens with the ``pos_pat_`` prefix; anything else
    returns None so JWT/session auth handles it. On success
    ``request.auth`` is the PersonalAccessToken record (with scopes).
    """

    keyword = "Bearer"

    def authenticate(self, request):
        header = request.headers.get("Authorization", "")
        parts = header.split()
        if len(parts) != 2 or parts[0].lower() != self.keyword.lower():
            return None
        from modules.identity.application.tokens import (
            TOKEN_PREFIX,
            verify_personal_access_token,
        )

        if not parts[1].startswith(TOKEN_PREFIX):
            return None
        record = verify_personal_access_token(parts[1])
        if record is None:
            raise AuthenticationFailed(
                "Invalid, expired or revoked personal access token",
                code="invalid_personal_access_token",
            )
        # Enforce scopes here as well as in the permission class: many
        # views pin permission_classes=[IsAuthenticated], which would
        # otherwise bypass the default scope permission entirely.
        from modules.identity.interfaces.api.permissions import (
            pat_may_access,
        )

        if not pat_may_access(record, request.method, request.path):
            raise PermissionDenied(
                "This personal access token does not allow that operation.",
                code="pat_scope_forbidden",
            )
        return (record.user, record)

    def authenticate_header(self, request):
        return self.keyword
