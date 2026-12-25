"""Phase 6 (69): secrets / hardening check.

  python manage.py check_secrets            # warnings, exit 0
  python manage.py check_secrets --strict   # exit 1 on any finding

Local deployment is the default, so findings are warnings unless
--strict (use it before exposing the server beyond localhost).
Values themselves are never printed.
"""
from django.conf import settings
from django.core.management.base import BaseCommand, CommandError

_INSECURE_MARKERS = ("django-insecure", "minioadmin", "changeme",
                     "secret-key-for-local")


def secrets_findings() -> list[dict]:
    findings = []

    def add(level, check, message):
        findings.append({"level": level, "check": check,
                         "message": message})

    secret = str(getattr(settings, "SECRET_KEY", "") or "")
    if not secret or any(m in secret for m in _INSECURE_MARKERS):
        add("error", "SECRET_KEY",
            "SECRET_KEY is unset or the shipped dev default; set a "
            "long random SECRET_KEY in .env.")
    jwt = str(getattr(settings, "SIMPLE_JWT", {}).get("SIGNING_KEY")
              or "")
    if not jwt or any(m in jwt for m in _INSECURE_MARKERS):
        add("error", "JWT_SECRET_KEY",
            "JWT signing key is unset or the dev default; set "
            "JWT_SECRET_KEY in .env.")
    if getattr(settings, "DEBUG", False):
        add("warning", "DEBUG",
            "DEBUG is on; turn it off before exposing beyond localhost.")
    hosts = list(getattr(settings, "ALLOWED_HOSTS", []) or [])
    if "*" in hosts:
        add("warning", "ALLOWED_HOSTS",
            "ALLOWED_HOSTS contains '*'; pin it to your hostnames.")
    if getattr(settings, "CORS_ALLOW_ALL_ORIGINS", False):
        add("warning", "CORS",
            "CORS allows all origins (DEBUG); pin CORS_ALLOWED_ORIGINS.")
    for name in ("AWS_ACCESS_KEY_ID", "AWS_SECRET_ACCESS_KEY"):
        value = str(getattr(settings, name, "") or "")
        if value in ("minioadmin",):
            add("warning", name,
                f"{name} is the MinIO default; change it if object "
                "storage is reachable beyond localhost.")
    if getattr(settings, "EMAIL_HOST", "") and not getattr(
            settings, "EMAIL_HOST_PASSWORD", ""):
        add("warning", "EMAIL_HOST_PASSWORD",
            "EMAIL_HOST is set but EMAIL_HOST_PASSWORD is empty.")
    if not getattr(settings, "DEBUG", False) and not getattr(
            settings, "REFRESH_COOKIE_SECURE", False):
        add("warning", "REFRESH_COOKIE_SECURE",
            "DEBUG is off but the refresh cookie is not Secure; set "
            "REFRESH_COOKIE_SECURE=true behind HTTPS.")
    if not getattr(settings, "DEBUG", False) and not getattr(
            settings, "SECURE_SSL_REDIRECT", False):
        add("warning", "SECURE_SSL_REDIRECT",
            "DEBUG is off but SECURE_SSL_REDIRECT is off; enable it "
            "behind HTTPS (SECURE_SSL_REDIRECT=true).")
    return findings


class Command(BaseCommand):
    help = "Check secrets/hardening settings (never prints values)."

    def add_arguments(self, parser):
        parser.add_argument("--strict", action="store_true",
                            help="Fail (exit 1) on any finding.")

    def handle(self, *args, **options):
        findings = secrets_findings()
        for finding in findings:
            style = self.style.ERROR if finding["level"] == "error" \
                else self.style.WARNING
            self.stdout.write(style(
                f"[{finding['level']}] {finding['check']}: "
                f"{finding['message']}"))
        if not findings:
            self.stdout.write(self.style.SUCCESS(
                "secrets check: no findings"))
        elif options["strict"]:
            raise CommandError(
                f"secrets check failed: {len(findings)} finding(s)")
        else:
            self.stdout.write(
                f"secrets check: {len(findings)} warning(s) "
                "(--strict to fail)")
