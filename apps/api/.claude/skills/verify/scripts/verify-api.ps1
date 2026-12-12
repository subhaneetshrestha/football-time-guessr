<#
.SYNOPSIS
  Launch, check, and tear down an isolated API instance for verification.
.DESCRIPTION
  launch  builds cmd/api into .verify/runs/<RunId>/, starts it on 127.0.0.1 at a free port,
          and waits until GET /healthz answers {"status":"ok"}.
  doctor  read-only: process alive, port owned by our PID, /healthz ok, binary not stale.
  stop    kills only the PID this run started, copies logs into the evidence dir,
          deletes the run dir. Evidence in .verify/evidence/<RunId>/ is kept.
.EXAMPLE
  pwsh -NoProfile -File apps/api/.claude/skills/verify/scripts/verify-api.ps1 launch -RunId health
#>
param(
  [Parameter(Mandatory, Position = 0)][ValidateSet('launch', 'doctor', 'stop')][string]$Action,
  [ValidatePattern('^[A-Za-z0-9_-]+$')][string]$RunId = 'default'
)
$ErrorActionPreference = 'Stop'

$AppDir = (Resolve-Path (Join-Path $PSScriptRoot '../../../..')).Path
$RunDir = Join-Path $AppDir ".verify/runs/$RunId"
$EvidenceDir = Join-Path $AppDir ".verify/evidence/$RunId"
$StateFile = Join-Path $RunDir 'state.json'

function Get-FreePort {
  $listener = [System.Net.Sockets.TcpListener]::new([System.Net.IPAddress]::Loopback, 0)
  $listener.Start()
  try { $listener.LocalEndpoint.Port } finally { $listener.Stop() }
}

function Read-State {
  if (-not (Test-Path $StateFile)) { throw "No run '$RunId' in $RunDir. Run 'launch' first." }
  Get-Content $StateFile -Raw | ConvertFrom-Json
}

# Start via ShellExecute so the child inherits none of this script's handles. A child that
# inherits the caller's stdout pipe keeps `launch | ...` blocked until the child exits.
function Start-Detached([string]$CommandLine, [string]$WorkingDirectory) {
  $psi = [System.Diagnostics.ProcessStartInfo]::new($env:ComSpec, "/d /s /c `"$CommandLine`"")
  $psi.UseShellExecute = $true
  $psi.WindowStyle = 'Hidden'
  $psi.WorkingDirectory = $WorkingDirectory
  [System.Diagnostics.Process]::Start($psi)
}

# The root is the cmd.exe wrapper; it only counts as ours if its start time matches launch.
function Test-OwnRoot($state) {
  $p = Get-Process -Id $state.pid -ErrorAction SilentlyContinue
  [bool]($p -and $p.StartTime.Ticks -eq [long]$state.startTicks)
}

function Get-ProcessTree($rootId) {
  $all = Get-CimInstance Win32_Process -Property ProcessId, ParentProcessId
  $ids = [System.Collections.Generic.List[int]]::new()
  $ids.Add($rootId)
  for ($i = 0; $i -lt $ids.Count; $i++) {
    foreach ($child in $all | Where-Object ParentProcessId -eq $ids[$i]) {
      if (-not $ids.Contains([int]$child.ProcessId)) { $ids.Add([int]$child.ProcessId) }
    }
  }
  $ids
}

function Test-Healthz($url) {
  try { (Invoke-RestMethod "$url/healthz" -TimeoutSec 2).status -eq 'ok' } catch { $false }
}

switch ($Action) {
  'launch' {
    if (Test-Path $StateFile) { throw "Run '$RunId' already exists. Run 'stop -RunId $RunId' or pick another -RunId." }
    New-Item -ItemType Directory -Force $RunDir, $EvidenceDir | Out-Null

    $exe = Join-Path $RunDir 'api.exe'
    Push-Location $AppDir
    try { go build -o $exe ./cmd/api; if ($LASTEXITCODE) { throw 'go build failed' } } finally { Pop-Location }

    $port = Get-FreePort
    $url = "http://127.0.0.1:$port"
    $proc = Start-Detached -WorkingDirectory $RunDir `
      "set `"HOST=127.0.0.1`" && set `"PORT=$port`" && `"$exe`" > stdout.log 2> stderr.log"

    [ordered]@{
      runId      = $RunId
      pid        = $proc.Id
      startTicks = $proc.StartTime.Ticks
      exe        = $exe
      port      = $port
      url       = $url
      commit    = (git -C $AppDir rev-parse --short HEAD)
      startedAt = (Get-Date -Format o)
    } | ConvertTo-Json | Set-Content $StateFile

    $deadline = (Get-Date).AddSeconds(20)
    while (-not (Test-Healthz $url)) {
      if ($proc.HasExited) { throw "API exited during startup. See $RunDir/stderr.log, then run 'stop -RunId $RunId'." }
      if ((Get-Date) -gt $deadline) { throw "API not healthy after 20s. See $RunDir/stderr.log, then run 'stop -RunId $RunId'." }
      Start-Sleep -Milliseconds 200
    }
    "READY $url pid=$($proc.Id)"
    "EVIDENCE $EvidenceDir"
  }

  'doctor' {
    $s = Read-State
    $failed = $false
    function Report($ok, $msg) { if ($ok) { "OK   $msg" } else { "FAIL $msg"; $script:failed = $true } }

    Report (Test-OwnRoot $s) "process tree rooted at pid=$($s.pid) is the one this run started"

    $owner = Get-NetTCPConnection -LocalPort $s.port -State Listen -ErrorAction SilentlyContinue |
      Select-Object -ExpandProperty OwningProcess -Unique
    $ownerPaths = $owner | ForEach-Object { (Get-Process -Id $_ -ErrorAction SilentlyContinue).Path }
    Report (($owner | Where-Object { (Get-ProcessTree $s.pid) -contains $_ }) -and ($ownerPaths -contains $s.exe)) `
      "port $($s.port) is listened on by this run's $($s.exe) (owners: $($owner -join ','))"

    Report (Test-Healthz $s.url) "GET $($s.url)/healthz returns status ok"

    $built = (Get-Item $s.exe -ErrorAction SilentlyContinue).LastWriteTime
    $newest = Get-ChildItem $AppDir -Recurse -File -Include *.go, go.mod, go.sum |
      Where-Object FullName -notmatch '[\\/]\.verify[\\/]' |
      Sort-Object LastWriteTime | Select-Object -Last 1
    Report ($built -and $newest.LastWriteTime -le $built) "binary is newer than every Go source (newest: $($newest.Name))"

    "INFO url=$($s.url) commit=$($s.commit) started=$($s.startedAt)"
    if ($failed) { exit 1 }
  }

  'stop' {
    if (-not (Test-Path $StateFile)) { "No run '$RunId'; nothing to stop."; return }
    $s = Read-State
    if (Test-OwnRoot $s) {
      $tree = Get-ProcessTree $s.pid
      taskkill /PID $s.pid /T /F *> $null
      foreach ($id in $tree) { Wait-Process -Id $id -Timeout 10 -ErrorAction SilentlyContinue }
    }
    New-Item -ItemType Directory -Force $EvidenceDir | Out-Null
    Copy-Item (Join-Path $RunDir '*.log') $EvidenceDir -Force
    for ($i = 0; $i -lt 20; $i++) {
      try { Remove-Item $RunDir -Recurse -Force -ErrorAction Stop; break } catch { Start-Sleep -Milliseconds 500 }
    }
    if (Test-Path $RunDir) { "WARN could not fully remove $RunDir" }
    "STOPPED $RunId. Evidence kept in $EvidenceDir"
  }
}
