# Personal OS MCP Server

اتصال Muse و دیگر کلاینت‌های MCP به Personal OS — خواندن و نوشتن حوزه‌ها،
پروژه‌ها، تسک‌ها، هدف‌ها، عادت‌ها، مالی (ریال)، آدم‌ها، یادداشت‌ها و تقویم.
برابری کامل با کاربر: هر کاری که انسان در اپ می‌تواند بکند این MCP هم می‌تواند، شامل حذف با `confirm=true`؛ فقط ساخت/لغو توکن، تغییر رمز، مدیریت سشن و ثبت‌نام/ورود مستثناست تا امنیت توکن شکست نخورد. ماتریس پوشش: `docs/MCP-COVERAGE.md`. SDK رسمی پایتون MCP نسخه `2.4.1` (پین‌شده در `pyproject.toml`).

Connect Muse and other MCP clients to Personal OS. Full human parity (582 tools), including deletes with confirm=true; only credential/security self-escalation is excluded. See docs/MCP-COVERAGE.md.
Official MCP Python SDK, pinned `mcp==2.4.1`.

## امنیت / Security

- احراز هویت با Personal Access Token: در Personal OS ← تنظیمات ← امنیت ←
  «توکن‌های دسترسی» بسازید؛ راز فقط یک بار نشان داده می‌شود، در دیتابیس فقط
  هش SHA-256 آن ذخیره می‌شود، scope خواندن/نوشتن، انقضا و لغو دارد.
- HTTP بدون توکن معتبر همیشه 401 است؛ توکن فقط‌خواندن نمی‌تواند بنویسد
  (هم در MCP و هم در بک‌اند). توکن نمی‌تواند توکن جدید بسازد یا رمز را عوض کند.
- Create a token in Settings → Security → Access tokens. Only its SHA-256
  hash is stored; scopes, expiry and revocation supported.

## ابزارها / Tools (582: 560 registry + 22 convenience)

`get_today_summary`, `list_areas`, `get_area_dashboard`, `list_projects`,
`get_project`, `list_tasks`, `create_task`, `complete_task`, `update_task`,
`list_goals`, `create_goal`, `list_habits`, `check_habit`,
`finance_summary`, `add_transaction` (Rial), `list_transactions`,
`list_people`, `list_events`, `create_event`, `create_note`, `search`,
`quick_capture` (مثل «۲۵۰هزار تومان قهوه خریدم») + همه ابزارهای رجیستری همه ماژول‌ها (CRUD و اکشن‌ها و حذف‌ها). هر نوشتن/حذف در audit log ثبت می‌شود (`list_mcp_audit_logs`).
Resources: `personalos://today`, `personalos://areas`. Prompt: `today_brief`.

## اجرای محلی (stdio)

```bash
cd mcp_server && pip install .
PERSONAL_OS_API_URL=http://127.0.0.1:8000 \
PERSONAL_OS_TOKEN=pos_pat_... \
python -m mcp_server
```

نمونه کانفیگ کلاینت (Claude Desktop / Cursor / …):

```json
{
  "mcpServers": {
    "personal-os": {
      "command": "python",
      "args": ["-m", "mcp_server"],
      "cwd": "C:/Users/soozism/Projects/self_projects/Plan",
      "env": {
        "PERSONAL_OS_API_URL": "http://127.0.0.1:8000",
        "PERSONAL_OS_TOKEN": "pos_pat_..."
      }
    }
  }
}
```

## اجرای HTTP (سرور / Muse)

```bash
PERSONAL_OS_API_URL=http://backend:8000 python -m mcp_server --http --host 0.0.0.0 --port 8765
# endpoint: POST /mcp   Authorization: Bearer pos_pat_...
# health:   GET  /healthz
```

در پروداکشن پشت Caddy روی `https://DOMAIN/mcp` قرار می‌گیرد؛
`docs/DEPLOY-PRODUCTION.md` را ببینید. `PERSONAL_OS_READ_ONLY=1` همه
ابزارهای نوشتن را غیرفعال می‌کند. Rate limit پیش‌فرض ۱۲۰ درخواست/دقیقه
برای هر توکن (`MCP_RATE_LIMIT`).
