"""
Health check views for Personal OS.
"""
from django.http import JsonResponse
from django.db import connections
from django.core.cache import cache
from rest_framework.views import APIView
from rest_framework.permissions import AllowAny
import time


class HealthCheckView(APIView):
    """Comprehensive health check."""
    permission_classes = [AllowAny]

    def get(self, request):
        checks = {}
        overall_healthy = True

        # Database check
        db_start = time.time()
        try:
            connections["default"].ensure_connection()
            with connections["default"].cursor() as cursor:
                cursor.execute("SELECT 1")
            checks["database"] = {
                "status": "healthy",
                "latency_ms": round((time.time() - db_start) * 1000, 2),
            }
        except Exception as e:
            checks["database"] = {"status": "unhealthy", "error": str(e)}
            overall_healthy = False

        # Cache check
        cache_start = time.time()
        try:
            cache.set("health_check", "ok", 10)
            cache.get("health_check")
            checks["cache"] = {
                "status": "healthy",
                "latency_ms": round((time.time() - cache_start) * 1000, 2),
            }
        except Exception as e:
            checks["cache"] = {"status": "unhealthy", "error": str(e)}
            overall_healthy = False

        # Celery check (optional - just check broker connectivity)
        checks["celery"] = {"status": "unknown", "note": "Broker connectivity not checked in health endpoint"}

        status_code = 200 if overall_healthy else 503
        return JsonResponse({
            "status": "healthy" if overall_healthy else "unhealthy",
            "checks": checks,
            "timestamp": time.time(),
        }, status=status_code)


class ReadinessCheckView(APIView):
    """Readiness check - service ready to handle requests."""
    permission_classes = [AllowAny]

    def get(self, request):
        # Check database
        try:
            connections["default"].ensure_connection()
        except Exception:
            return JsonResponse({"status": "not ready", "reason": "database unavailable"}, status=503)

        return JsonResponse({"status": "ready"})


class LivenessCheckView(APIView):
    """Liveness check - service is alive."""
    permission_classes = [AllowAny]

    def get(self, request):
        return JsonResponse({"status": "alive"})
