# Chat memory

---
## 2026-11-28 — Retry logic in the price alert bot
- **Goal:** Stop missing exchange alerts during short 429 bursts.
- **Done:** Added exponential backoff (2s → 4s → 8s) and deduplication by `(symbol, side)` in `bot.py`.
- **Current state:** Deployed to the server; runs clean for 6 hours.
- **Decisions and why:** Kept retry cap at 3 attempts so stale prices are dropped instead of alerting late.
- **Key files:** `bot.py` (`fetch_ticker`, `send_alert`).

---
## 2026-11-30 — /help command and symbol validation
- **Goal:** Add `/help` to the price alert bot and reject unknown tickers in `/add`.
- **Done:**
  - `/help` and `/start` reply with the command list; unknown commands show "not understood" + help.
  - `setMyCommands` on start, scoped to the owner's DM only.
  - `/add` checks the ticker against live exchange symbols; unknown ones are rejected.
  - Selftest passes locally and on the server; deployed, backup kept as `bot.py.bak_20261130`.
- **Current state:** Running on the server. Live `/help` from the owner not checked yet.
- **Decisions and why:** Menu scoped to the owner because other bots share this token and must not see it.
- **Key files:** `bot.py` (`COMMANDS`, `HELP_TEXT`, `handle_update`), `bot_config.json` on the server.
- **Open questions:** Exchange returns 429 at peak hours (another service on the same IP); poll interval 15 s.
- **Next step:** Ask the owner to send `/help` and confirm the menu.
