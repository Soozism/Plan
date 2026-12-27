"""Production settings: HTTPS behind Caddy, debug off, env-driven hosts.

Required env: SECRET_KEY, JWT_SECRET_KEY, DATABASE_URL, ALLOWED_HOSTS,
CORS_ALLOWED_ORIGINS. Refuses to boot with the insecure dev defaults.
"""
import os

from .base import *  # noqa: F401,F403
from .base import env

DEBUG = False

_insecure = {
    "django-insecure-dev-secret-key-for-local-development-only",
    "django-insecure-jwt-secret-key-for-local-development-only",
    "",
}
if SECRET_KEY in _insecure or len(SECRET_KEY) < 32:  # noqa: F405
    raise RuntimeError("Set a strong SECRET_KEY (>=32 chars) for production.")
_jwt_secret = os.environ.get("JWT_SECRET_KEY", "")
if _jwt_secret in _insecure or len(_jwt_secret) < 32:
    raise RuntimeError("Set a strong JWT_SECRET_KEY (>=32 chars) for production.")

# Altare: domains are assigned at app creation, so derive hosts/CORS
# from PLAN_API_DOMAIN / PLAN_WEB_DOMAIN when explicit lists are absent.
_api_domain = os.environ.get("PLAN_API_DOMAIN", "")
_web_domain = os.environ.get("PLAN_WEB_DOMAIN", "")
ALLOWED_HOSTS = env.list("ALLOWED_HOSTS", default=[]) or [  # noqa: F405
    h for h in (_api_domain, ".go.altare.global", ".internal",
                "localhost", "127.0.0.1") if h]
CORS_ALLOWED_ORIGINS = env.list("CORS_ALLOWED_ORIGINS", default=[]) or (  # noqa: F405
    [f"https://{_web_domain}"] if _web_domain else [])
CORS_ALLOW_ALL_ORIGINS = False

# Behind Caddy (TLS terminator on the same compose network).
SECURE_PROXY_SSL_HEADER = ("HTTP_X_FORWARDED_PROTO", "https")
SECURE_SSL_REDIRECT = env.bool("SECURE_SSL_REDIRECT", default=False)  # noqa: F405
SESSION_COOKIE_SECURE = True
CSRF_COOKIE_SECURE = True
REFRESH_COOKIE_SECURE = True
SECURE_HSTS_SECONDS = env.int("SECURE_HSTS_SECONDS", default=31536000)  # noqa: F405
SECURE_HSTS_INCLUDE_SUBDOMAINS = True
SECURE_CONTENT_TYPE_NOSNIFF = True
X_FRAME_OPTIONS = "DENY"
CSRF_TRUSTED_ORIGINS = CORS_ALLOWED_ORIGINS

# Rate limiting (per user / per PAT via user key; anon for login etc.).
REST_FRAMEWORK = {  # noqa: F405
    **REST_FRAMEWORK,  # noqa: F405
    "DEFAULT_THROTTLE_CLASSES": [
        "rest_framework.throttling.AnonRateThrottle",
        "rest_framework.throttling.UserRateThrottle",
    ],
    "DEFAULT_THROTTLE_RATES": {
        "anon": env("THROTTLE_ANON", default="60/min"),  # noqa: F405
        "user": env("THROTTLE_USER", default="600/min"),  # noqa: F405
    },
}

LOGGING["loggers"]["personal_os"]["level"] = "INFO"  # noqa: F405
STRUCTLOG_JSON_LOGS = True


# Altare managed Valkey: one REDIS_URL (rediss://) for cache + Celery.
# Celery's redis backend refuses rediss:// without ssl_cert_reqs, and
# django-redis needs it too. Altare's managed Valkey presents a
# self-signed certificate (verified live 2026-12-27); its CA cert is
# baked into the image at /app/plan-cache-ca.crt, so verify against it
# when present and fall back to CERT_NONE only without it. A URL that
# already specifies ssl_cert_reqs is left untouched.
def _rediss_url(url, cert_reqs):
    if url.startswith("rediss://") and "ssl_cert_reqs" not in url:
        sep = "&" if "?" in url else "?"
        ca = os.environ.get("REDIS_CA_CERT", "/app/plan-cache-ca.crt")
        if os.path.exists(ca):
            return f"{url}{sep}ssl_cert_reqs={cert_reqs}&ssl_ca_certs={ca}"
        none = "CERT_NONE" if cert_reqs == "CERT_REQUIRED" else "none"
        return f"{url}{sep}ssl_cert_reqs={none}"
    return url


# Altare managed Postgres: DATABASE_URL carries sslmode=require, which
# encrypts but does not verify the server. Its self-signed CA cert is
# baked into the image; upgrade to verify-full against it when present.
_db_ca = os.environ.get("DATABASE_CA_CERT", "/app/plan-db-ca.crt")
if os.path.exists(_db_ca):
    DATABASES["default"].setdefault("OPTIONS", {}).update(  # noqa: F405
        {"sslmode": "verify-full", "sslrootcert": _db_ca})

if os.environ.get("REDIS_URL"):
    # redis-py (django-redis cache) wants ssl_cert_reqs=required, while
    # Celery's redis backend wants CERT_REQUIRED; same CA either way.
    CACHES["default"]["LOCATION"] = _rediss_url(  # noqa: F405
        os.environ["REDIS_URL"], "required")
    if not os.environ.get("CELERY_BROKER_URL"):
        _celery_url = _rediss_url(os.environ["REDIS_URL"], "CERT_REQUIRED")
        CELERY_BROKER_URL = _celery_url
        CELERY_RESULT_BACKEND = _celery_url

# Serve collected static files (admin) from the API process itself.
try:
    import whitenoise  # noqa: F401
    MIDDLEWARE.insert(1, "whitenoise.middleware.WhiteNoiseMiddleware")  # noqa: F405
    STORAGES["staticfiles"] = {  # noqa: F405
        "BACKEND": "whitenoise.storage.CompressedStaticFilesStorage"}
except ImportError:
    pass
