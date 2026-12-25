"""
Tests for core module.
"""
import pytest
from modules.core.infrastructure.models import Tag, Category, UserSettings
from django.contrib.auth import get_user_model

UserModel = get_user_model()


@pytest.mark.django_db
class TestTag:
    """Test tag model."""

    def test_create_tag(self, user):
        """Test creating a tag."""
        tag = Tag.objects.create(
            owner=user,
            name="Test Tag",
            color="#ff0000",
            description="A test tag",
        )

        assert tag.name == "Test Tag"
        assert tag.color == "#ff0000"
        assert tag.owner == user

    def test_tag_unique_per_owner(self, user):
        """Test tag name is unique per owner."""
        Tag.objects.create(owner=user, name="Test Tag")
        with pytest.raises(Exception):
            Tag.objects.create(owner=user, name="Test Tag")


@pytest.mark.django_db
class TestCategory:
    """Test category model."""

    def test_create_category(self, user):
        """Test creating a category."""
        category = Category.objects.create(
            owner=user,
            name="Test Category",
            color="#00ff00",
        )

        assert category.name == "Test Category"
        assert category.owner == user

    def test_category_hierarchy(self, user):
        """Test category parent-child relationship."""
        parent = Category.objects.create(owner=user, name="Parent")
        child = Category.objects.create(owner=user, name="Child", parent=parent)

        assert child.parent == parent
        assert child in parent.children.all()

    def test_get_ancestors(self, user):
        """Test getting category ancestors."""
        grandparent = Category.objects.create(owner=user, name="Grandparent")
        parent = Category.objects.create(owner=user, name="Parent", parent=grandparent)
        child = Category.objects.create(owner=user, name="Child", parent=parent)

        ancestors = child.get_ancestors()
        assert len(ancestors) == 2
        assert ancestors[0] == parent
        assert ancestors[1] == grandparent

    def test_get_descendants(self, user):
        """Test getting category descendants."""
        parent = Category.objects.create(owner=user, name="Parent")
        child1 = Category.objects.create(owner=user, name="Child1", parent=parent)
        child2 = Category.objects.create(owner=user, name="Child2", parent=parent)
        grandchild = Category.objects.create(owner=user, name="Grandchild", parent=child1)

        descendants = parent.get_descendants()
        assert len(descendants) == 3
        assert child1 in descendants
        assert child2 in descendants
        assert grandchild in descendants


@pytest.mark.django_db
class TestUserSettings:
    """Test user settings model."""

    def test_create_user_settings(self, user):
        """Test creating user settings."""
        settings = UserSettings.objects.create(owner=user)

        assert settings.owner == user
        assert settings.timezone == "UTC"
        assert settings.default_currency == "IRR"

    def test_user_settings_defaults(self, user):
        """Test user settings default values."""
        settings, _ = UserSettings.objects.get_or_create(owner=user)

        assert settings.locale == "en-US"
        assert settings.week_start_day == 0
        assert settings.email_notifications is True
        assert settings.ai_enabled is True


@pytest.mark.django_db
class TestCategoryReorderApi:
    """Regression: reorder used models.F without importing models."""

    def test_reorder_with_sort_order_change_shifts_siblings(self, user):
        from rest_framework.test import APIClient

        first = Category.objects.create(owner=user, name="First", sort_order=0)
        second = Category.objects.create(owner=user, name="Second", sort_order=1)
        third = Category.objects.create(owner=user, name="Third", sort_order=2)
        client = APIClient()
        client.force_authenticate(user=user)

        # Move third to the front; siblings shift down by one.
        response = client.post(
            f"/api/v1/core/categories/{third.id}/reorder/",
            {"sort_order": 0},
            format="json",
        )

        assert response.status_code == 200, response.content
        assert response.data["sort_order"] == 0
        first.refresh_from_db()
        second.refresh_from_db()
        third.refresh_from_db()
        assert (third.sort_order, first.sort_order, second.sort_order) == (0, 1, 2)

        # Move it back to the end; siblings shift up by one.
        response = client.post(
            f"/api/v1/core/categories/{third.id}/reorder/",
            {"sort_order": 2},
            format="json",
        )

        assert response.status_code == 200, response.content
        first.refresh_from_db()
        second.refresh_from_db()
        third.refresh_from_db()
        assert (first.sort_order, second.sort_order, third.sort_order) == (0, 1, 2)


@pytest.mark.django_db
class TestCoreAuditRegression:
    """Regression tests from the Slice A audit."""

    def _client(self, user):
        from rest_framework.test import APIClient

        client = APIClient()
        client.force_authenticate(user=user)
        return client

    def _other_user(self):
        return UserModel.objects.create_user(
            email="other@example.com", password="password123"
        )

    def test_tag_duplicate_is_400_and_recreate_after_delete_restores(self, user):
        client = self._client(user)
        response = client.post(
            "/api/v1/core/tags/", {"name": "vip"}, format="json"
        )
        assert response.status_code == 201, response.content
        tag_id = response.data["id"]
        response = client.post(
            "/api/v1/core/tags/", {"name": "vip"}, format="json"
        )
        assert response.status_code == 400, response.content
        response = client.delete(f"/api/v1/core/tags/{tag_id}/")
        assert response.status_code == 204, response.content
        response = client.post(
            "/api/v1/core/tags/", {"name": "vip"}, format="json"
        )
        assert response.status_code == 201, response.content
        assert response.data["id"] == tag_id

    def test_category_parent_other_owner_and_cycle_are_400(self, user):
        other = self._other_user()
        foreign = Category.objects.create(owner=other, name="Foreign")
        client = self._client(user)
        response = client.post(
            "/api/v1/core/categories/",
            {"name": "Mine", "parent": str(foreign.id)},
            format="json",
        )
        assert response.status_code == 400, response.content

        parent = Category.objects.create(owner=user, name="Parent")
        child = Category.objects.create(owner=user, name="Child", parent=parent)
        response = client.patch(
            f"/api/v1/core/categories/{parent.id}/",
            {"parent": str(child.id)},
            format="json",
        )
        assert response.status_code == 400, response.content

    def test_category_duplicate_root_move_bad_uuid_reorder_string(self, user):
        client = self._client(user)
        response = client.post(
            "/api/v1/core/categories/", {"name": "Root"}, format="json"
        )
        assert response.status_code == 201, response.content
        category_id = response.data["id"]
        response = client.post(
            "/api/v1/core/categories/", {"name": "Root"}, format="json"
        )
        assert response.status_code == 400, response.content
        response = client.post(
            f"/api/v1/core/categories/{category_id}/move/",
            {"parent_id": "not-a-uuid"},
            format="json",
        )
        assert response.status_code == 404, response.content
        response = client.post(
            f"/api/v1/core/categories/{category_id}/reorder/",
            {"sort_order": "first"},
            format="json",
        )
        assert response.status_code == 400, response.content

    def test_settings_invalid_week_start_day_is_400(self, user):
        nil_uuid = "00000000-0000-0000-0000-000000000000"
        response = self._client(user).patch(
            f"/api/v1/core/settings/{nil_uuid}/",
            {"week_start_day": 9},
            format="json",
        )
        assert response.status_code == 400, response.content
