"""Phase 6 (68 export/share, 69 hardening) tests."""
import json

import pytest
from django.contrib.auth import get_user_model
from django.core.management import call_command
from django.core.management.base import CommandError
from rest_framework.test import APIClient

from modules.core.infrastructure.models import UserSettings
from modules.planner.infrastructure.models import Task
from modules.relations.infrastructure.models import CanvasBoard

UserModel = get_user_model()


@pytest.fixture
def client(authenticated_client, user):
    UserSettings.objects.update_or_create(
        owner=user, defaults={"timezone": "Asia/Tehran"})
    return authenticated_client


@pytest.mark.django_db
def test_export_json_and_csv(client, user):
    Task.objects.create(owner=user, title="تسک خروجی", status="todo")
    other = UserModel.objects.create_user(
        email="other6@example.com", password="x-password-123")
    Task.objects.create(owner=other, title="تسک دیگری", status="todo")

    resp = client.get("/api/v1/core/export/")
    assert resp.status_code == 200
    data = resp.json()
    assert data["format"] == "personal-os-export-v1"
    titles = [r["title"] for r in data["modules"]["planner"]["task"]]
    assert titles == ["تسک خروجی"]
    assert "password" not in json.dumps(data)

    resp = client.get("/api/v1/core/export/planner.csv")
    assert resp.status_code == 200
    assert resp["Content-Type"].startswith("text/csv")
    assert "تسک خروجی" in resp.content.decode()
    assert "تسک دیگری" not in resp.content.decode()

    resp = client.get("/api/v1/core/export/planner/task.csv")
    assert resp.status_code == 200
    assert "تسک خروجی" in resp.content.decode()

    resp = client.get("/api/v1/core/export/?format=csv")
    assert resp.status_code == 200
    assert "__module" in resp.content.decode().splitlines()[0]

    assert client.get("/api/v1/core/export/nope.csv").status_code == 404
    assert APIClient().get("/api/v1/core/export/").status_code in (401, 403)


@pytest.mark.django_db
def test_board_share_link_readonly_and_revoke(client, user):
    board = CanvasBoard.objects.create(owner=user, name="نقشه مهاجرت")
    resp = client.post(
        f"/api/v1/relations/canvas/boards/{board.id}/shares/",
        {"read_only": True}, format="json")
    assert resp.status_code == 201, resp.content
    share = resp.json()
    token = share["token"]
    assert token and share["is_active"]

    public = APIClient()  # signed out: token is the credential
    resp = public.get(f"/api/v1/relations/canvas/shared/{token}/")
    assert resp.status_code == 200, resp.content
    assert resp.json()["board"]["name"] == "نقشه مهاجرت"
    assert resp.json()["read_only"] is True
    # Read-only: writes are not implemented on the public route.
    assert public.post(
        f"/api/v1/relations/canvas/shared/{token}/", {},
        format="json").status_code == 405
    assert public.get(
        "/api/v1/relations/canvas/shared/not-a-token/").status_code == 404

    # Listing never re-exposes the raw token.
    listing = client.get(
        f"/api/v1/relations/canvas/boards/{board.id}/shares/").json()
    assert listing and "token" not in listing[0]
    assert listing[0]["access_count"] == 1

    resp = client.delete(
        f"/api/v1/relations/canvas/boards/{board.id}"
        f"/shares/{share['id']}/")
    assert resp.status_code == 200
    assert resp.json()["is_active"] is False
    assert public.get(
        f"/api/v1/relations/canvas/shared/{token}/").status_code == 404


@pytest.mark.django_db
def test_refresh_cookie_login_refresh_bearer_still_works(user):
    user.set_password("cookie-password-123")
    user.save()
    client = APIClient()
    resp = client.post("/api/v1/identity/auth/login/", {
        "email": user.email, "password": "cookie-password-123",
    }, format="json")
    assert resp.status_code == 200, resp.content
    cookie = resp.cookies.get("refresh_token")
    assert cookie is not None
    assert cookie["httponly"]
    assert resp.json()["refresh"]  # bearer body unchanged

    # Refresh via cookie only (no body token).
    resp = client.post("/api/v1/identity/auth/token/refresh-cookie/",
                       {}, format="json")
    assert resp.status_code == 200, resp.content
    assert resp.json()["access"]
    assert resp.cookies.get("refresh_token") is not None

    # Bearer refresh with body token still works.
    resp = client.post("/api/v1/identity/auth/token/refresh/",
                       {"refresh": resp.json()["refresh"]}, format="json")
    assert resp.status_code == 200, resp.content

    # Logout/blacklist clears the cookie.
    resp = client.post("/api/v1/identity/auth/logout/",
                       {"refresh": resp.json()["refresh"]}, format="json")
    assert resp.status_code == 200, resp.content
    cleared = resp.cookies.get("refresh_token")
    assert cleared is not None and cleared.value == ""


@pytest.mark.django_db
def test_backup_restore_roundtrip(client, user, tmp_path):
    task = Task.objects.create(owner=user, title="تسک بکاپ", status="todo")
    output = tmp_path / "backup.json"
    call_command("backup_data", output=str(output))
    assert output.exists()
    manifest = json.loads(
        (tmp_path / "backup.json.manifest.json").read_text())
    assert manifest["total_rows"] > 0 and manifest["sha256"]

    task.delete()  # soft delete
    Task.objects.filter(id=task.id).delete()  # hard delete row
    assert not Task.objects.filter(id=task.id).exists()

    call_command("restore_data", input=str(output))
    restored = Task.objects.get(id=task.id)
    assert restored.title == "تسک بکاپ"

    # Tampered backup is refused.
    output.write_text(output.read_text().replace("تسک بکاپ", "دستکاری"))
    with pytest.raises(CommandError):
        call_command("restore_data", input=str(output))


@pytest.mark.django_db
def test_secrets_check_and_status_endpoints(client, user):
    from modules.core.management.commands.check_secrets import (
        secrets_findings)
    findings = secrets_findings()
    # Testing settings inherit dev defaults: findings must name them
    # without printing values.
    checks = {f["check"] for f in findings}
    assert "SECRET_KEY" in checks
    with pytest.raises(CommandError):
        call_command("check_secrets", strict=True)
    call_command("check_secrets")  # non-strict: warnings only

    resp = client.get("/api/v1/core/security-status/")
    assert resp.status_code == 200
    body = resp.json()
    assert body["refresh_cookie_httponly"] is True
    assert body["findings_count"] == len(findings)

    resp = client.get("/api/v1/core/backup-status/")
    assert resp.status_code == 200
    assert "backup_data" in resp.json()["commands"]["backup"]


@pytest.mark.django_db
def test_security_headers(client):
    resp = client.get("/api/health/")
    assert resp.headers.get("X-Content-Type-Options") == "nosniff"
    assert resp.headers.get("X-Frame-Options") == "DENY"
    assert resp.headers.get("Referrer-Policy") == "same-origin"
