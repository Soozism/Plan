"""Scope enforcement for personal access tokens.

JWT/session users are unaffected. A PAT may read with the ``read``
scope and mutate only with ``write``. PATs can never manage tokens,
passwords, sessions or account deactivation (no self-perpetuation).
"""
from rest_framework.permissions import SAFE_METHODS, BasePermission

from modules.identity.infrastructure.models import PersonalAccessToken

_PAT_FORBIDDEN_FRAGMENTS = (
    "/identity/tokens",
    "/identity/me/change_password",
    "/identity/me/deactivate",
    "/identity/me/sessions",
    "/identity/me/revoke_all_sessions",
    "/identity/sessions",
    "/identity/auth/",
)


def pat_may_access(record, method, path) -> bool:
    """Single source of truth for PAT scope/path rules."""
    if path.rstrip("/").endswith("/identity/mcp-audit") and method == "POST":
        return True  # append-only audit of the token's own actions
    if any(fragment in path for fragment in _PAT_FORBIDDEN_FRAGMENTS):
        return path.rstrip("/").endswith("/identity/tokens/me") and method in SAFE_METHODS
    if method in SAFE_METHODS:
        return record.has_scope(PersonalAccessToken.SCOPE_READ)
    return record.has_scope(PersonalAccessToken.SCOPE_WRITE)


class PersonalAccessTokenScopePermission(BasePermission):
    message = "This personal access token does not allow that operation."

    def has_permission(self, request, view):
        auth = getattr(request, "auth", None)
        if not isinstance(auth, PersonalAccessToken):
            return True
        return pat_may_access(auth, request.method, request.path)
