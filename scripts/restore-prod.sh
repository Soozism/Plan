#!/usr/bin/env bash
# Usage: ./scripts/restore-prod.sh backups/db-YYYYMMDD-HHMMSS.dump
# Stops app services, restores Postgres, restarts. MinIO: extract the
# matching minio-*.tar.gz into the minio_data volume manually if needed.
set -euo pipefail
cd "$(dirname "$0")/.."
DUMP=${1:?usage: restore-prod.sh backups/db-....dump}
set -a; source .env.prod; set +a
COMPOSE="docker compose -f docker-compose.prod.yml --env-file .env.prod"
$COMPOSE stop backend celery_worker celery_beat mcp
$COMPOSE exec -T db pg_restore -U "${POSTGRES_USER:-personal_os}" \
  -d "${POSTGRES_DB:-personal_os}" --clean --if-exists < "$DUMP"
$COMPOSE up -d
echo "restore done; check https://${DOMAIN}/api/health/"
