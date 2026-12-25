"""
Testing settings for Personal OS.
"""
from .base import *

DEBUG = True

# Use in-memory SQLite for faster tests
DATABASES = {
    "default": {
        "ENGINE": "django.db.backends.sqlite3",
        "NAME": ":memory:",
    }
}

# Password hashing - use fast hasher for tests
PASSWORD_HASHERS = [
    "django.contrib.auth.hashers.MD5PasswordHasher",
]

# Email to memory
EMAIL_BACKEND = "django.core.mail.backends.locmem.EmailBackend"

# Celery eager mode
CELERY_TASK_ALWAYS_EAGER = True
CELERY_TASK_EAGER_PROPAGATES = True
CELERY_BROKER_URL = "memory://"
CELERY_RESULT_BACKEND = "cache+memory://"

# Cache - use local memory
CACHES = {
    "default": {
        "BACKEND": "django.core.cache.backends.locmem.LocMemCache",
    }
}

# Media to temp
import tempfile
MEDIA_ROOT = tempfile.mkdtemp()

# Disable file storage
STORAGES["default"]["BACKEND"] = "django.core.files.storage.FileSystemStorage"
STORAGES["default"]["OPTIONS"] = {"location": MEDIA_ROOT}

# Logging - minimal
LOGGING["root"]["level"] = "WARNING"
LOGGING["loggers"]["personal_os"]["level"] = "WARNING"
for logger in LOGGING["loggers"]:
    LOGGING["loggers"][logger]["level"] = "WARNING"

# Feature flags - disable external dependencies
FEATURE_AI_ENABLED = False
FEATURE_VOICE_ENABLED = False
FEATURE_ANALYTICS_ENABLED = True

# Simple JWT - shorter tokens for tests
SIMPLE_JWT["ACCESS_TOKEN_LIFETIME"] = timedelta(minutes=5)
SIMPLE_JWT["REFRESH_TOKEN_LIFETIME"] = timedelta(days=1)

# Disable migrations for faster tests (except for apps being tested)
class DisableMigrations:
    def __contains__(self, item):
        # Allow migrations for these apps
        allowed = {
            "identity", "core", "database", "planner", "projects",
            "people", "finance", "goals", "habits", "notes",
            "attachments", "ai", "voice", "analytics", "notifications", "search", "relations",
            "auth", "contenttypes", "sessions", "admin",
        }
        return item not in allowed

    def __getitem__(self, item):
        allowed = {
            "identity", "core", "database", "planner", "projects",
            "people", "finance", "goals", "habits", "notes",
            "attachments", "ai", "voice", "analytics", "notifications", "search", "relations",
            "auth", "contenttypes", "sessions", "admin",
        }
        return None
MIGRATION_MODULES = DisableMigrations()
