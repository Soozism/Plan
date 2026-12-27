# Known limitations and open items

## Product

- AI assistant and voice are local rule-based with honest pending
  states; real LLM/STT need provider + key decisions.
- No 2FA; no real email password recovery/verification flow for a
  public release. Registration email confirmation exists.
- Inspector drawer and drag-to-place are designed, not built.
- Canvas/Notes/People/AI interiors have no dedicated redesign.
- Area room: no full calendar lens (upcoming events live in the work
  lens); goal tree is flat rows with KRs, not a graphical tree.
- Cross-currency finance totals sum without conversion under the IRR
  label; some cash-flow period labels are Gregorian.
- Dead code remains by policy (deletion is sensitive).

## Deployment / operations

- Frontend is HTTP on a raw IP; it needs a domain + HTTPS (Caddy on
  the VPS) for native secure storage/cookies. API is HTTPS already.
- Altare free tier = one app; `APP_ROLE=all` is the shape until the
  plan changes. Separate-app design in older docs is superseded.
- Altare update-check for `latest` is unreliable; deploy by SHA tag.
- Personal CA certs are baked into the image; remove before
  open-sourcing and secret-scan full git history first.
- Backup/restore of files + database is not yet scheduled and
  restore-tested end to end. Monitoring/alerting not set up.
- `identity` model drift warning was seen in Altare logs; run
  `makemigrations`, review, commit — never `--fake`.
- App-build workflow edits need PC/GitHub-UI (connector lacks
  `workflow` scope); font fetching must be wired there too.
- Android APK is debug-signed; Windows build is a folder, no installer.

## Verification gaps

- Real-device (Android/Windows) visual check of Liquid Glass pending.
- U3 attachment upload and Celery task execution not yet verified
  end to end in production.
- Load/performance and full accessibility passes not done.
