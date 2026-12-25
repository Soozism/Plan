"""Phase 6 (68) export endpoints, mounted under /api/v1/core/.

  GET /core/export/                      full JSON export (download)
  GET /core/export/<module>.csv          per-module CSV (all models)
  GET /core/export/<module>/<model>.csv  one model's CSV
"""
from django.http import HttpResponse
from rest_framework.permissions import IsAuthenticated
from rest_framework.response import Response
from rest_framework.views import APIView

from modules.core.application.export import (
    EXPORT_APPS, export_all_csv, export_module_csv,
    export_user_data)
from shared.domain.exceptions import NotFoundError


class ExportView(APIView):
    permission_classes = [IsAuthenticated]

    def initial(self, request, *args, **kwargs):
        # DRF reserves ?format= for renderer negotiation; our csv
        # format is a payload choice, so consume it before that.
        self._export_format = request.query_params.get("format")
        if self._export_format:
            query = request.query_params.copy()
            query.pop("format", None)
            request._request.GET = query
        super().initial(request, *args, **kwargs)

    def get(self, request):
        if getattr(self, "_export_format", None) == "csv":
            response = HttpResponse(export_all_csv(request.user),
                                    content_type="text/csv")
            response["Content-Disposition"] = (
                'attachment; filename="personal-os-export.csv"')
            return response
        data = export_user_data(request.user)
        response = Response(data)
        if request.query_params.get("download") in ("1", "true"):
            response["Content-Disposition"] = (
                'attachment; filename="personal-os-export.json"')
        return response


class ExportModuleCsvView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request, module=None, model=None):
        if module not in EXPORT_APPS:
            raise NotFoundError(f"unknown export module: {module}")
        try:
            content = export_module_csv(request.user, module, model)
        except ValueError as exc:
            raise NotFoundError(str(exc)) from exc
        filename = f"personal-os-{module}" + \
            (f"-{model}" if model else "") + ".csv"
        response = HttpResponse(content, content_type="text/csv")
        response["Content-Disposition"] = \
            f'attachment; filename="{filename}"'
        return response


class BackupStatusView(APIView):
    """GET /core/backup-status/ -- honest status: backups are the
    backup_data management command (no scheduler claims); reports
    current exportable row counts and the exact commands."""

    permission_classes = [IsAuthenticated]

    def get(self, request):
        data = export_user_data(request.user)
        return Response({
            "reported": True,
            "status": "manual",
            "last_backup_at": None,
            "location": "local file (operator-chosen)",
            "encrypted": False,
            "total_rows": data["total_rows"],
            "counts": data["counts"],
            "commands": {
                "backup": "python manage.py backup_data "
                          "--output backups/personal-os.json",
                "restore": "python manage.py restore_data "
                           "--input backups/personal-os.json",
                "export": "GET /api/v1/core/export/ "
                          "(?format=csv for CSV)",
            },
            "note": "No automatic backup schedule is configured; run "
                    "backup_data (e.g. from cron) and keep the file "
                    "+ .manifest.json together.",
        })


class SecurityStatusView(APIView):
    """GET /core/security-status/ -- hardening posture, no secrets."""

    permission_classes = [IsAuthenticated]

    def get(self, request):
        from django.conf import settings
        from django.utils import timezone as _tz

        from modules.core.management.commands.check_secrets import (
            secrets_findings)
        from modules.identity.infrastructure.models import UserSession
        findings = secrets_findings()
        return Response({
            "reported": True,
            "debug": settings.DEBUG,
            "active_sessions": UserSession.objects.filter(
                user=request.user, revoked_at__isnull=True,
                expires_at__gt=_tz.now()).count(),
            "refresh_cookie_httponly": True,
            "refresh_cookie_secure": getattr(
                settings, "REFRESH_COOKIE_SECURE", False),
            "refresh_cookie_samesite": getattr(
                settings, "REFRESH_COOKIE_SAMESITE", "Lax"),
            "security_headers": {
                "x_content_type_options": "nosniff",
                "x_frame_options": getattr(
                    settings, "X_FRAME_OPTIONS", "DENY"),
                "referrer_policy": getattr(
                    settings, "SECURE_REFERRER_POLICY", ""),
                "hsts_seconds": getattr(
                    settings, "SECURE_HSTS_SECONDS", 0),
            },
            "two_factor_enabled": False,
            "password_policy": "Django validators: similarity, "
                               "minimum length, common, numeric",
            "findings": findings,
            "findings_count": len(findings),
            "check_command": "python manage.py check_secrets --strict",
        })
