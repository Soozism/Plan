#!/usr/bin/env bash
# Nightly backup: Postgres dump + MinIO data, rotated 14 days.
# Cron example (03:30 daily):
#   30 3 * * * cd /opt/personal-os && ./scripts/backup-prod.sh >> /var/log/personal-os-backup.log 2>&1
set -euo pipefail
cd "$(dirname "$0")/.."
set -a; source .env.prod; set +a
STAMP=$(date +%Y%m%d-%H%M%S)
mkdir -p backups
docker compose -f docker-compose.prod.yml --env-file .env.prod exec -T db \
  pg_dump -U "${POSTGRES_USER:-personal_os}" -d "${POSTGRES_DB:-personal_os}" -Fc \
  > "backups/db-${STAMP}.dump"
docker compose -f docker-compose.prod.yml --env-file .env.prod run --rm --no-deps \
  -v "$PWD/backups:/backups" --entrypoint sh minio \
  -c "tar czf /backups/minio-${STAMP}.tar.gz -C /data ." || true
find backups -type f -mtime +14 -delete
echo "backup done ${STAMP}"
