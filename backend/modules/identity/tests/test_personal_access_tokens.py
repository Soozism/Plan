"""Personal access tokens: creation, scopes, revocation, isolation."""
import pytest
from django.contrib.auth import get_user_model
from rest_framework.test import APIClient

User = get_user_model()
PASSWORD = "Str0ng!Passw0rd#42"


@pytest.fixture
def owner(db):
    return User.objects.create_user(
        email="owner@example.com", password=PASSWORD,
        first_name="O", last_name="W",
    )


@pytest.fixture
def other(db):
    return User.objects.create_user(
        email="other@example.com", password=PASSWORD,
        first_name="X", last_name="Y",
    )


def _client(user=None, token=None):
    client = APIClient()
    if token:
        client.credentials(HTTP_AUTHORIZATION=f"Bearer {token}")
    elif user is not None:
        client.force_authenticate(user=user)
    return client


def _create(user, scopes=("read",), **extra):
    response = _client(user).post(
        "/api/v1/identity/tokens/",
        {"name": "Muse MCP", "scopes": list(scopes), **extra},
        format="json",
    )
    assert response.status_code == 201, response.content
    return response.json()


@pytest.mark.django_db
def test_create_shows_plaintext_once_and_stores_only_hash(owner):
    data = _create(owner, scopes=("read", "write"), expires_in_days=30)
    assert data["token"].startswith("pos_pat_")
    assert data["scopes"] == ["read", "write"]
    assert data["expires_at"] is not None

    listed = _client(owner).get("/api/v1/identity/tokens/")
    assert listed.status_code == 200
    rows = listed.json()
    rows = rows["results"] if isinstance(rows, dict) else rows
    assert len(rows) == 1
    assert "token" not in rows[0] and "token_hash" not in rows[0]

    from modules.identity.infrastructure.models import PersonalAccessToken

    record = PersonalAccessToken.objects.get()
    assert data["token"].split(".", 1)[1] not in record.token_hash
    assert len(record.token_hash) == 64


@pytest.mark.django_db
def test_read_token_can_read_but_not_write(owner):
    token = _create(owner, scopes=("read",))["token"]
    client = _client(token=token)
    assert client.get("/api/v1/core/areas/").status_code == 200
    denied = client.post(
        "/api/v1/core/areas/", {"name": "Nope"}, format="json"
    )
    assert denied.status_code == 403


@pytest.mark.django_db
def test_write_token_can_write_and_self_inspect(owner):
    token = _create(owner, scopes=("read", "write"))["token"]
    client = _client(token=token)
    created = client.post(
        "/api/v1/core/areas/", {"name": "Work"}, format="json"
    )
    assert created.status_code in (200, 201), created.content
    me = client.get("/api/v1/identity/tokens/me/")
    assert me.status_code == 200
    assert me.json()["scopes"] == ["read", "write"]
    assert me.json()["last_used_at"] is not None


@pytest.mark.django_db
def test_pat_cannot_manage_tokens_or_password(owner):
    token = _create(owner, scopes=("read", "write"))["token"]
    client = _client(token=token)
    assert client.get("/api/v1/identity/tokens/").status_code == 403
    assert client.post(
        "/api/v1/identity/tokens/", {"name": "evil"}, format="json"
    ).status_code == 403
    assert client.post(
        "/api/v1/identity/me/change_password/", {}, format="json"
    ).status_code == 403


@pytest.mark.django_db
def test_revoked_and_expired_tokens_rejected(owner):
    from datetime import timedelta

    from django.utils import timezone

    from modules.identity.application.tokens import create_personal_access_token

    data = _create(owner)
    token_id, token = data["id"], data["token"]
    assert _client(owner).delete(
        f"/api/v1/identity/tokens/{token_id}/"
    ).status_code == 204
    assert _client(token=token).get("/api/v1/core/areas/").status_code == 401

    _, expired = create_personal_access_token(
        owner, "old", ["read"], expires_at=timezone.now() - timedelta(days=1)
    )
    assert _client(token=expired).get("/api/v1/core/areas/").status_code == 401
    assert _client(token="pos_pat_deadbeef.nope").get(
        "/api/v1/core/areas/"
    ).status_code == 401


@pytest.mark.django_db
def test_cross_owner_isolation(owner, other):
    owner_token = _create(owner, scopes=("read", "write"))["token"]
    _client(token=owner_token).post(
        "/api/v1/core/areas/", {"name": "OwnerOnly"}, format="json"
    )
    other_token = _create(other, scopes=("read", "write"))["token"]
    response = _client(token=other_token).get("/api/v1/core/areas/")
    assert response.status_code == 200
    body = response.json()
    rows = body["results"] if isinstance(body, dict) else body
    assert all(row.get("name") != "OwnerOnly" for row in rows)
    # Other user cannot revoke owner's token.
    owner_token_id = _client(owner).get("/api/v1/identity/tokens/").json()
    rows = owner_token_id["results"] if isinstance(owner_token_id, dict) else owner_token_id
    assert _client(other).delete(
        f"/api/v1/identity/tokens/{rows[0]['id']}/"
    ).status_code == 404


@pytest.mark.django_db
def test_mcp_audit_log_append_and_owner_isolation(owner, other):
    read_token = _create(owner, scopes=["read"])["token"]
    # Even a read-scope PAT may append its own audit entries.
    response = _client(token=read_token).post(
        "/api/v1/identity/mcp-audit/",
        {"tool": "delete_planner_tasks_by_id", "kind": "delete",
         "entity": "abc", "status": "error", "detail": "403"},
        format="json",
    )
    assert response.status_code == 201
    rows = _client(token=read_token).get("/api/v1/identity/mcp-audit/").json()
    assert rows and rows[0]["tool"] == "delete_planner_tasks_by_id"
    other_token = _create(other, scopes=["read"])["token"]
    assert _client(token=other_token).get(
        "/api/v1/identity/mcp-audit/").json() == []
