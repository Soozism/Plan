# Personal OS backend image for Altare (api / mcp / worker roles).
# One image, role chosen by APP_ROLE env or start command argument:
#   plan-api    APP_ROLE=api    (public HTTPS, $PORT)
#   plan-mcp    APP_ROLE=mcp    (public HTTPS, $PORT, /mcp)
#   plan-worker APP_ROLE=worker (no port)
FROM python:3.12-slim
ENV PYTHONUNBUFFERED=1 PIP_NO_CACHE_DIR=1 DJANGO_SETTINGS_MODULE=config.settings.production
WORKDIR /app
COPY pyproject.toml README.md ./
COPY backend ./backend
COPY mcp_server ./mcp_server
RUN pip install . "mcp==2.4.1" \
 && useradd --create-home --uid 10001 plan \
 && mkdir -p /app/backend/staticfiles /data \
 && chown -R plan:plan /app /data
COPY deploy/altare/entrypoint.sh /entrypoint.sh
COPY deploy/altare/combined_asgi.py /app/combined_asgi.py
COPY deploy/altare/plan-cache-ca.crt /app/plan-cache-ca.crt
COPY deploy/altare/plan-db-ca.crt /app/plan-db-ca.crt
RUN chmod +x /entrypoint.sh && chown plan:plan /app/combined_asgi.py /app/plan-cache-ca.crt /app/plan-db-ca.crt
USER plan
EXPOSE 8000
HEALTHCHECK --interval=20s --timeout=5s --retries=5 \
  CMD python -c "import os,urllib.request; urllib.request.urlopen(f\"http://127.0.0.1:{os.environ.get('PORT','8000')}/healthz\" if os.environ.get('APP_ROLE','api')=='mcp' else f\"http://127.0.0.1:{os.environ.get('PORT','8000')}/api/health/\")" || exit 1
ENTRYPOINT ["/entrypoint.sh"]
