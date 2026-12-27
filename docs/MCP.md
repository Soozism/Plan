# MCP guide

Endpoint: `POST https://plan-api.go.altare.global/mcp`
(Streamable HTTP, Bearer PAT required; 401 without/with invalid token).
Local: stdio transport from `mcp_server/`.

## Tokens

Create in **Settings → Security → Access tokens**. The secret is shown
once; only its SHA-256 hash is stored. Scopes: read or read+write.
Expiry and revocation supported; last-used tracked. A read-only token
cannot write anywhere, MCP or API. PATs can never create/revoke
tokens, change passwords, or manage sessions — those 23 operations are
the only exclusions from full parity, so a leaked token cannot become
permanent account takeover.

Never send a PAT in chat. Store it in the client's secure vault.

## Tools

582 tools: 560 registry tools covering every module's CRUD and actions
plus 22 convenience tools (`get_today_summary`, `list_areas`, …).
Resources: `personalos://today`, `personalos://areas`. Prompt:
`today_brief`. Full matrix: [MCP-COVERAGE.md](MCP-COVERAGE.md).

Safety rails:

- 52 delete tools require `confirm=true`; without it they are rejected.
- Every write/delete is audit-logged (`list_mcp_audit_logs`).
- Rate limit 120/min per token.
- Owner isolation: a token only ever sees its owner's data.

## Client notes

- Send a browser-like `User-Agent`; Cloudflare blocks
  `Python-urllib` with 403 error 1010.
- Stored credentials can only be used over HTTPS — the plain-HTTP raw
  Altare address cannot work with vault-backed clients.
- Server-side requirements (threaded token validation, lifespan,
  host allowlist) are documented in ARCHITECTURE.md and DEPLOYMENT.md.
