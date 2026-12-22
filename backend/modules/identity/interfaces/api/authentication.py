"""Session-aware JWT authentication.

Access tokens issued at login carry a ``session_key`` claim bound to a
``UserSession`` row. If that session has been revoked (logout-everywhere,
password change/reset, deactivation, explicit session revoke), the access
token is rejected immediately instead of staying valid until expiry.

Tokens without the claim (issued before this binding existed, or minted
outside the login flow) are accepted as before and simply expire; their
refresh tokens are still blacklisted on revocation when bound to a session.
"""
from rest_framework.exceptions import AuthenticationFailed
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
