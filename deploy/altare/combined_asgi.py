"""Single-app ASGI dispatcher: Django API + MCP on one public port.

Used by APP_ROLE=all (free-tier single Altare app): /mcp and /healthz go
to the MCP server, everything else to Django. Celery worker+beat run as
sibling processes from entrypoint.sh; the MCP client talks back to this
same process over loopback (PERSONAL_OS_API_URL=http://127.0.0.1:$PORT).
"""
import os
import sys

sys.path.insert(0, "/app/backend")
sys.path.insert(0, "/app")
os.environ.setdefault("DJANGO_SETTINGS_MODULE", "config.settings.production")

from django.core.asgi import get_asgi_application  # noqa: E402

_django_app = get_asgi_application()
_mcp_app = None


def _get_mcp_app():
    global _mcp_app
    if _mcp_app is None:
        from mcp_server.server import http_app

        _mcp_app = http_app()
    return _mcp_app


async def application(scope, receive, send):
    path = scope.get("path", "")
    # Lifespan must reach the MCP app so its session manager task group
    # starts; Django's ASGI app has no lifespan work.
    if scope["type"] == "lifespan":
        await _get_mcp_app()(scope, receive, send)
    elif scope["type"] == "http" and (path == "/healthz" or path.startswith("/mcp")):
        await _get_mcp_app()(scope, receive, send)
    else:
        await _django_app(scope, receive, send)
