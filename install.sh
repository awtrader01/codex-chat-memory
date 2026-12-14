#!/usr/bin/env bash
# Installs the "memory between chats" rules into your global OpenAI Codex instructions
# (~/.codex/AGENTS.md) and installs the $remember / $recall skills into ~/.codex/skills/.
# Safe to run again: the block between the markers is replaced, not duplicated.
#
#   ./install.sh                # English rules (trigger: +m / "remember chat" / $remember)
#   ./install.sh --lang ru      # Russian rules (trigger: +з / «запомни чат» / $remember)
#   ./install.sh ru             # shorthand for --lang ru
#   ./install.sh --uninstall    # remove the block and skills
set -euo pipefail

lang="en"
uninstall=0
while [ $# -gt 0 ]; do
  case "$1" in
    --lang)
      shift
      case "${1:-}" in
        en|ru) lang="$1" ;;
        *) echo "usage: $0 [--lang en|ru | en | ru | --uninstall]" >&2; exit 1 ;;
      esac
      ;;
    en|ru) lang="$1" ;;
    --uninstall) uninstall=1 ;;
    *) echo "usage: $0 [--lang en|ru | en | ru | --uninstall]" >&2; exit 1 ;;
  esac
  shift
done

here="$(cd "$(dirname "$0")" && pwd)"
start="<!-- codex-chat-memory:start -->"
end="<!-- codex-chat-memory:end -->"
# Codex reads its config from CODEX_HOME when set, else from ~/.codex
dir="${CODEX_HOME:-$HOME/.codex}"
target="$dir/AGENTS.md"
override="$dir/AGENTS.override.md"
mkdir -p "$dir"
touch "$target"

# A start marker without its end marker (an edited file) would make the block removal below eat
# everything after it: stop instead and let the user fix the file.
count() { tr -d '\r' < "$target" | grep -cxF "$1" || true; }
if [ "$(count "$start")" != "$(count "$end")" ] || [ "$(count "$start")" -gt 1 ]; then
  echo "error: the markers $start / $end in $target do not pair up; fix the file by hand, nothing was changed" >&2
  exit 1
fi
cp "$target" "$target.bak"

# drop an earlier copy of the block, if any, and trailing blank lines; the temp file sits next to the
# target, so the final mv is an atomic rename
tmp="$(mktemp "$dir/.AGENTS.md.XXXXXX")"
trap 'rm -f "$tmp"' EXIT
awk -v s="$start" -v e="$end" '
  { line = $0; sub(/\r$/, "", line) }
  line == s { skip = 1; next }
  line == e { skip = 0; next }
  !skip     { print }
' "$target" | sed -e :a -e '/^\n*$/{$d;N;ba' -e '}' > "$tmp"

if [ "$uninstall" -eq 0 ]; then
  [ -s "$tmp" ] && printf '\n' >> "$tmp"
  { echo "$start"; tr -d '\r' < "$here/rules/memory-rules.$lang.md"; echo "$end"; } >> "$tmp"
fi
mv "$tmp" "$target"

# skills $remember and $recall
if [ "$uninstall" -eq 0 ]; then
  mkdir -p "$dir/skills"
fi
for s in remember recall; do
  rm -rf "${dir:?}/skills/$s"
  if [ "$uninstall" -eq 0 ]; then
    cp -R "$here/skills/$s" "$dir/skills/$s"
  fi
done

if [ "$uninstall" -eq 0 ] && [ -s "$override" ]; then
  echo "warning: found non-empty $override. Codex prioritizes AGENTS.override.md over AGENTS.md in $dir; copy the block there if you want it active." >&2
fi

if [ "$uninstall" -eq 1 ]; then
  echo "Removed the memory block from $target and the remember, recall skills"
else
  echo "Installed ($lang) into $target and $dir/skills (start a new Codex thread to load it)"
fi
