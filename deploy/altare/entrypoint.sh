#!/bin/sh
set -e
ROLE="${1:-${APP_ROLE:-api}}"
PORT="${PORT:-8000}"
cd /app/backend
case "$ROLE" in
  api)
    python manage.py migrate --noinput
    python manage.py collectstatic --noinput --clear >/dev/null 2>&1 || true
    exec uvicorn config.asgi:application --host 0.0.0.0 --port "$PORT" --workers 2
    ;;
  mcp)
    cd /app
    exec python -m mcp_server --http --host 0.0.0.0 --port "$PORT"
    ;;
  worker)
    celery -A config.celery beat -l INFO \
      --scheduler django_celery_beat.schedulers:DatabaseScheduler &
    exec celery -A config.celery worker -l INFO --concurrency=2 \
      -Q default,notifications,reminders,recurrence,analytics,search,ai,voice,maintenance
    ;;
  api-worker)
    # Quota fallback: API + Celery in one app (saves one app/disk).
    python manage.py migrate --noinput
    python manage.py collectstatic --noinput --clear >/dev/null 2>&1 || true
    celery -A config.celery beat -l INFO \
      --scheduler django_celery_beat.schedulers:DatabaseScheduler &
    celery -A config.celery worker -l INFO --concurrency=2 &
    exec uvicorn config.asgi:application --host 0.0.0.0 --port "$PORT" --workers 2
    ;;
  all)
    # Single-app mode (free tier: one Altare app): api+worker+beat+mcp.
    # MCP is mounted on the same public port at /mcp by combined_asgi;
    # its client calls this same process over loopback.
    python manage.py migrate --noinput
    python manage.py collectstatic --noinput --clear >/dev/null 2>&1 || true
    celery -A config.celery beat -l INFO \
      --scheduler django_celery_beat.schedulers:DatabaseScheduler &
    celery -A config.celery worker -l INFO --concurrency=2 \
      -Q default,notifications,reminders,recurrence,analytics,search,ai,voice,maintenance &
    cd /app
    PERSONAL_OS_API_URL="http://127.0.0.1:$PORT" \
      exec uvicorn combined_asgi:application --host 0.0.0.0 --port "$PORT" --workers 1
    ;;
  *)
    echo "unknown APP_ROLE: $ROLE (api|mcp|worker|all)" >&2; exit 2;;
esac
