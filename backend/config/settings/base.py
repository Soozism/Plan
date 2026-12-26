"""
Base Django settings for Personal OS.
"""
import os
from pathlib import Path
import environ

# Build paths inside the project like this: BASE_DIR / 'subdir'.
BASE_DIR = Path(__file__).resolve().parent.parent.parent

# Read .env file FIRST before any env() calls
environ.Env.read_env(BASE_DIR / ".env")

# Environment variables
env = environ.Env(
    DEBUG=(bool, False),
    ALLOWED_HOSTS=(list, ["localhost", "127.0.0.1"]),
    CORS_ALLOWED_ORIGINS=(list, ["http://localhost:3000", "http://127.0.0.1:3000"]),
    DATABASE_URL=(str, "postgresql://postgres:postgres@localhost:5432/personal_os"),
    REDIS_URL=(str, "redis://localhost:6379/0"),
    CELERY_BROKER_URL=(str, "redis://localhost:6379/1"),
    CELERY_RESULT_BACKEND=(str, "redis://localhost:6379/2"),
    SECRET_KEY=(str, "django-insecure-dev-secret-key-for-local-development-only"),
    JWT_SECRET_KEY=(str, "django-insecure-jwt-secret-key-for-local-development-only"),
    JWT_ACCESS_TOKEN_LIFETIME_MINUTES=(int, 60),
    JWT_REFRESH_TOKEN_LIFETIME_DAYS=(int, 7),
    EMAIL_HOST=(str, ""),
    EMAIL_PORT=(int, 587),
    EMAIL_USE_TLS=(bool, True),
    EMAIL_HOST_USER=(str, ""),
    EMAIL_HOST_PASSWORD=(str, ""),
    DEFAULT_FROM_EMAIL=(str, "noreply@personalos.local"),
    MINIO_ENDPOINT=(str, "http://localhost:9000"),
    MINIO_ACCESS_KEY=(str, "minioadmin"),
    MINIO_SECRET_KEY=(str, "minioadmin"),
    MINIO_BUCKET=(str, "personal-os"),
    MINIO_USE_SSL=(bool, False),
    OPENAI_API_KEY=(str, ""),
    OPENAI_BASE_URL=(str, "https://api.openai.com/v1"),
    ANTHROPIC_API_KEY=(str, ""),
    ANTHROPIC_BASE_URL=(str, "https://api.anthropic.com"),
    EXCHANGE_RATE_API_KEY=(str, ""),
    EXCHANGE_RATE_BASE_URL=(str, "https://api.exchangerate-api.com/v4/latest"),
    LOG_LEVEL=(str, "INFO"),
    STRUCTLOG_JSON_LOGS=(bool, False),
    FRONTEND_URL=(str, "http://localhost:3000"),
    FEATURE_AI_ENABLED=(bool, True),
    FEATURE_VOICE_ENABLED=(bool, True),
    FEATURE_ANALYTICS_ENABLED=(bool, True),
    # Skeleton-module providers (BR-05..BR-10). "local" AI answers from
    # the owner's own data with no external key; voice STT stays
    # pending until a provider is configured; attachment storage
    # "auto" = S3/MinIO when configured, local filesystem otherwise.
    # Phase 6 (69): HttpOnly refresh cookie + transport hardening.
    # Local deployment defaults keep plain http working; set the
    # *_SECURE / SSL flags when serving behind HTTPS.
    REFRESH_COOKIE_NAME=(str, "refresh_token"),
    REFRESH_COOKIE_SECURE=(bool, False),
    REFRESH_COOKIE_SAMESITE=(str, "Lax"),
    SECURE_SSL_REDIRECT=(bool, False),
    SECURE_HSTS_SECONDS=(int, 0),
    AI_PROVIDER=(str, "local"),
    AI_MODEL=(str, ""),
    VOICE_STT_PROVIDER=(str, ""),
    ATTACHMENTS_STORAGE_BACKEND=(str, "auto"),
)

# Security
SECRET_KEY = env("SECRET_KEY")
DEBUG = env("DEBUG")
ALLOWED_HOSTS = env("ALLOWED_HOSTS")

# Application definition
INSTALLED_APPS = [
    # Local apps - Core (must be before django.contrib.auth for custom user model)
    "modules.identity",

    # Django core
    "django.contrib.contenttypes",
    "django.contrib.auth",
    "django.contrib.admin",
    "django.contrib.sessions",
    "django.contrib.messages",
    "django.contrib.staticfiles",
    "django.contrib.postgres",

    # Third party
    "rest_framework",
    "rest_framework_simplejwt",
    "rest_framework_simplejwt.token_blacklist",
    "drf_spectacular",
    "django_filters",
    "corsheaders",
    "django_extensions",
    "django_celery_beat",
    "django_celery_results",
    "storages",
    "pgvector.django",

    # Local apps - Core
    "modules.core",

    # Local apps - Business modules
    "modules.planner",
    "modules.projects",
    "modules.people",
    "modules.finance",
    "modules.goals",
    "modules.habits",
    "modules.notes",
    "modules.attachments",
    "modules.ai",
    "modules.voice",
    "modules.analytics",
    "modules.notifications",
    "modules.search",
    # Relations last: its ready() hooks signals onto other modules.
    "modules.relations",

    # Shared
    "shared.database",
    "shared.events",
]

MIDDLEWARE = [
    "corsheaders.middleware.CorsMiddleware",
    "django.middleware.security.SecurityMiddleware",
    "django.contrib.sessions.middleware.SessionMiddleware",
    "django.middleware.common.CommonMiddleware",
    "django.middleware.csrf.CsrfViewMiddleware",
    "django.contrib.auth.middleware.AuthenticationMiddleware",
    "django.contrib.messages.middleware.MessageMiddleware",
    "django.middleware.clickjacking.XFrameOptionsMiddleware",
    "shared.middleware.RequestIDMiddleware",
    "shared.middleware.StructuredLoggingMiddleware",
]

ROOT_URLCONF = "config.urls"

TEMPLATES = [
    {
        "BACKEND": "django.template.backends.django.DjangoTemplates",
        "DIRS": [BASE_DIR / "templates"],
        "APP_DIRS": True,
        "OPTIONS": {
            "context_processors": [
                "django.template.context_processors.debug",
                "django.template.context_processors.request",
                "django.contrib.auth.context_processors.auth",
                "django.contrib.messages.context_processors.messages",
            ],
        },
    },
]

WSGI_APPLICATION = "config.wsgi.application"
ASGI_APPLICATION = "config.asgi.application"

# Database
DATABASES = {
    "default": env.db("DATABASE_URL"),
}
DATABASES["default"]["ATOMIC_REQUESTS"] = True
DATABASES["default"]["CONN_MAX_AGE"] = 60
DATABASES["default"]["OPTIONS"] = {
    **DATABASES["default"].get("OPTIONS", {}),
    "connect_timeout": 10,
    "options": "-c timezone=utc",
}

# Custom user model
AUTH_USER_MODEL = "identity.User"

# Password validation
AUTH_PASSWORD_VALIDATORS = [
    {"NAME": "django.contrib.auth.password_validation.UserAttributeSimilarityValidator"},
    {"NAME": "django.contrib.auth.password_validation.MinimumLengthValidator"},
    {"NAME": "django.contrib.auth.password_validation.CommonPasswordValidator"},
    {"NAME": "django.contrib.auth.password_validation.NumericPasswordValidator"},
]

# Internationalization
LANGUAGE_CODE = "en-us"
TIME_ZONE = "UTC"
USE_I18N = True
USE_TZ = True

# Static files
STATIC_URL = "static/"
STATIC_ROOT = BASE_DIR / "staticfiles"

# Media files
MEDIA_URL = "media/"
MEDIA_ROOT = BASE_DIR / "media"

# Default primary key field type
DEFAULT_AUTO_FIELD = "django.db.models.BigAutoField"

# REST Framework
REST_FRAMEWORK = {
    "DEFAULT_AUTHENTICATION_CLASSES": [
        "modules.identity.interfaces.api.authentication.PersonalAccessTokenAuthentication",
        "modules.identity.interfaces.api.authentication.SessionAwareJWTAuthentication",
        "rest_framework.authentication.SessionAuthentication",
    ],
    "DEFAULT_PERMISSION_CLASSES": [
        "rest_framework.permissions.IsAuthenticated",
        "modules.identity.interfaces.api.permissions.PersonalAccessTokenScopePermission",
    ],
    "DEFAULT_FILTER_BACKENDS": [
        "django_filters.rest_framework.DjangoFilterBackend",
        "rest_framework.filters.SearchFilter",
        "rest_framework.filters.OrderingFilter",
    ],
    "DEFAULT_PAGINATION_CLASS": "shared.pagination.StandardResultsSetPagination",
    "PAGE_SIZE": 20,
    "DEFAULT_SCHEMA_CLASS": "drf_spectacular.openapi.AutoSchema",
    "EXCEPTION_HANDLER": "shared.exceptions.custom_exception_handler",
    "DATETIME_FORMAT": "%Y-%m-%dT%H:%M:%S.%fZ",
    "DATE_FORMAT": "%Y-%m-%d",
    "TIME_FORMAT": "%H:%M:%S",
}

# Simple JWT
from datetime import timedelta

SIMPLE_JWT = {
    "ACCESS_TOKEN_LIFETIME": timedelta(minutes=env("JWT_ACCESS_TOKEN_LIFETIME_MINUTES")),
    "REFRESH_TOKEN_LIFETIME": timedelta(days=env("JWT_REFRESH_TOKEN_LIFETIME_DAYS")),
    "ROTATE_REFRESH_TOKENS": True,
    "BLACKLIST_AFTER_ROTATION": True,
    "UPDATE_LAST_LOGIN": True,
    "ALGORITHM": "HS256",
    "SIGNING_KEY": env("JWT_SECRET_KEY") or SECRET_KEY,
    "VERIFYING_KEY": None,
    "AUDIENCE": None,
    "ISSUER": "personal-os",
    "JWK_URL": None,
    "LEEWAY": 0,
    "AUTH_HEADER_TYPES": ("Bearer",),
    "AUTH_HEADER_NAME": "HTTP_AUTHORIZATION",
    "USER_ID_FIELD": "id",
    "USER_ID_CLAIM": "user_id",
    "USER_AUTHENTICATION_RULE": "rest_framework_simplejwt.authentication.default_user_authentication_rule",
    "AUTH_TOKEN_CLASSES": ("rest_framework_simplejwt.tokens.AccessToken",),
    "TOKEN_TYPE_CLAIM": "token_type",
    "TOKEN_USER_CLASS": "rest_framework_simplejwt.models.TokenUser",
    "JTI_CLAIM": "jti",
    "SLIDING_TOKEN_REFRESH_EXP_CLAIM": "refresh_exp",
    "SLIDING_TOKEN_LIFETIME": timedelta(minutes=env("JWT_ACCESS_TOKEN_LIFETIME_MINUTES")),
    "SLIDING_TOKEN_REFRESH_LIFETIME": timedelta(days=env("JWT_REFRESH_TOKEN_LIFETIME_DAYS")),
}

# drf-spectacular
SPECTACULAR_SETTINGS = {
    "TITLE": "Personal OS API",
    "DESCRIPTION": "AI-powered personal and professional management platform",
    "VERSION": "1.0.0",
    "SERVE_INCLUDE_SCHEMA": False,
    "COMPONENT_SPLIT_REQUEST": True,
    "SCHEMA_PATH_PREFIX": "/api/v1",
    "TAGS": [
        {"name": "Authentication", "description": "User authentication and authorization"},
        {"name": "Core", "description": "Core utilities and settings"},
        {"name": "Planner", "description": "Tasks, calendar, time tracking"},
        {"name": "Projects", "description": "Project management and workflows"},
        {"name": "People", "description": "Contacts and availability"},
        {"name": "Finance", "description": "Financial accounting and reporting"},
        {"name": "Goals", "description": "Goals and key results"},
        {"name": "Habits", "description": "Habit tracking and statistics"},
        {"name": "Notes", "description": "Notes and knowledge management"},
        {"name": "AI", "description": "AI agent conversations and tools"},
        {"name": "Voice", "description": "Voice transcription and commands"},
        {"name": "Analytics", "description": "Dashboard and analytics"},
        {"name": "Notifications", "description": "Notification management"},
        {"name": "Search", "description": "Global search"},
        {"name": "Attachments", "description": "File attachments"},
        {"name": "Relations", "description": "Typed links, backlinks, activity, rollups"},
    ],
    "SECURITY": [{"BearerAuth": []}],
    "COMPONENTS": {
        "securitySchemes": {
            "BearerAuth": {
                "type": "http",
                "scheme": "bearer",
                "bearerFormat": "JWT",
            }
        }
    },
}

# CORS
CORS_ALLOWED_ORIGINS = env("CORS_ALLOWED_ORIGINS")
CORS_ALLOW_CREDENTIALS = True
CORS_ALLOW_ALL_ORIGINS = DEBUG

# Celery
CELERY_BROKER_URL = env("CELERY_BROKER_URL")
CELERY_RESULT_BACKEND = env("CELERY_RESULT_BACKEND")
CELERY_ACCEPT_CONTENT = ["json"]
CELERY_TASK_SERIALIZER = "json"
CELERY_RESULT_SERIALIZER = "json"
CELERY_TIMEZONE = env("CELERY_TIMEZONE", default="Asia/Tehran")
CELERY_TASK_TRACK_STARTED = True
CELERY_TASK_TIME_LIMIT = 30 * 60
CELERY_TASK_SOFT_TIME_LIMIT = 25 * 60
CELERY_WORKER_PREFETCH_MULTIPLIER = 4
CELERY_WORKER_MAX_TASKS_PER_CHILD = 1000
CELERY_BEAT_SCHEDULER = "django_celery_beat.schedulers:DatabaseScheduler"
CELERY_RESULT_EXTENDED = True

# Celery Queues
CELERY_TASK_ROUTES = {
    "modules.notifications.tasks.*": {"queue": "notifications"},
    "modules.planner.tasks.*": {"queue": "reminders"},
    "modules.planner.tasks.recurrence.*": {"queue": "recurrence"},
    "modules.analytics.tasks.*": {"queue": "analytics"},
    "modules.search.tasks.*": {"queue": "search"},
    "modules.ai.tasks.*": {"queue": "ai"},
    "modules.voice.tasks.*": {"queue": "voice"},
    "shared.events.tasks.*": {"queue": "maintenance"},
}

# Phase 2 (60): real beat schedule, Asia/Tehran wall-clock.
# With DatabaseScheduler, materialize rows via `manage.py seed_periodic_tasks`;
# the dict below is also honoured by the default PersistentScheduler.
from celery.schedules import crontab as _crontab

CELERY_BEAT_SCHEDULE = {
    "notifications-morning": {
        "task": "modules.notifications.tasks.generate_notifications",
        "schedule": _crontab(hour=8, minute=0),
    },
    "notifications-evening": {
        "task": "modules.notifications.tasks.generate_notifications",
        "schedule": _crontab(hour=20, minute=0),
    },
    "daily-summary-nightly": {
        "task": "modules.notifications.tasks.daily_summary",
        "schedule": _crontab(hour=0, minute=30),
    },
    "auto-archive-nightly": {
        "task": "modules.notifications.tasks.auto_archive",
        "schedule": _crontab(hour=1, minute=0),
    },
    "rollover-tasks-daily": {
        "task": "modules.notifications.tasks.rollover_tasks",
        "schedule": _crontab(hour=0, minute=5),
    },
    "generate-recurring-daily": {
        "task": "modules.notifications.tasks.generate_recurring",
        "schedule": _crontab(hour=6, minute=0),
    },
    "promote-habit-waitlist": {
        "task": "modules.notifications.tasks.promote_habit_waitlist",
        "schedule": _crontab(hour="*/6", minute=15),
    },
    # Phase 4 (59/61): default rules + morning digest bundling.
    "automation-rules": {
        "task": "modules.notifications.tasks.run_rules",
        "schedule": _crontab(hour="7,13,19", minute=30),
    },
    "morning-digest": {
        "task": "modules.notifications.tasks.morning_digest",
        "schedule": _crontab(hour=8, minute=5),
    },
}

# Redis Cache
CACHES = {
    "default": {
        "BACKEND": "django_redis.cache.RedisCache",
        "LOCATION": env("REDIS_URL"),
        "OPTIONS": {
            "CLIENT_CLASS": "django_redis.client.DefaultClient",
            "COMPRESSOR": "django_redis.compressors.zlib.ZlibCompressor",
        },
        "KEY_PREFIX": "personal_os",
        "TIMEOUT": 300,
    }
}

# Session
SESSION_ENGINE = "django.contrib.sessions.backends.cache"
SESSION_CACHE_ALIAS = "default"

# Email
EMAIL_BACKEND = "django.core.mail.backends.smtp.EmailBackend"
EMAIL_HOST = env("EMAIL_HOST")
EMAIL_PORT = env("EMAIL_PORT")
EMAIL_USE_TLS = env("EMAIL_USE_TLS")
EMAIL_HOST_USER = env("EMAIL_HOST_USER")
EMAIL_HOST_PASSWORD = env("EMAIL_HOST_PASSWORD")
DEFAULT_FROM_EMAIL = env("DEFAULT_FROM_EMAIL")

# File Storage (S3/MinIO/U3). Altare U3 Connect-to-app sets S3_* +
# AWS_* variables; those win over the local MinIO defaults.
AWS_S3_ENDPOINT_URL = os.environ.get("S3_ENDPOINT") or env("MINIO_ENDPOINT")
AWS_ACCESS_KEY_ID = os.environ.get("AWS_ACCESS_KEY_ID") or env("MINIO_ACCESS_KEY")
AWS_SECRET_ACCESS_KEY = (os.environ.get("AWS_SECRET_ACCESS_KEY")
                         or env("MINIO_SECRET_KEY"))
AWS_STORAGE_BUCKET_NAME = os.environ.get("S3_BUCKET") or env("MINIO_BUCKET")
AWS_S3_REGION_NAME = os.environ.get("S3_REGION") or "us-east-1"
AWS_S3_ADDRESSING_STYLE = "path"  # required by U3/MinIO
AWS_S3_USE_SSL = env("MINIO_USE_SSL")
AWS_S3_VERIFY = False
AWS_DEFAULT_ACL = None
AWS_S3_OBJECT_PARAMETERS = {
    "CacheControl": "max-age=86400",
}
AWS_QUERYSTRING_AUTH = True
AWS_QUERYSTRING_EXPIRE = 3600

STORAGES = {
    "default": {
        "BACKEND": "storages.backends.s3boto3.S3Boto3Storage",
    },
    "staticfiles": {
        "BACKEND": "django.contrib.staticfiles.storage.StaticFilesStorage",
    },
}

# Logging
import structlog

LOGGING = {
    "version": 1,
    "disable_existing_loggers": False,
    "formatters": {
        "json": {
            "()": structlog.stdlib.ProcessorFormatter,
            "processor": structlog.processors.JSONRenderer(),
        },
        "console": {
            "()": structlog.stdlib.ProcessorFormatter,
            "processor": structlog.dev.ConsoleRenderer(colors=True),
        },
    },
    "handlers": {
        "console": {
            "class": "logging.StreamHandler",
            "formatter": "console" if not env("STRUCTLOG_JSON_LOGS") else "json",
        },
    },
    "root": {
        "handlers": ["console"],
        "level": env("LOG_LEVEL"),
    },
    "loggers": {
        "django": {
            "handlers": ["console"],
            "level": "INFO",
            "propagate": False,
        },
        "django.request": {
            "handlers": ["console"],
            "level": "WARNING",
            "propagate": False,
        },
        "django.db.backends": {
            "handlers": ["console"],
            "level": "WARNING",
            "propagate": False,
        },
        "celery": {
            "handlers": ["console"],
            "level": "INFO",
            "propagate": False,
        },
        "personal_os": {
            "handlers": ["console"],
            "level": env("LOG_LEVEL"),
            "propagate": False,
        },
    },
}

structlog.configure(
    processors=[
        structlog.stdlib.filter_by_level,
        structlog.stdlib.add_logger_name,
        structlog.stdlib.add_log_level,
        structlog.stdlib.PositionalArgumentsFormatter(),
        structlog.processors.TimeStamper(fmt="iso"),
        structlog.processors.StackInfoRenderer(),
        structlog.processors.format_exc_info,
        structlog.processors.UnicodeDecoder(),
        structlog.stdlib.ProcessorFormatter.wrap_for_formatter,
    ],
    logger_factory=structlog.stdlib.LoggerFactory(),
    wrapper_class=structlog.stdlib.BoundLogger,
    cache_logger_on_first_use=True,
)

# Phase 6 (69) hardening basics: security headers always on;
# transport-security flags env-driven for local http vs HTTPS.
SECURE_CONTENT_TYPE_NOSNIFF = True
SECURE_REFERRER_POLICY = "same-origin"
SECURE_CROSS_ORIGIN_OPENER_POLICY = "same-origin"
X_FRAME_OPTIONS = "DENY"
SESSION_COOKIE_HTTPONLY = True
SESSION_COOKIE_SAMESITE = "Lax"
CSRF_COOKIE_SAMESITE = "Lax"
REFRESH_COOKIE_NAME = env("REFRESH_COOKIE_NAME")
REFRESH_COOKIE_SECURE = env("REFRESH_COOKIE_SECURE")
REFRESH_COOKIE_SAMESITE = env("REFRESH_COOKIE_SAMESITE")
REFRESH_COOKIE_PATH = "/api/v1/"
SESSION_COOKIE_SECURE = REFRESH_COOKIE_SECURE
CSRF_COOKIE_SECURE = REFRESH_COOKIE_SECURE
SECURE_SSL_REDIRECT = env("SECURE_SSL_REDIRECT")
SECURE_HSTS_SECONDS = env("SECURE_HSTS_SECONDS")
SECURE_HSTS_INCLUDE_SUBDOMAINS = SECURE_HSTS_SECONDS > 0
SECURE_PROXY_SSL_HEADER = ("HTTP_X_FORWARDED_PROTO", "https")

# Feature flags
FEATURE_AI_ENABLED = env("FEATURE_AI_ENABLED")
FEATURE_VOICE_ENABLED = env("FEATURE_VOICE_ENABLED")
FEATURE_ANALYTICS_ENABLED = env("FEATURE_ANALYTICS_ENABLED")

FRONTEND_URL = env("FRONTEND_URL")

# AI / voice / attachment providers (see modules/ai, modules/voice,
# shared/storage.py). Keys are read from env only; empty = not set.
AI_PROVIDER = env("AI_PROVIDER")
AI_MODEL = env("AI_MODEL")
OPENAI_API_KEY = env("OPENAI_API_KEY")
OPENAI_BASE_URL = env("OPENAI_BASE_URL")
ANTHROPIC_API_KEY = env("ANTHROPIC_API_KEY")
ANTHROPIC_BASE_URL = env("ANTHROPIC_BASE_URL")
VOICE_STT_PROVIDER = env("VOICE_STT_PROVIDER")
ATTACHMENTS_STORAGE_BACKEND = env("ATTACHMENTS_STORAGE_BACKEND")

# Application specific settings
PERSONAL_OS = {
    "FUNCTIONAL_CURRENCY": "IRR",
    "DEFAULT_TIMEZONE": "UTC",
    "MAX_FILE_SIZE_MB": 50,
    "ALLOWED_FILE_TYPES": [
        "image/jpeg",
        "image/png",
        "image/gif",
        "image/webp",
        "application/pdf",
        "text/plain",
        "text/markdown",
        "application/json",
        "audio/mpeg",
        "audio/wav",
        "audio/ogg",
        "audio/webm",
    ],
    "AI_MAX_CONVERSATION_HISTORY": 50,
    "AI_MAX_TOOL_CALLS_PER_RUN": 20,
    "AI_APPROVAL_EXPIRY_HOURS": 24,
    "VOICE_MAX_DURATION_SECONDS": 300,
    "VOICE_MAX_FILE_SIZE_MB": 25,
}
