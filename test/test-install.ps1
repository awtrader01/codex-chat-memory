# Checks install.ps1 in a throw-away CODEX_HOME: install twice gives one block, uninstall restores
# the user's text, CRLF files work, and a broken marker pair stops the installer without changes.
$ErrorActionPreference = "Stop"
$root = Split-Path $PSScriptRoot -Parent
$dir = Join-Path ([IO.Path]::GetTempPath()) ("codex-cm-test-" + [guid]::NewGuid())
New-Item -ItemType Directory $dir | Out-Null
$prevCodexHome = $env:CODEX_HOME
$env:CODEX_HOME = $dir
$f = Join-Path $dir "AGENTS.md"
$start = "<!-- codex-chat-memory:start -->"
$end = "<!-- codex-chat-memory:end -->"
$utf8 = New-Object System.Text.UTF8Encoding($false)
function Fail($m) { throw "FAIL: $m" }
function Count($t, $s) { [regex]::Matches($t, [regex]::Escape($s)).Count }
try {
  [IO.File]::WriteAllText($f, "# My rules`n`nkeep this line`n", $utf8)
  & (Join-Path $root "install.ps1") | Out-Null
  & (Join-Path $root "install.ps1") -Lang ru | Out-Null
  $t = [IO.File]::ReadAllText($f, $utf8)
  if ((Count $t $start) -ne 1) { Fail "two installs must leave one block" }
  if ($t -notmatch "keep this line") { Fail "user text lost on install" }
  if ($t -notmatch "Запомнить") { Fail "ru rules not installed" }
  if (-not (Test-Path (Join-Path $dir "skills\remember\SKILL.md"))) { Fail "remember skill not copied" }
  if (-not (Test-Path (Join-Path $dir "skills\remember\agents\openai.yaml"))) { Fail "remember openai.yaml not copied" }
  if (-not (Test-Path (Join-Path $dir "skills\recall\SKILL.md"))) { Fail "recall skill not copied" }
  if (-not (Test-Path (Join-Path $dir "skills\recall\agents\openai.yaml"))) { Fail "recall openai.yaml not copied" }

  & (Join-Path $root "install.ps1") -Uninstall | Out-Null
  $t = [IO.File]::ReadAllText($f, $utf8)
  if ($t -ne "# My rules`n`nkeep this line`n") { Fail "uninstall must restore the user's text" }
  if (Test-Path (Join-Path $dir "skills\remember")) { Fail "remember skill not removed" }
  if (Test-Path (Join-Path $dir "skills\recall")) { Fail "recall skill not removed" }

  [IO.File]::WriteAllText($f, "# CRLF rules`r`n$start`r`nold`r`n$end`r`ntail line`r`n", $utf8)
  & (Join-Path $root "install.ps1") | Out-Null
  $t = [IO.File]::ReadAllText($f, $utf8)
  if ((Count $t $start) -ne 1) { Fail "CRLF block must be replaced, not duplicated" }
  if ($t -notmatch "tail line") { Fail "CRLF text after the block lost" }
  if ($t -match "(?m)^old\r?$") { Fail "old CRLF block content kept" }

  $broken = "before`n$start`nafter the broken marker`n"
  [IO.File]::WriteAllText($f, $broken, $utf8)
  $stopped = $false
  try { & (Join-Path $root "install.ps1") | Out-Null } catch { $stopped = $true }
  if (-not $stopped) { Fail "a start marker without an end must stop the installer" }
  if ([IO.File]::ReadAllText($f, $utf8) -ne $broken) { Fail "a broken file must stay unchanged" }
  Write-Host "install.ps1: all checks passed"
} finally {
  Remove-Item -Recurse -Force $dir
  if ($null -eq $prevCodexHome) { Remove-Item Env:CODEX_HOME -ErrorAction SilentlyContinue }
  else { $env:CODEX_HOME = $prevCodexHome }
}
