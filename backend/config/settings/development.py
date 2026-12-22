"""
Development settings for Personal OS.
"""
from .base import *

DEBUG = True

ALLOWED_HOSTS = ["localhost", "127.0.0.1", "0.0.0.0", "*"]

CORS_ALLOW_ALL_ORIGINS = True

# Disable password validators for easier development
AUTH_PASSWORD_VALIDATORS = []

# Email to console
EMAIL_BACKEND = "django.core.mail.backends.console.EmailBackend"

# Disable HTTPS requirements
SECURE_SSL_REDIRECT = False
SESSION_COOKIE_SECURE = False
CSRF_COOKIE_SECURE = False

# Debug toolbar (optional: only when the dev extra is installed, so a
# plain install without [dev] still boots with development settings)
import importlib.util

if importlib.util.find_spec("debug_toolbar") is not None:
    INSTALLED_APPS += ["debug_toolbar"]
    MIDDLEWARE = ["debug_toolbar.middleware.DebugToolbarMiddleware"] + MIDDLEWARE

INTERNAL_IPS = ["127.0.0.1", "localhost"]

# Only render the toolbar for HTML pages; forcing it on JSON API
# responses makes the middleware try to inject HTML into them.
DEBUG_TOOLBAR_CONFIG = {
    "SHOW_TOOLBAR_CALLBACK": lambda request: "text/html" in request.headers.get("Accept", ""),
}

# Celery eager mode for testing
CELERY_TASK_ALWAYS_EAGER = False
CELERY_TASK_EAGER_PROPAGATES = False

# Logging - more verbose in development
LOGGING["loggers"]["django.db.backends"]["level"] = "DEBUG"
LOGGING["loggers"]["personal_os"]["level"] = "DEBUG"
