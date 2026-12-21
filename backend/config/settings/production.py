"""
Production settings for Personal OS.
"""
from .base import *

DEBUG = False

# Security
SECURE_SSL_REDIRECT = True
SESSION_COOKIE_SECURE = True
CSRF_COOKIE_SECURE = True
SECURE_BROWSER_XSS_FILTER = True
SECURE_CONTENT_TYPE_NOSNIFF = True
SECURE_HSTS_SECONDS = 31536000
SECURE_HSTS_INCLUDE_SUBDOMAINS = True
SECURE_HSTS_PRELOAD = True
X_FRAME_OPTIONS = "DENY"

# CORS - restrict to specific origins
CORS_ALLOW_ALL_ORIGINS = False

# Static files with manifest storage
STORAGES["staticfiles"]["BACKEND"] = "django.contrib.staticfiles.storage.ManifestStaticFilesStorage"

# Database connection pooling
DATABASES["default"]["CONN_MAX_AGE"] = 60

# Cache
CACHES["default"]["OPTIONS"]["CONNECTION_POOL_KWARGS"] = {
    "max_connections": 50,
}

# Logging - JSON format for production
LOGGING["handlers"]["console"]["formatter"] = "json"
LOGGING["root"]["level"] = "INFO"
LOGGING["loggers"]["personal_os"]["level"] = "INFO"

# Email
EMAIL_BACKEND = "django.core.mail.backends.smtp.EmailBackend"

# Celery
CELERY_TASK_ALWAYS_EAGER = False
CELERY_WORKER_PREFETCH_MULTIPLIER = 4
CELERY_WORKER_MAX_TASKS_PER_CHILD = 1000
