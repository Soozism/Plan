"""
Exception handlers for Personal OS.
"""
import logging
import uuid
from django.core.exceptions import ValidationError as DjangoValidationError
from django.db import IntegrityError
from django.http import HttpRequest, JsonResponse
from rest_framework.views import exception_handler as drf_exception_handler
from rest_framework.response import Response
from rest_framework import status
from shared.domain.exceptions import DomainError

logger = logging.getLogger(__name__)


def custom_exception_handler(exc: Exception, context: dict) -> Response | None:
    """Custom DRF exception handler with standardized error format."""
    request = context.get("request")
    request_id = getattr(request, "request_id", None) or str(uuid.uuid4())

    # Handle domain errors
    if isinstance(exc, DomainError):
        error_data = exc.to_dict()
        error_data["request_id"] = request_id
        return Response({"error": error_data}, status=exc.http_status if hasattr(exc, "http_status") else status.HTTP_400_BAD_REQUEST)

    # Django model/field validation errors raised outside serializers
    # (e.g. a malformed UUID or date reaching a queryset filter) are
    # client errors, not server errors.
    if isinstance(exc, DjangoValidationError):
        return Response(
            {"error": {
                "code": "VALIDATION_ERROR",
                "message": "Request validation failed",
                "details": {"messages": list(exc.messages)},
                "request_id": request_id,
            }},
            status=status.HTTP_400_BAD_REQUEST,
        )

    # Unique-constraint violations that slip past explicit validation
    # (including races) are conflicts, not server errors.
    if isinstance(exc, IntegrityError):
        logger.warning("Integrity error returned as conflict", exc_info=exc,
                       extra={"request_id": request_id})
        return Response(
            {"error": {
                "code": "CONFLICT",
                "message": "Resource conflict",
                "details": {},
                "request_id": request_id,
            }},
            status=status.HTTP_409_CONFLICT,
        )

    # Let DRF handle other exceptions
    response = drf_exception_handler(exc, context)

    if response is not None:
        # Standardize DRF error format
        error_data = {
            "code": "VALIDATION_ERROR" if response.status_code == 400 else "ERROR",
            "message": "Request validation failed" if response.status_code == 400 else "An error occurred",
            "details": response.data,
            "request_id": request_id,
        }
        return Response({"error": error_data}, status=response.status_code)

    # Unhandled exception - log and return 500
    logger.exception("Unhandled exception", exc_info=exc, extra={"request_id": request_id})
    return Response(
        {"error": {
            "code": "INTERNAL_ERROR",
            "message": "An internal server error occurred",
            "details": {},
            "request_id": request_id,
        }},
        status=status.HTTP_500_INTERNAL_SERVER_ERROR,
    )


# Django error handlers (for non-DRF views)
def bad_request(request: HttpRequest, exception: Exception) -> JsonResponse:
    return JsonResponse({
        "error": {
            "code": "BAD_REQUEST",
            "message": "Bad request",
            "details": {},
            "request_id": getattr(request, "request_id", str(uuid.uuid4())),
        }
    }, status=400)


def permission_denied(request: HttpRequest, exception: Exception) -> JsonResponse:
    return JsonResponse({
        "error": {
            "code": "PERMISSION_DENIED",
            "message": "Permission denied",
            "details": {},
            "request_id": getattr(request, "request_id", str(uuid.uuid4())),
        }
    }, status=403)


def not_found(request: HttpRequest, exception: Exception) -> JsonResponse:
    return JsonResponse({
        "error": {
            "code": "NOT_FOUND",
            "message": "Resource not found",
            "details": {},
            "request_id": getattr(request, "request_id", str(uuid.uuid4())),
        }
    }, status=404)


def server_error(request: HttpRequest) -> JsonResponse:
    return JsonResponse({
        "error": {
            "code": "INTERNAL_ERROR",
            "message": "Internal server error",
            "details": {},
            "request_id": getattr(request, "request_id", str(uuid.uuid4())),
        }
    }, status=500)
