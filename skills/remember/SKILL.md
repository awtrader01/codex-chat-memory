---
name: remember
description: >-
  Append where we stopped (or an important finished change) to the chat memory file. Use when the
  user invokes $remember or /remember, ends a message with "+m" or "+з", says "remember chat" /
  «запомни чат», or after a significant finished edit/deploy/decision.
---

# remember

1. If the message also contains a task, do the task first.
2. **Append** a new dated entry to the end of `.codex/chat-memory.md` in the workspace root, or
   `~/.codex/chat-memory.md` when there is no workspace. Create the `.codex` folder and file if
   needed. Never overwrite or delete earlier entries, and do not read the whole file just to append.
3. Start the new entry with `---` and a heading `## YYYY-MM-DD — <short topic>`. Keep it to ~30
   lines (or ~15–20 lines for an automatic entry after an important change), in the user's language,
   with: goal, what is done, current state, decisions and why, key files, open questions, next step.
   Never write secrets (keys, tokens, passwords) or personal data into it.
4. Skip if the folder's `AGENTS.md` says chat memory is off.
5. When invoked explicitly by the user (`$remember`, `/remember`, `+m`/`+з`, "remember chat" /
   «запомни чат»), reply with one line: "Remembered" (in Russian: «Запомнил»).
