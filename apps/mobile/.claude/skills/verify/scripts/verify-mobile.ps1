<#
.SYNOPSIS
  Launch, drive, and tear down the Flutter app on an isolated Android emulator for verification.
.DESCRIPTION
  launch      builds the debug APK, boots a private read-only instance of the AVD on a free
              console port, installs the APK, starts the app, waits until its UI is on screen.
  doctor      read-only: emulator is ours and booted, app installed and in the foreground,
              APK not older than the Dart/Android sources.
  dump        print the on-screen accessibility tree (text, content-desc, clickable, bounds);
              -Out saves the raw uiautomator XML.
  tap         tap the centre of the node whose text or content-desc equals -Label exactly.
  type        type -Text into the focused field.
  back        press the Android back button.
  screenshot  save a PNG of the screen to -Out.
  stop        saves logcat to evidence, shuts down only this run's emulator, deletes the run dir.
              Evidence in .verify/evidence/<RunId>/ is kept.
.EXAMPLE
  pwsh -NoProfile -File apps/mobile/.claude/skills/verify/scripts/verify-mobile.ps1 launch -RunId counter
#>
param(
  [Parameter(Mandatory, Position = 0)]
  [ValidateSet('launch', 'doctor', 'dump', 'tap', 'type', 'back', 'screenshot', 'stop')][string]$Action,
  [ValidatePattern('^[A-Za-z0-9_-]+$')][string]$RunId = 'default',
  [string]$Avd = 'atomic36',
  # Emulator renderer. 'swiftshader_indirect' renders in software; use it if a windowless boot
  # dies silently after "Windows Hypervisor Platform accelerator is operational".
  [ValidateSet('auto', 'host', 'swiftshader_indirect')][string]$Gpu = 'auto',
  [string]$Label,
  [string]$Text,
  [string]$Out,
  [switch]$SkipBuild
)
$ErrorActionPreference = 'Stop'

$AppDir = (Resolve-Path (Join-Path $PSScriptRoot '../../../..')).Path
$RunDir = Join-Path $AppDir ".verify/runs/$RunId"
$EvidenceDir = Join-Path $AppDir ".verify/evidence/$RunId"
$StateFile = Join-Path $RunDir 'state.json'
$Package = 'com.footballtimeguessr.football_time_guessr'
$Activity = "$Package/.MainActivity"
$Apk = Join-Path $AppDir 'build/app/outputs/flutter-apk/app-debug.apk'
$Sdk = if ($env:ANDROID_HOME) { $env:ANDROID_HOME } else { Join-Path $env:LOCALAPPDATA 'Android/Sdk' }
$Adb = Join-Path $Sdk 'platform-tools/adb.exe'
$Emulator = Join-Path $Sdk 'emulator/emulator.exe'
$Flutter = (Get-Command flutter -ErrorAction SilentlyContinue).Source
if (-not $Flutter) { $Flutter = Join-Path $env:USERPROFILE 'scoop/apps/flutter/current/bin/flutter.bat' }

function Read-State {
  if (-not (Test-Path $StateFile)) { throw "No run '$RunId' in $RunDir. Run 'launch' first." }
  Get-Content $StateFile -Raw | ConvertFrom-Json
}

# Start via ShellExecute so the child inherits none of this script's handles. A child that
# inherits the caller's stdout pipe keeps `launch | ...` blocked until the child exits.
# The returned process is a hidden cmd.exe wrapper that writes the logs; the emulator is its child.
function Start-Detached([string]$CommandLine, [string]$WorkingDirectory) {
  $psi = [System.Diagnostics.ProcessStartInfo]::new($env:ComSpec, "/d /s /c `"$CommandLine`"")
  $psi.UseShellExecute = $true
  $psi.WindowStyle = 'Hidden'
  $psi.WorkingDirectory = $WorkingDirectory
  [System.Diagnostics.Process]::Start($psi)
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

function Test-OwnProcess($id, $startTicks) {
  $p = Get-Process -Id $id -ErrorAction SilentlyContinue
  [bool]($p -and $p.StartTime.Ticks -eq [long]$startTicks)
}

# Plain function (no param block) so adb flags like -r and -W pass through untouched.
function Invoke-Adb {
  $Serial, $Rest = $args
  $output = & $Adb -s $Serial @Rest 2>&1
  if ($LASTEXITCODE) { throw "adb $($Rest -join ' ') failed: $output" }
  $output
}

function Get-FreeConsolePort {
  $taken = & $Adb devices | Select-String -Pattern 'emulator-(\d+)' | ForEach-Object { [int]$_.Matches[0].Groups[1].Value }
  foreach ($port in (5554..5680 | Where-Object { $_ % 2 -eq 0 })) {
    if ($taken -contains $port) { continue }
    $busy = Get-NetTCPConnection -LocalPort $port, ($port + 1) -State Listen -ErrorAction SilentlyContinue
    if (-not $busy) { return $port }
  }
  throw 'No free emulator console port in 5554-5680.'
}

function Get-UiNodes($serial) {
  $remote = '/sdcard/verify-ui.xml'
  $local = Join-Path $RunDir 'ui.xml'
  # Plain `uiautomator dump` reads only the active window's root, which a freshly started Flutter
  # app reports as null ("null root node returned by UiTestAutomationBridge") until its
  # semantics tree exists. `--windows` walks every window and sees the Flutter nodes at once.
  for ($i = 0; $i -lt 5; $i++) {
    & $Adb -s $serial shell rm -f $remote 2>$null
    $result = & $Adb -s $serial shell uiautomator dump --windows $remote 2>&1
    if ("$result" -match 'dumped to') { break }
    Start-Sleep -Seconds 1
  }
  if ("$result" -notmatch 'dumped to') { throw "uiautomator dump failed: $result" }
  Invoke-Adb $serial pull $remote $local | Out-Null
  $xml = [xml](Get-Content $local -Raw)
  foreach ($n in $xml.SelectNodes('//node')) {
    if ($n.bounds -notmatch '\[(\d+),(\d+)\]\[(\d+),(\d+)\]') { continue }
    [pscustomobject]@{
      Text      = $n.text
      Desc      = $n.'content-desc'
      Class     = $n.class
      Package   = $n.package
      Clickable = $n.clickable -eq 'true'
      X         = [int](([int]$Matches[1] + [int]$Matches[3]) / 2)
      Y         = [int](([int]$Matches[2] + [int]$Matches[4]) / 2)
      Bounds    = $n.bounds
      RawFile   = $local
    }
  }
}

function Test-AppForeground($serial) {
  $top = & $Adb -s $serial shell dumpsys activity activities 2>$null | Select-String 'topResumedActivity|mResumedActivity' | Select-Object -First 1
  [bool]($top -and $top.Line -match [regex]::Escape($Package))
}

function Test-AppUiVisible($serial) {
  try {
    $visible = [bool](Get-UiNodes $serial | Where-Object { $_.Package -eq $Package -and ($_.Text -or $_.Desc) })
    if (-not $visible) { $script:LastUiError = "no labelled $Package nodes in the dump" }
    $visible
  } catch { $script:LastUiError = $_.Exception.Message; $false }
}

function Get-NewestSource {
  Get-ChildItem (Join-Path $AppDir 'lib'), (Join-Path $AppDir 'android'), (Join-Path $AppDir 'pubspec.yaml') -Recurse -File -ErrorAction SilentlyContinue |
    Where-Object FullName -notmatch '[\\/](build|\.gradle|\.cxx)[\\/]' |
    Sort-Object LastWriteTime | Select-Object -Last 1
}

switch ($Action) {
  'launch' {
    if (Test-Path $StateFile) { throw "Run '$RunId' already exists. Run 'stop -RunId $RunId' or pick another -RunId." }
    New-Item -ItemType Directory -Force $RunDir, $EvidenceDir | Out-Null

    if (-not $SkipBuild) {
      Push-Location $AppDir
      try {
        & $Flutter build apk --debug *> (Join-Path $RunDir 'build.log')
        if ($LASTEXITCODE) { throw "flutter build apk failed. See $RunDir/build.log, then run 'stop -RunId $RunId'." }
      } finally { Pop-Location }
    }
    if (-not (Test-Path $Apk)) { throw "APK missing at $Apk. Launch without -SkipBuild." }

    $port = Get-FreeConsolePort
    $serial = "emulator-$port"
    $emu = Start-Detached -WorkingDirectory $RunDir (
      "`"$Emulator`" -avd $Avd -port $port -read-only -no-window -no-audio -no-boot-anim -no-snapshot-save -gpu $Gpu " +
      "> emulator.log 2> emulator.err.log")

    [ordered]@{
      runId     = $RunId
      avd       = $Avd
      serial    = $serial
      emuPid    = $emu.Id
      emuStart  = $emu.StartTime.Ticks
      apk       = $Apk
      commit    = (git -C $AppDir rev-parse --short HEAD)
      startedAt = (Get-Date -Format o)
    } | ConvertTo-Json | Set-Content $StateFile

    $deadline = (Get-Date).AddSeconds(300)
    while ((& $Adb -s $serial shell getprop sys.boot_completed 2>$null) -ne '1') {
      if ($emu.HasExited) { throw "Emulator exited during boot. See $RunDir/emulator*.log, then run 'stop -RunId $RunId'." }
      if ((Get-Date) -gt $deadline) { throw "Emulator not booted after 300s. Run 'stop -RunId $RunId'." }
      Start-Sleep -Seconds 2
    }

    Invoke-Adb $serial install -r $Apk | Out-Null
    Invoke-Adb $serial logcat -c | Out-Null
    Invoke-Adb $serial shell am start -W -n $Activity | Out-Null

    $deadline = (Get-Date).AddSeconds(60)
    while (-not ((Test-AppForeground $serial) -and (Test-AppUiVisible $serial))) {
      if ((Get-Date) -gt $deadline) { throw "App UI not visible after 60s. Last check: $script:LastUiError. Run 'dump' to inspect, then 'stop -RunId $RunId'." }
      Start-Sleep -Seconds 1
    }
    "READY $serial avd=$Avd emuPid=$($emu.Id) package=$Package"
    "EVIDENCE $EvidenceDir"
  }

  'doctor' {
    $s = Read-State
    $failed = $false
    function Report($ok, $msg) { if ($ok) { "OK   $msg" } else { "FAIL $msg"; $script:failed = $true } }

    Report (Test-OwnProcess $s.emuPid $s.emuStart) "emulator pid=$($s.emuPid) is the one this run started"
    Report ((& $Adb -s $s.serial get-state 2>$null) -eq 'device') "adb sees $($s.serial) as a device"
    Report ((& $Adb -s $s.serial shell getprop sys.boot_completed 2>$null) -eq '1') 'Android finished booting'
    Report ([bool](& $Adb -s $s.serial shell pm path $Package 2>$null)) "$Package is installed"
    Report (Test-AppForeground $s.serial) "$Package is the foreground activity"
    $newest = Get-NewestSource
    $apkTime = (Get-Item $s.apk -ErrorAction SilentlyContinue).LastWriteTime
    Report ($apkTime -and $newest.LastWriteTime -le $apkTime) "APK is newer than every source under lib/, android/, pubspec.yaml (newest: $($newest.Name))"
    "INFO serial=$($s.serial) avd=$($s.avd) commit=$($s.commit) started=$($s.startedAt)"
    if ($failed) { exit 1 }
  }

  'dump' {
    $s = Read-State
    $nodes = Get-UiNodes $s.serial
    if ($Out) { Copy-Item $nodes[0].RawFile $Out -Force; "SAVED $(Resolve-Path $Out)" }
    foreach ($n in $nodes | Where-Object { $_.Text -or $_.Desc }) {
      $flags = if ($n.Clickable) { 'clickable ' } else { '' }
      $origin = if ($n.Package -ne $Package) { "[$($n.Package)] " } else { '' }
      "$origin$flags$($n.Class) text=`"$($n.Text)`" desc=`"$($n.Desc)`" center=$($n.X),$($n.Y)"
    }
  }

  'tap' {
    if (-not $Label) { throw 'tap needs -Label (exact text or content-desc from dump).' }
    $s = Read-State
    $hits = @(Get-UiNodes $s.serial | Where-Object { $_.Text -eq $Label -or $_.Desc -eq $Label })
    if ($hits.Count -eq 0) { throw "No node with text or content-desc '$Label'. Run 'dump' to see what is on screen." }
    if ($hits.Count -gt 1) { throw "$($hits.Count) nodes match '$Label'; make the label unique in the app." }
    Invoke-Adb $s.serial shell input tap $hits[0].X $hits[0].Y | Out-Null
    "TAPPED '$Label' at $($hits[0].X),$($hits[0].Y)"
  }

  'type' {
    if ($null -eq $Text) { throw 'type needs -Text.' }
    $s = Read-State
    Invoke-Adb $s.serial shell input text ($Text -replace ' ', '%s') | Out-Null
    "TYPED '$Text'"
  }

  'back' {
    $s = Read-State
    Invoke-Adb $s.serial shell input keyevent KEYCODE_BACK | Out-Null
    'PRESSED back'
  }

  'screenshot' {
    if (-not $Out) { throw 'screenshot needs -Out <file.png>.' }
    $s = Read-State
    New-Item -ItemType Directory -Force (Split-Path -Parent ([IO.Path]::GetFullPath($Out))) | Out-Null
    Invoke-Adb $s.serial shell screencap -p /sdcard/verify-screen.png | Out-Null
    Invoke-Adb $s.serial pull /sdcard/verify-screen.png $Out | Out-Null
    "SAVED $(Resolve-Path $Out)"
  }

  'stop' {
    if (-not (Test-Path $StateFile)) { "No run '$RunId'; nothing to stop."; return }
    $s = Read-State
    New-Item -ItemType Directory -Force $EvidenceDir | Out-Null
    if (Test-OwnProcess $s.emuPid $s.emuStart) {
      & $Adb -s $s.serial logcat -d *> (Join-Path $EvidenceDir 'logcat.txt')
      # The emulator spawns qemu and crash-handler children that hold the run dir's log files.
      $tree = Get-ProcessTree $s.emuPid
      & $Adb -s $s.serial emu kill *> $null
      $deadline = (Get-Date).AddSeconds(30)
      while ((Get-Process -Id $tree -ErrorAction SilentlyContinue) -and (Get-Date) -lt $deadline) { Start-Sleep -Milliseconds 500 }
      if (Get-Process -Id $s.emuPid -ErrorAction SilentlyContinue) { taskkill /PID $s.emuPid /T /F *> $null }
      foreach ($id in $tree) { Wait-Process -Id $id -Timeout 10 -ErrorAction SilentlyContinue }
    }
    Copy-Item (Join-Path $RunDir '*.log') $EvidenceDir -Force
    # Short-lived emulator helpers can hold the log files for several seconds after shutdown.
    for ($i = 0; $i -lt 60; $i++) {
      try { Remove-Item $RunDir -Recurse -Force -ErrorAction Stop; break } catch { Start-Sleep -Milliseconds 500 }
    }
    if (Test-Path $RunDir) { "WARN could not fully remove $RunDir" }
    "STOPPED $RunId. Evidence kept in $EvidenceDir"
  }
}
