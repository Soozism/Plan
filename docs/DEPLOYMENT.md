# Deployment runbook

## Production topology

| Piece | Where | Notes |
|---|---|---|
| API + worker + beat + MCP | Altare app `plan-api`, `APP_ROLE=all` | one app (free tier), image `ghcr.io/soozism/plan` |
| Database | Altare managed PostgreSQL | `DATABASE_URL` set manually |
| Cache/broker | Altare managed Valkey | `REDIS_URL` set manually |
| Attachments | Altare U3 bucket | connected manually |
| Web frontend | Docker on VPS `46.100.234.41:8081` | image `ghcr.io/soozism/plan-web:latest` |

Public addresses: API/MCP `https://plan-api.go.altare.global`
(MCP at `/mcp`, health at `/api/health/`, MCP health `/healthz`);
raw HTTP `http://nl-ams05.altare.global:30629`; frontend
`http://46.100.234.41:8081`.

## Images and CI

`.github/workflows/altare-images.yml` builds `plan` and `plan-web` on
every push to `master`, tagging `latest` **and the commit SHA**.
`deploy/altare/Dockerfile.web` pins Flutter 3.50.4 and runs
`tool/fetch_fonts.py` before `flutter build web`.

**Altare “Check for updates” is unreliable for `latest`** — it has
repeatedly reported no update while a newer image existed, and restarts
reused the old digest. Deploy by **pinning the SHA tag**:
Settings → Image → `ghcr.io/soozism/plan:<full-commit-sha>` → deploy.
Verify digest changed, app Running, then check `/api/health/`,
`/healthz`, `/mcp` (401 without token, 401 with a fake token — never
500), and an authenticated MCP `list-tools` (582 tools).

## Environment (Altare app)

`APP_ROLE=all`, `PORT=8000`, `SECRET_KEY`, `JWT_SECRET_KEY`,
`DATABASE_URL`, `REDIS_URL`, `PLAN_API_DOMAIN=nl-ams05.altare.global`,
`CORS_ALLOWED_ORIGINS=http://46.100.234.41:8081` (exact origin, port
included, no trailing slash), U3 variables from the storage connection.
Connect-to-app did **not** inject `DATABASE_URL`/`REDIS_URL`; set them
manually. Secrets live only in Altare variables, never in git.

## TLS verification for managed services

Altare Postgres/Valkey present self-signed certificates. Their public
CA certs are baked into the image (`deploy/altare/plan-db-ca.crt`,
`plan-cache-ca.crt` — public certs only, no private keys) and
`production.py` upgrades connections to verified TLS
(`sslmode=verify-full` for Postgres; `ssl_cert_reqs` for Redis —
note the format differs per library: redis-py wants `required`,
Celery wants `CERT_REQUIRED`). If Altare rotates a CA, replace the
file and push. Before open-sourcing, remove these personal CAs and
inject via env/volume (`DATABASE_CA_CERT` / `REDIS_CA_CERT` overrides
already exist).

## MCP behind Cloudflare

Cloudflare in front of Altare returns **403 error 1010** for
`Python-urllib` user agents. MCP clients must send a browser-like
`User-Agent`. The SDK's DNS-rebinding protection also needs the public
host allowlisted (`MCP_ALLOWED_HOSTS` env, comma-separated; defaults
include `plan-api.go.altare.global`); origin validation is disabled
because non-browser clients cannot be enumerated — the PAT is the gate.

## Frontend on the VPS

```bash
docker pull ghcr.io/soozism/plan-web:latest
docker rm -f plan-web
docker run -d --name plan-web --restart unless-stopped -p 8081:8080   -e PORT=8080 -e API_BASE_URL=https://plan-api.go.altare.global   ghcr.io/soozism/plan-web:latest
```

`API_BASE_URL` is runtime config (`config.js`), no rebuild needed.
HTTP page → HTTPS API is allowed (not mixed content); CORS must list
the frontend origin. The frontend itself still needs HTTPS (domain +
Caddy) so WebCrypto secure storage and secure cookies work natively;
until then token storage falls back to localStorage with a timeout.

## App builds (Android + Windows)

`.github/workflows/app-builds.yml` is manual (`workflow_dispatch`)
with an `api_base_url` input — pass
`https://plan-api.go.altare.global`. Artifacts: `personal-os-android`
(APK, debug-signed) and `personal-os-windows` (copy the whole Release
folder). The API URL is baked in via `--dart-define`, so rebuild after
domain changes. Android manifest needs INTERNET permission;
`usesCleartextTraffic` can be removed now that the API is HTTPS.

**Workflow files cannot be pushed by the GitHub connector** (403 —
the integration lacks the `workflow` scope, by GitHub design). Edit
`.github/workflows/*` from the PC or the GitHub web UI.

## Rollback

Pin the previous SHA tag in Altare Settings → Image and deploy; for
the frontend, run the previous `plan-web` digest. Database migrations
are guarded/idempotent; there is no down-migration path — restore from
backup if a migration must be undone.
