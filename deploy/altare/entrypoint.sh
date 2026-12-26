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
    # Fallback single-app mode (docs/DEPLOY-ALTARE.md): api+mcp+worker.
    python manage.py migrate --noinput
    python manage.py collectstatic --noinput --clear >/dev/null 2>&1 || true
    (cd /app && MCP_PORT=8765 python -m mcp_server --http --host 127.0.0.1 --port 8765 &)
    celery -A config.celery beat -l INFO \
      --scheduler django_celery_beat.schedulers:DatabaseScheduler &
    celery -A config.celery worker -l INFO --concurrency=2 &
    exec uvicorn config.asgi:application --host 0.0.0.0 --port "$PORT" --workers 2
    ;;
  *)
    echo "unknown APP_ROLE: $ROLE (api|mcp|worker|all)" >&2; exit 2;;
esac
