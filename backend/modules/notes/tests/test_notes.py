"""Notes API tests (BR-05)."""
import pytest
from django.contrib.auth import get_user_model

from modules.core.infrastructure.models import Tag
from modules.notes.infrastructure.models import Note, NoteFolder

UserModel = get_user_model()
BASE = "/api/v1/notes/"


@pytest.fixture
def other_user(db):
    return UserModel.objects.create_user(
        email="other@example.com", password="other-pass-123"
    )


@pytest.mark.django_db
class TestNotes:
    def test_create_and_get(self, authenticated_client):
        response = authenticated_client.post(
            BASE, {"title": "Hello", "content": "World"}, format="json"
        )
        assert response.status_code == 201
        body = response.json()
        assert body["title"] == "Hello"
        assert body["version"] == 1
        assert body["is_pinned"] is False
        assert body["is_archived"] is False
        assert body["folder_id"] is None
        assert body["tag_ids"] == []

        detail = authenticated_client.get(f"{BASE}{body['id']}/")
        assert detail.status_code == 200
        assert detail.json()["content"] == "World"

    def test_list_envelope_and_search(self, authenticated_client, user):
        Note.objects.create(owner=user, title="Alpha", content="one")
        Note.objects.create(owner=user, title="Beta", content="two")
        response = authenticated_client.get(BASE)
        body = response.json()
        assert body["total"] == 2
        assert body["page"] == 1
        assert body["has_next"] is False
        assert len(body["items"]) == 2

        found = authenticated_client.get(BASE, {"search": "alpha"})
        assert found.json()["total"] == 1
        assert found.json()["items"][0]["title"] == "Alpha"

    def test_update_snapshots_version(self, authenticated_client, user):
        note = Note.objects.create(owner=user, title="v1", content="first")
        response = authenticated_client.patch(
            f"{BASE}{note.id}/", {"content": "second"}, format="json"
        )
        assert response.status_code == 200
        assert response.json()["version"] == 2

        versions = authenticated_client.get(f"{BASE}{note.id}/versions/")
        body = versions.json()
        assert body["total"] == 1
        assert body["items"][0]["version"] == 1
        assert body["items"][0]["content"] == "first"

        # Pin-only edit must not create a version.
        authenticated_client.post(f"{BASE}{note.id}/pin/")
        versions = authenticated_client.get(f"{BASE}{note.id}/versions/")
        assert versions.json()["total"] == 1

    def test_pin_archive_filters(self, authenticated_client, user):
        note = Note.objects.create(owner=user, title="Keep")
        other = Note.objects.create(owner=user, title="Old")
        authenticated_client.post(f"{BASE}{note.id}/pin/")
        authenticated_client.post(f"{BASE}{other.id}/archive/")

        default = authenticated_client.get(BASE).json()
        assert [i["title"] for i in default["items"]] == ["Keep"]
        assert default["items"][0]["is_pinned"] is True

        archived = authenticated_client.get(BASE, {"archived": "true"}).json()
        assert [i["title"] for i in archived["items"]] == ["Old"]
        assert archived["items"][0]["is_archived"] is True

        everything = authenticated_client.get(BASE, {"archived": "all"}).json()
        assert everything["total"] == 2

        authenticated_client.post(f"{BASE}{other.id}/unarchive/")
        assert authenticated_client.get(BASE).json()["total"] == 2

    def test_folders_and_tag_filter(self, authenticated_client, user):
        folder_response = authenticated_client.post(
            f"{BASE}folders/", {"name": "Work"}, format="json"
        )
        assert folder_response.status_code == 201
        folder_id = folder_response.json()["id"]
        assert folder_response.json()["note_count"] == 0

        tag = Tag.objects.create(owner=user, name="urgent")
        created = authenticated_client.post(
            BASE,
            {"title": "Tagged", "folder_id": folder_id,
             "tag_ids": [str(tag.id)]},
            format="json",
        )
        assert created.status_code == 201
        assert created.json()["tags"][0]["name"] == "urgent"

        by_folder = authenticated_client.get(BASE, {"folder_id": folder_id})
        assert by_folder.json()["total"] == 1
        by_tag = authenticated_client.get(BASE, {"tag_ids": str(tag.id)})
        assert by_tag.json()["total"] == 1

        folders = authenticated_client.get(f"{BASE}folders/").json()
        assert folders["items"][0]["note_count"] == 1

        # Deleting the folder detaches (does not delete) its notes.
        authenticated_client.delete(f"{BASE}folders/{folder_id}/")
        note = Note.objects.get(owner=user)
        assert note.folder_id is None
        assert not note.is_deleted

    def test_owner_isolation(self, authenticated_client, other_user):
        foreign = Note.objects.create(owner=other_user, title="Secret")
        assert authenticated_client.get(BASE).json()["total"] == 0
        assert authenticated_client.get(f"{BASE}{foreign.id}/").status_code == 404
        assert authenticated_client.patch(
            f"{BASE}{foreign.id}/", {"title": "x"}, format="json"
        ).status_code == 404

    def test_foreign_folder_rejected(self, authenticated_client, other_user):
        folder = NoteFolder.objects.create(owner=other_user, name="Theirs")
        response = authenticated_client.post(
            BASE, {"title": "x", "folder_id": str(folder.id)}, format="json"
        )
        assert response.status_code == 400
        assert "error" in response.json()  # shape A

    def test_delete_soft(self, authenticated_client, user):
        note = Note.objects.create(owner=user, title="Bye")
        assert authenticated_client.delete(f"{BASE}{note.id}/").status_code == 204
        assert authenticated_client.get(BASE).json()["total"] == 0
        note.refresh_from_db()
        assert note.is_deleted is True

    def test_unauthenticated(self, api_client):
        assert api_client.get(BASE).status_code in (401, 403)
