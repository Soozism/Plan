"""
Shared test configuration for Personal OS.
"""
import pytest
from django.contrib.auth import get_user_model

UserModel = get_user_model()


@pytest.fixture
def user(db):
    """Create a test user."""
    return UserModel.objects.create_user(
        email="test@example.com",
        password="testpassword123",
        first_name="Test",
        last_name="User",
    )


@pytest.fixture
def authenticated_client(client, user):
    """Create an authenticated API client."""
    from rest_framework_simplejwt.tokens import RefreshToken
    refresh = RefreshToken.for_user(user)
    client.credentials(HTTP_AUTHORIZATION=f"Bearer {refresh.access_token}")
    return client


@pytest.fixture
def api_client():
    """Create an unauthenticated API client."""
    from rest_framework.test import APIClient
    return APIClient()
