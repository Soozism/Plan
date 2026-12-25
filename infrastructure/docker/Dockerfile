FROM python:3.12-slim

ENV PYTHONUNBUFFERED=1 \
    PYTHONDONTWRITEBYTECODE=1 \
    PIP_NO_CACHE_DIR=1 \
    PIP_DISABLE_PIP_VERSION_CHECK=1 \
    PYTHONPATH=/app/backend

WORKDIR /app

RUN apt-get update && apt-get install -y --no-install-recommends \
    build-essential \
    libpq-dev \
    curl \
    && rm -rf /var/lib/apt/lists/*

# Dependencies first: this layer only rebuilds when pyproject.toml or
# README.md (referenced by pyproject) changes, not on every code edit.
# The editable install resolves against the source copied below; the
# placeholder package dirs let it succeed before the real source lands.
COPY pyproject.toml README.md ./
RUN mkdir -p backend scripts && pip install --upgrade pip && pip install -e ".[dev]"

# Real source. In compose this is shadowed by the ./backend bind mount
# for live editing, but the image must also run standalone.
COPY backend ./backend
COPY scripts ./scripts

RUN useradd --create-home --shell /bin/bash appuser && \
    chown -R appuser:appuser /app
USER appuser

WORKDIR /app/backend

EXPOSE 8000

# No HEALTHCHECK here on purpose: celery worker/beat reuse this image
# and serve no HTTP, so an image-level :8000 probe marked them
# permanently unhealthy. docker-compose.yml defines the backend
# healthcheck and disables it for the celery services.
