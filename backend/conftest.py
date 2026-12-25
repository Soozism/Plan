"""
Shared test configuration for Personal OS.
"""
import os
import sys
from pathlib import Path

import pytest

# This conftest can be imported before pytest-django applies the
# django_settings_module ini option, so make sure Django is configured
# before anything touches settings or the app registry.
sys.path.insert(0, str(Path(__file__).resolve().parent))
os.environ.setdefault('DJANGO_SETTINGS_MODULE', 'config.settings.testing')

import django  # noqa: E402
from django.apps import apps  # noqa: E402
from django.conf import settings  # noqa: E402

if not settings.configured or not apps.ready:
    django.setup()

from django.contrib.auth import get_user_model  # noqa: E402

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
def authenticated_client(user):
    """Create an authenticated API client.

    Uses DRF's APIClient (the Django test ``client`` fixture has no
    ``credentials()`` method, so the previous version always errored).
    """
    from rest_framework.test import APIClient
    from rest_framework_simplejwt.tokens import RefreshToken
    refresh = RefreshToken.for_user(user)
    client = APIClient()
    client.credentials(HTTP_AUTHORIZATION=f"Bearer {refresh.access_token}")
    return client


@pytest.fixture
def api_client():
    """Create an unauthenticated API client."""
    from rest_framework.test import APIClient
    return APIClient()
