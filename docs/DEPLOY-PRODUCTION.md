# Personal OS — Production deployment (server + MCP for Muse)

Stack: Caddy (automatic HTTPS) → frontend / backend API / MCP, plus
Postgres, Redis, MinIO, Celery worker+beat. Only ports **80/443** are
public; everything else stays on the internal Docker network.

- `https://DOMAIN/` — app
- `https://DOMAIN/api/` — API
- `https://DOMAIN/mcp` — MCP for Muse (PAT bearer required, rate limited)

## 1. Server prerequisites

- A Linux server with Docker + Compose v2, ports 80/443 open
  (`ufw allow 80,443/tcp && ufw allow 443/udp`), DNS `A` record for
  `DOMAIN` pointing at the server **before** first start (Let's Encrypt).

## 2. Configure secrets

```bash
cp .env.prod.example .env.prod
openssl rand -hex 32   # run per secret; fill every value in .env.prod
chmod 600 .env.prod    # never commit this file
```

## 3. Build and start

```bash
docker compose -f docker-compose.prod.yml --env-file .env.prod up -d --build
docker compose -f docker-compose.prod.yml --env-file .env.prod ps
curl https://DOMAIN/api/health/
```

First start runs migrations + collectstatic in the backend container.
Register your account in the app, then create a token:
Settings → Security → Access tokens (read+write, e.g. 90 days).
The secret is shown once.

## 4. Connect Muse

Tell Muse your domain (not the token). Muse issues a secure
entry link for the API key; you paste the PAT there. It is stored in
Muse's secure vault and sent only as `Authorization: Bearer …` to
`https://DOMAIN/mcp`. Never paste the token in chat.

Verify manually (optional):

```bash
curl -i https://DOMAIN/mcp            # expect 401 without a token
```

## 5. Backup / restore

```bash
./scripts/backup-prod.sh              # db dump + MinIO tar, 14-day rotation
crontab -e                            # 30 3 * * * cd /opt/personal-os && ./scripts/backup-prod.sh
./scripts/restore-prod.sh backups/db-YYYYMMDD-HHMMSS.dump
```

Test a restore once before you rely on it. Copy `backups/` off-server.

## 6. Update / rollback

```bash
./scripts/backup-prod.sh
git pull
docker compose -f docker-compose.prod.yml --env-file .env.prod up -d --build
curl https://DOMAIN/api/health/
```

Rollback: `git checkout <previous-tag>` then rebuild as above; if a
migration must be undone, restore the pre-update backup instead.

## Notes

- `DEBUG` is off, allowed hosts/CORS come from `DOMAIN`, HSTS on,
  DRF throttling on, MCP rate limited at Caddy (240/min/IP) and in the
  MCP server (120/min/token).
- Changing `DOMAIN` requires rebuilding the frontend image (the API
  URL is baked in at build time).
- Email (password reset) needs `EMAIL_HOST*` in `.env.prod`.
