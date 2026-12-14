# Installs the "memory between chats" rules into your global OpenAI Codex instructions
# (~/.codex/AGENTS.md) and installs the $remember / $recall skills into ~/.codex/skills/.
# Safe to run again: the block between the markers is replaced, not duplicated.
#
#   .\install.ps1              # English rules (trigger: +m / "remember chat" / $remember)
#   .\install.ps1 -Lang ru     # Russian rules (trigger: +з / «запомни чат» / $remember)
#   .\install.ps1 -Uninstall   # remove the block and skills
param(
  [ValidateSet("en", "ru")] [string]$Lang = "en",
  [switch]$Uninstall
)
$ErrorActionPreference = "Stop"

$start = "<!-- codex-chat-memory:start -->"
$end = "<!-- codex-chat-memory:end -->"
# Codex reads its config from CODEX_HOME when set, else from ~/.codex
$dir = if ($env:CODEX_HOME) { $env:CODEX_HOME } else { Join-Path $HOME ".codex" }
$target = Join-Path $dir "AGENTS.md"
$override = Join-Path $dir "AGENTS.override.md"
$utf8 = New-Object System.Text.UTF8Encoding($false)

New-Item -ItemType Directory -Force $dir | Out-Null
$text = ""
if (Test-Path $target) {
  $text = [IO.File]::ReadAllText($target, $utf8)
  # a start marker without its end marker (an edited file): stop, so nothing is lost or duplicated
  $ns = [regex]::Matches($text, [regex]::Escape($start)).Count
  $ne = [regex]::Matches($text, [regex]::Escape($end)).Count
  if ($ns -ne $ne -or $ns -gt 1) { throw "The markers $start / $end in $target do not pair up; fix the file by hand, nothing was changed." }
  Copy-Item $target "$target.bak" -Force
}

# drop an earlier copy of the block, if any
$pattern = "(?s)\r?\n?" + [regex]::Escape($start) + ".*?" + [regex]::Escape($end) + "\r?\n?"
$text = [regex]::Replace($text, $pattern, "`n").TrimEnd()

if (-not $Uninstall) {
  $rules = [IO.File]::ReadAllText((Join-Path $PSScriptRoot "rules\memory-rules.$Lang.md"), $utf8).Trim()
  if ($text) { $text += "`n`n" }
  $text += "$start`n$rules`n$end"
}
# write a temp file next to the target and swap it in, so a crash never leaves a half-written AGENTS.md
$tmp = "$target.tmp"
$out = if ($text) { $text + "`n" } else { "" }
[IO.File]::WriteAllText($tmp, $out, $utf8)
Move-Item -Force $tmp $target

# skills $remember and $recall
$skillsDir = Join-Path $dir "skills"
if (-not $Uninstall) { New-Item -ItemType Directory -Force $skillsDir | Out-Null }
foreach ($s in "remember", "recall") {
  $dst = Join-Path $skillsDir $s
  if (Test-Path $dst) { Remove-Item -Recurse -Force $dst }
  if (-not $Uninstall) {
    Copy-Item -Recurse -Force (Join-Path $PSScriptRoot "skills\$s") $dst
  }
}

if (-not $Uninstall -and (Test-Path $override) -and ((Get-Item $override).Length -gt 0)) {
  Write-Warning "Found non-empty $override. Codex prioritizes AGENTS.override.md over AGENTS.md in $dir; copy the block there if you want it active."
}

if ($Uninstall) {
  Write-Host "Removed the memory block from $target and the remember, recall skills"
} else {
  Write-Host "Installed ($Lang) into $target and $skillsDir (start a new Codex thread to load it)"
}
