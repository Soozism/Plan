"""
Test configuration for core module.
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
