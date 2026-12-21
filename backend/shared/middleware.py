"""
Custom middleware for Personal OS.
"""
import uuid
import logging
import structlog
from django.utils.deprecation import MiddlewareMixin
from django.http import HttpRequest, HttpResponse

logger = structlog.get_logger(__name__)


class RequestIDMiddleware(MiddlewareMixin):
    """Add correlation ID to each request."""

    def process_request(self, request: HttpRequest) -> None:
        request_id = request.headers.get("X-Request-ID") or str(uuid.uuid4())
        request.request_id = request_id
        # Add to structlog context
        structlog.contextvars.bind_contextvars(request_id=request_id)

    def process_response(self, request: HttpRequest, response: HttpResponse) -> HttpResponse:
        if hasattr(request, "request_id"):
            response["X-Request-ID"] = request.request_id
        return response


class StructuredLoggingMiddleware(MiddlewareMixin):
    """Structured logging for requests."""

    def process_request(self, request: HttpRequest) -> None:
        request._start_time = structlog._config._time()

    def process_response(self, request: HttpRequest, response: HttpResponse) -> HttpResponse:
        if hasattr(request, "_start_time"):
            duration = structlog._config._time() - request._start_time
            logger.info(
                "http_request",
                method=request.method,
                path=request.path,
                status_code=response.status_code,
                duration_ms=round(duration * 1000, 2),
                request_id=getattr(request, "request_id", None),
                user_id=str(request.user.id) if hasattr(request, "user") and request.user.is_authenticated else None,
            )
        return response


class OwnershipMiddleware(MiddlewareMixin):
    """Ensure ownership context is available."""

    def process_request(self, request: HttpRequest) -> None:
        if hasattr(request, "user") and request.user.is_authenticated:
            request.owner_id = request.user.id
        else:
            request.owner_id = None
