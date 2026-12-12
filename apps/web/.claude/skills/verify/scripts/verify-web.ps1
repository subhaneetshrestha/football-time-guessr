<#
.SYNOPSIS
  Launch, check, and tear down an isolated web app + headless Edge pair for verification.
.DESCRIPTION
  launch  starts `ng serve` on 127.0.0.1 at a free port and a headless Edge with its own
          throwaway profile and CDP port, then waits until both answer.
  doctor  read-only: both process trees alive and owning their ports, the page serves
          <app-root>, the last dev build succeeded, CDP answers.
  stop    kills only the two process trees this run started, copies logs into the evidence
          dir, deletes the run dir. Evidence in .verify/evidence/<RunId>/ is kept.
.EXAMPLE
  pwsh -NoProfile -File apps/web/.claude/skills/verify/scripts/verify-web.ps1 launch -RunId landing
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
$EdgeExe = @(
  "${env:ProgramFiles(x86)}\Microsoft\Edge\Application\msedge.exe",
  "$env:ProgramFiles\Microsoft\Edge\Application\msedge.exe"
) | Where-Object { Test-Path $_ } | Select-Object -First 1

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
# The returned process is a hidden cmd.exe wrapper that writes the logs; the real server is its child.
function Start-Detached([string]$CommandLine, [string]$WorkingDirectory) {
  $psi = [System.Diagnostics.ProcessStartInfo]::new($env:ComSpec, "/d /s /c `"$CommandLine`"")
  $psi.UseShellExecute = $true
  $psi.WindowStyle = 'Hidden'
  $psi.WorkingDirectory = $WorkingDirectory
  [System.Diagnostics.Process]::Start($psi)
}

# A PID only counts as ours if its start time matches the one recorded at launch.
function Test-OwnProcess($id, $startTicks) {
  $p = Get-Process -Id $id -ErrorAction SilentlyContinue
  [bool]($p -and $p.StartTime.Ticks -eq [long]$startTicks)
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

function Get-PortOwners($port) {
  Get-NetTCPConnection -LocalPort $port -State Listen -ErrorAction SilentlyContinue |
    Select-Object -ExpandProperty OwningProcess -Unique
}

function Test-AppServed($url) {
  try {
    $r = Invoke-WebRequest $url -TimeoutSec 5
    $r.StatusCode -eq 200 -and $r.Content -match '<app-root'
  } catch { $false }
}

function Test-Cdp($port) {
  try { [bool](Invoke-RestMethod "http://127.0.0.1:$port/json/version" -TimeoutSec 2).Browser } catch { $false }
}

function Get-LastBuildResult($log) {
  if (-not (Test-Path $log)) { return $null }
  $m = Select-String -Path $log -Pattern 'Application bundle generation (complete|failed)' | Select-Object -Last 1
  if ($m) { $m.Matches[0].Groups[1].Value }
}

function Stop-OwnTree($id, $startTicks) {
  if (Test-OwnProcess $id $startTicks) { taskkill /PID $id /T /F *> $null }
}

switch ($Action) {
  'launch' {
    if (Test-Path $StateFile) { throw "Run '$RunId' already exists. Run 'stop -RunId $RunId' or pick another -RunId." }
    if (-not (Test-Path (Join-Path $AppDir 'node_modules/@angular/cli/bin/ng.js'))) { throw "Dependencies missing. Run 'pnpm install' in $AppDir." }
    if (-not $EdgeExe) { throw 'Microsoft Edge not found.' }
    New-Item -ItemType Directory -Force $RunDir, $EvidenceDir | Out-Null

    $ngPort = Get-FreePort
    $cdpPort = Get-FreePort
    $baseUrl = "http://127.0.0.1:$ngPort/"
    $profileDir = Join-Path $RunDir 'edge-profile'

    $node = (Get-Command node).Source
    $ng = Start-Detached -WorkingDirectory $AppDir (
      "set `"NG_CLI_ANALYTICS=false`" && set `"NO_COLOR=1`" && " +
      "`"$node`" node_modules/@angular/cli/bin/ng.js serve --host 127.0.0.1 --port $ngPort " +
      "> `"$RunDir\ng-serve.log`" 2> `"$RunDir\ng-serve.err.log`"")

    $edge = Start-Detached -WorkingDirectory $RunDir (
      "`"$EdgeExe`" --headless=new --remote-debugging-port=$cdpPort `"--user-data-dir=$profileDir`" " +
      "--no-first-run --no-default-browser-check --disable-extensions --disable-sync " +
      "--window-size=1280,800 about:blank > edge.log 2> edge.err.log")

    [ordered]@{
      runId      = $RunId
      ngPid      = $ng.Id
      ngStart    = $ng.StartTime.Ticks
      edgePid    = $edge.Id
      edgeStart  = $edge.StartTime.Ticks
      ngPort     = $ngPort
      cdpPort    = $cdpPort
      baseUrl    = $baseUrl
      profileDir = $profileDir
      commit     = (git -C $AppDir rev-parse --short HEAD)
      startedAt  = (Get-Date -Format o)
    } | ConvertTo-Json | Set-Content $StateFile

    $deadline = (Get-Date).AddSeconds(90)
    while (-not ((Test-AppServed $baseUrl) -and (Test-Cdp $cdpPort))) {
      if ($ng.HasExited) { throw "ng serve exited during startup. See $RunDir/ng-serve*.log, then run 'stop -RunId $RunId'." }
      if ($edge.HasExited) { throw "Edge exited during startup. See $RunDir/edge*.log, then run 'stop -RunId $RunId'." }
      if ((Get-Date) -gt $deadline) { throw "Not ready after 90s. See $RunDir/*.log, then run 'stop -RunId $RunId'." }
      Start-Sleep -Milliseconds 500
    }
    if ((Get-LastBuildResult (Join-Path $RunDir 'ng-serve.log')) -eq 'failed') {
      throw "Dev build failed. See $RunDir/ng-serve.log, then run 'stop -RunId $RunId'."
    }
    "READY $baseUrl ngPid=$($ng.Id) edgePid=$($edge.Id) cdpPort=$cdpPort"
    "EVIDENCE $EvidenceDir"
  }

  'doctor' {
    $s = Read-State
    $failed = $false
    function Report($ok, $msg) { if ($ok) { "OK   $msg" } else { "FAIL $msg"; $script:failed = $true } }

    Report (Test-OwnProcess $s.ngPid $s.ngStart) "ng serve pid=$($s.ngPid) is the one this run started"
    $ngOwners = Get-PortOwners $s.ngPort
    Report ([bool]($ngOwners | Where-Object { (Get-ProcessTree $s.ngPid) -contains $_ })) "port $($s.ngPort) is owned by the ng serve tree (owners: $($ngOwners -join ','))"
    Report (Test-AppServed $s.baseUrl) "GET $($s.baseUrl) returns 200 with <app-root>"
    $build = Get-LastBuildResult (Join-Path $RunDir 'ng-serve.log')
    Report ($build -eq 'complete') "last dev build: $(if ($build) { $build } else { 'none logged' })"

    Report (Test-OwnProcess $s.edgePid $s.edgeStart) "Edge pid=$($s.edgePid) is the one this run started"
    $cdpOwners = Get-PortOwners $s.cdpPort
    Report ([bool]($cdpOwners | Where-Object { (Get-ProcessTree $s.edgePid) -contains $_ })) "CDP port $($s.cdpPort) is owned by the Edge tree (owners: $($cdpOwners -join ','))"
    Report (Test-Cdp $s.cdpPort) "CDP /json/version answers"

    "INFO baseUrl=$($s.baseUrl) cdpPort=$($s.cdpPort) commit=$($s.commit) started=$($s.startedAt)"
    if ($failed) { exit 1 }
  }

  'stop' {
    if (-not (Test-Path $StateFile)) { "No run '$RunId'; nothing to stop."; return }
    $s = Read-State
    Stop-OwnTree $s.edgePid $s.edgeStart
    Stop-OwnTree $s.ngPid $s.ngStart
    New-Item -ItemType Directory -Force $EvidenceDir | Out-Null
    Copy-Item (Join-Path $RunDir '*.log') $EvidenceDir -Force
    # Edge can hold profile files for a moment after exit.
    for ($i = 0; $i -lt 10; $i++) {
      try { Remove-Item $RunDir -Recurse -Force -ErrorAction Stop; break } catch { Start-Sleep -Milliseconds 500 }
    }
    if (Test-Path $RunDir) { "WARN could not fully remove $RunDir" }
    "STOPPED $RunId. Evidence kept in $EvidenceDir"
  }
}
