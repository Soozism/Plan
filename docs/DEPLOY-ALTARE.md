# Deploy Personal OS on Altare (separate app per component)

Do **not** use the GitHub-app form from the screenshot (detected
Python 3.14, `pip install .`, `npm start`): that is the wrong shape for
this repo. Use **Docker image** apps built by GitHub Actions to GHCR.

## Architecture

| App | Image | Start | Public | Resources (of 4 GiB / 125% CPU / 15 GiB) |
|---|---|---|---|---|
| plan-web | ghcr.io/soozism/plan-web:latest | (default) | HTTPS, port 8080 | 512 MiB, 10% CPU, 1 GiB disk |
| plan-api | ghcr.io/soozism/plan:latest | APP_ROLE=api | HTTPS, port 8000 | 1536 MiB, 50% CPU, 5 GiB disk |
| plan-mcp | ghcr.io/soozism/plan:latest | APP_ROLE=mcp | HTTPS, port 8765 | 512 MiB, 20% CPU, 3 GiB disk |
| plan-worker | ghcr.io/soozism/plan:latest | APP_ROLE=worker | **no port** | 1024 MiB, 40% CPU, 3 GiB disk |
| Total | | | | 3.5 GiB, 120% CPU, 12 GiB (headroom kept) |

Storage (not apps): managed **Postgres**, **Valkey**, **U3 bucket**
from Storage. MCP talks to the API over Private Networking
(`http://plan-api.internal:8000`); only web/api/mcp are public.

If Altare enforces a 5 GiB minimum disk per app and the total exceeds
quota: merge worker into the API app (APP_ROLE=api-worker, delete
plan-worker). Last resort: one app APP_ROLE=all + plan-web.

## Order of creation (exact)

### 0. GitHub first
1. Commit this repo (including `.github/workflows/altare-images.yml`)
   and push to master. The workflow builds both images to GHCR.
2. In GitHub → Packages → `plan` and `plan-web` → Package settings →
   make each **public** (or keep private and add a registry login in
   Altare with a token that has `read:packages`).

### 1. Storage
3. Storage → Postgres → Create (name `plan-db`, same region as apps).
4. Storage → Valkey → Create (name `plan-cache`).
5. Storage → U3 → Create bucket (name `plan-uploads`, same region).

### 2. plan-api (create first; others need its domain)
6. Apps → Create app → **Docker image** → image
   `ghcr.io/soozism/plan:latest` → Check.
7. Name `plan-api`, Port `8000`, resources from the table,
   Update automatically: ON.
8. Variables:
   - `APP_ROLE=api`, `PORT=8000`
   - `SECRET_KEY=` (generate: `openssl rand -hex 32`)
   - `JWT_SECRET_KEY=` (another generated value)
   - `PLAN_WEB_DOMAIN=` (fill after step 10; redeploy then)
9. Connect to app: Postgres (`DATABASE_URL` appears), Valkey
   (`REDIS_URL`), U3 bucket read/write (`S3_*`/`AWS_*` appear).
   Do not type these by hand.
10. Create. Note its HTTPS domain, e.g. `plan-api.go.altare.global`.
    Check `https://<api-domain>/api/health/` returns ok.

### 3. plan-web
11. Create app → Docker image `ghcr.io/soozism/plan-web:latest`,
    name `plan-web`, Port `8080`, resources from the table,
    Update automatically ON.
12. Variables: `PORT=8080`,
    `API_BASE_URL=https://<api-domain from step 10>` (no trailing slash).
13. Create; note the web domain. Then set on plan-api:
    `PLAN_WEB_DOMAIN=<web-domain>` and
    `PLAN_API_DOMAIN=<api-domain>`; redeploy plan-api (CORS/hosts).

### 4. plan-worker
14. Create app → Docker image `ghcr.io/soozism/plan:latest`,
    name `plan-worker`, **leave Port empty**, resources from table.
15. Variables: `APP_ROLE=worker`, same `SECRET_KEY`/`JWT_SECRET_KEY`
    as plan-api. Connect Postgres + Valkey + U3 like step 9.

### 5. plan-mcp
16. Create app → Docker image `ghcr.io/soozism/plan:latest`,
    name `plan-mcp`, Port `8765`, resources from table,
    Update automatically ON.
17. Variables: `APP_ROLE=mcp`, `PORT=8765`,
    `PERSONAL_OS_API_URL=http://plan-api.internal:8000`
    (Private Networking; if the internal name differs, check
    Team → Network → Private network and use `plan-api.<team>.internal`).
    No database/storage connection needed for MCP.
18. Create; note the MCP domain. `https://<mcp-domain>/healthz` = ok,
    and `/mcp` without a token must return 401.

### 6. First user + Muse connection
19. Open the web domain, register your account.
20. Settings → Security → Access tokens → create a read+write PAT
    (shown once; never paste it in chat).
21. Give Muse the **MCP domain only**; Muse issues a secure entry
    link for the PAT and verifies with list-tools + get_today_summary.

## What NOT to press yet
- Do not create the GitHub-runtime app from the screenshot
  (`npm start` is wrong; nothing would boot).
- Do not create apps before the GHCR images exist (step 0), or the
  image Check fails.
- Do not set DATABASE_URL/REDIS_URL/S3 keys by hand; use Connect to app.
- Do not give plan-worker a port/domain.

## Updates
Push to master → Actions rebuilds images → Altare auto-updates apps
with Update automatically ON (checks the tag periodically). The API
runs migrations on start; guarded migrations are idempotent.
