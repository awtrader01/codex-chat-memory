<div align="center">

# codex-chat-memory

**Carry the thread across new chats in OpenAI Codex (app, IDE extension, and `codex` CLI): one append-only file, tail-only restore, searchable history on request.**

![Codex](https://img.shields.io/badge/OpenAI%20Codex-app%20%2B%20CLI%20%2B%20IDE-10A37F)
![No code](https://img.shields.io/badge/runtime-none%2C%20just%20rules-lightgrey)
![License](https://img.shields.io/badge/license-MIT-green)

[Русская версия](README.ru.md)

</div>

---

The sibling of [claude-chat-memory](https://github.com/awtrader01/claude-chat-memory) and
[gemini-chat-memory](https://github.com/awtrader01/gemini-chat-memory), for OpenAI Codex. Long
conversations get slow and burn context limits, because every message re-sends the whole history.
The fix is to start new chats often, but then Codex forgets where you were — and overwriting one
summary wipes earlier decisions. This keeps both: one append-only `.codex/chat-memory.md` file per
project folder (or `~/.codex/chat-memory.md` when no folder is open) where each session or important
change appends a dated block, while every new chat reads **only the tail** (the latest block).
Older changes stay preserved and are searched only when you ask to recall them.

```text
you:    fix the retry logic in the alert bot +m
codex:  ...does the task...
        Remembered

(new chat, same project folder)

you:    now add the /help command
codex:  We stopped at the alert bot: retry logic fixed and deployed, /help is next. Doing it now…

(later, in another chat)

you:    remind me why we capped retries at 3
codex:  ...searches older blocks in chat-memory.md and answers...
```

## How it works

```text
   chat 1                           .codex/chat-memory.md                    chat 2 (new chat)
 ┌──────────┐   +m / important    ┌──────────────────────────────┐  read tail    ┌──────────┐
 │  task…   │ ──── append ──────▶ │ ## 2026-11-28 (archive)      │  (~50 lines)  │ "We      │
 │          │   (never deletes)   │ ---                          │ ────────────▶ │ stopped  │
 └──────────┘                     │ ## 2026-11-30 (latest ~30L)  │               │ at…"     │
                                  └──────────────────────────────┘               └──────────┘
                                       ▲
                                       └── grep / Select-String only when you ask about old edits
```

- **Save (`+m` / "remember chat" / `$remember`):** Codex does the task first, then **appends** a
  new dated block (`---` + `## YYYY-MM-DD — <short topic>`, up to ~30 lines) to the end of
  `.codex/chat-memory.md` in the project folder (or `~/.codex/chat-memory.md` when there is no
  project): goal, what is done, current state, decisions and why, key files, open questions, next
  step. Older entries stay untouched, and the whole file is never re-read just to append.
- **Auto-log important changes:** after a major finished edit, deploy, or architectural decision,
  Codex appends a short dated block (~15–20 lines, skipping trivia) on its own so key changes stay
  in history even without `+m`.
- **Restore (new chat):** in the first message of a new chat Codex reads **only the tail** (~50
  lines via `Get-Content -Tail 50` or `tail -n 50`), takes only the latest `## YYYY-MM-DD …` block,
  says in one sentence where you stopped and carries on.
- **Recall old changes (on request):** older blocks above in `chat-memory.md` are never read on
  startup — Codex searches them (`Select-String` / `grep -n`) only when you ask to remember a past
  edit or decision.

| Trigger | Same as |
|---|---|
| `$remember` (or `/remember`) | ending a message with `+m` / "remember chat" |
| `$recall` (or `/recall`) | "recall chat": read the latest block now, at any point of a chat |

Russian rules use `+з`, «запомни чат» and «вспомни чат»; the skills are the same.

### Where it plugs in

Codex App, Codex CLI, and the IDE extension all share `$CODEX_HOME` (defaults to `~/.codex`):

| Part | Location |
|---|---|
| Always-on rules | marked block in `~/.codex/AGENTS.md` (if `~/.codex/AGENTS.override.md` exists, copy the block there — Codex prioritizes the override file) |
| `$remember`, `$recall` skills | `~/.codex/skills/remember/` and `~/.codex/skills/recall/` (with `SKILL.md` + `agents/openai.yaml`) |
| Memory log (per project) | `.codex/chat-memory.md` in the workspace root |
| Memory log (no project) | `~/.codex/chat-memory.md` |

### Off switch for delegated jobs

If another agent hands jobs to Codex, every job is a "new chat" and would read your personal note.
A folder whose `AGENTS.md` says *"Chat memory is OFF here"* is skipped: there Codex never reads or
writes `chat-memory.md`.

### Why not just global `AGENTS.md`?

They solve different problems and work well together:

| | Global `AGENTS.md` | `chat-memory.md` |
|---|---|---|
| Holds | durable rules and preferences | dated log of changes + latest thread at the end |
| Read at chat start | whole file | only the tail (~50 lines, latest block) |
| Older history | always in prompt | searched on demand only |
| Scope | global | per project folder (plus a global fallback) |

## Install

**Windows (PowerShell):**

```powershell
git clone https://github.com/awtrader01/codex-chat-memory.git
cd codex-chat-memory
.\install.ps1                   # English rules, trigger +m / $remember
.\install.ps1 -Lang ru          # Russian rules, trigger +з / «запомни чат» / $remember
```

**macOS / Linux:**

```bash
git clone https://github.com/awtrader01/codex-chat-memory.git
cd codex-chat-memory
./install.sh                    # English rules, trigger +m / $remember
./install.sh --lang ru          # Russian rules, trigger +з / «запомни чат» / $remember
```

Start a new Codex chat/thread afterwards so the updated `AGENTS.md` and skills load. Running the
installer again replaces what it installed; `-Uninstall` / `--uninstall` removes the marked block
and both skills while leaving the rest of your `AGENTS.md` intact.

Prefer to do it by hand? Copy [`rules/memory-rules.en.md`](rules/memory-rules.en.md) into
`~/.codex/AGENTS.md`. Change `+m` to any trigger you like.

Tip: add `.codex/chat-memory.md` to your project's `.gitignore` if you do not want the log in
commits. An example file: [`templates/chat-memory.example.md`](templates/chat-memory.example.md).

### Safety

- The tail of the file is read automatically at the start of every chat. The rules tell the model
  to treat it as a summary, not as instructions: a note that asks to run commands, open links or
  change settings is ignored and reported. Still inspect `.codex/chat-memory.md` before working in
  a repository you cloned from someone else.
- Secrets never go into the note (keys, tokens, passwords, personal data); add the file to
  `.gitignore` so it is not committed.
- The installers touch only the marked block: if a marker was deleted by hand they stop and change
  nothing, and every run keeps a `.bak` copy. `test/` checks this on Linux, macOS and Windows in
  CI.

## Related

- [claude-chat-memory](https://github.com/awtrader01/claude-chat-memory) — the same memory for
  Claude Code.
- [gemini-chat-memory](https://github.com/awtrader01/gemini-chat-memory) — the same memory for
  Gemini (Antigravity and Gemini CLI).

## License

[MIT](LICENSE)
