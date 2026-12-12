<#
.SYNOPSIS
  Collects a diagnostics report for Index controllers + Steam Frame.

.DESCRIPTION
  Run while SteamVR is running with the Frame connected and the Index controllers on.
  Writes IndexOnFrame-report-<time>.txt next to this script, to send back for review.
  The report contains: relevant settings, Valve USB devices, which SteamVR drivers
  loaded, tracked devices SteamVR saw, and errors/warnings from the SteamVR logs.
  It does not include account names or Steam IDs (lines with them are filtered).
#>
$ErrorActionPreference = 'Continue'

function Get-SteamPath {
    foreach ($key in 'HKCU:\Software\Valve\Steam', 'HKLM:\SOFTWARE\WOW6432Node\Valve\Steam', 'HKLM:\SOFTWARE\Valve\Steam') {
        $p = Get-ItemProperty -Path $key -ErrorAction SilentlyContinue
        if ($p) {
            foreach ($name in 'SteamPath', 'InstallPath') {
                $v = $p.$name
                if ($v -and (Test-Path $v)) { return (Resolve-Path $v).Path }
            }
        }
    }
    $default = Join-Path ${env:ProgramFiles(x86)} 'Steam'
    if (Test-Path $default) { return $default }
    return $null
}

$lines = New-Object System.Collections.Generic.List[string]
function Add([string]$s = '') { $lines.Add($s); Write-Host $s }
function Section([string]$t) { Add ''; Add "==== $t ====" }

# Drop lines that could identify the user (Steam IDs, account names, user paths).
function Clean([string]$s) {
    $s = $s -replace [regex]::Escape($env:USERNAME), '<user>'
    $s = $s -replace '7656119\d{10}', '<steamid>'
    return $s
}

Add "Index-on-Frame diagnostics  $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')"
Add "Windows: $([Environment]::OSVersion.VersionString)"

Section 'SteamVR processes'
$procs = Get-Process -Name vrserver, vrmonitor, vrcompositor, vrdashboard, SpaceCalibrator* -ErrorAction SilentlyContinue
if ($procs) { $procs | ForEach-Object { Add "running: $($_.Name)" } }
else { Add 'SteamVR does not appear to be running. Start it (Frame connected, controllers on) and run this again for a useful report.' }
if ($procs -and -not ($procs | Where-Object { $_.Name -like 'SpaceCalibrator*' })) {
    Add 'WARNING: Space Calibrator is not running. Its calibration is only applied while it runs, so the Index controllers will appear far from your real hands. Open it, and set it as a startup overlay app in SteamVR.'
}

$steam = Get-SteamPath
if (-not $steam) { Add 'Steam install not found.'; $steam = '' }

Section 'steamvr.vrsettings (relevant keys)'
$settings = Join-Path $steam 'config\steamvr.vrsettings'
if (Test-Path $settings) {
    try {
        $json = [IO.File]::ReadAllText($settings) | ConvertFrom-Json
        Add "steamvr.activateMultipleDrivers = $($json.steamvr.activateMultipleDrivers)"
        Add "steamvr.forcedDriver            = $($json.steamvr.forcedDriver)"
        Add "steamvr.requireHmd              = $($json.steamvr.requireHmd)"
        Add "driver_lighthouse.enable        = $($json.driver_lighthouse.enable)"
        Add "driver_vrlink.enableHandTracking = $($json.driver_vrlink.enableHandTracking)  (empty = default, on)"
        # Any other driver_* enable flags (shows which drivers are switched off)
        foreach ($p in $json.PSObject.Properties) {
            if ($p.Name -like 'driver_*') {
                $names = $p.Value.PSObject.Properties.Name
                if ($names -contains 'enable') { Add "$($p.Name).enable = $($p.Value.enable)" }
                if ($names -contains 'blocked_by_safe_mode') { Add "$($p.Name).blocked_by_safe_mode = $($p.Value.blocked_by_safe_mode)" }
            }
        }
    } catch { Add "Could not parse settings: $($_.Exception.Message)" }
} else { Add "Not found: $settings" }

Section 'Space Calibrator autolaunch (config\vrappconfig)'
$appCfgDir = Join-Path $steam 'config\vrappconfig'
$scCfg = @(Get-ChildItem $appCfgDir -File -Filter '*.vrappconfig' -ErrorAction SilentlyContinue | Where-Object { $_.Name -match 'spacecalibrator|3368750' })
if ($scCfg.Count -eq 0) { Add 'no Space Calibrator app config found' }
foreach ($f in $scCfg) { Add "$($f.Name): $(([IO.File]::ReadAllText($f.FullName)) -replace '\s+', ' ')" }

Section 'Valve USB devices (VID_28DE)'
$valve = @(Get-PnpDevice -PresentOnly -ErrorAction SilentlyContinue | Where-Object { $_.InstanceId -match 'VID_28DE' })
if ($valve.Count -eq 0) { Add 'none' }
$valve | Sort-Object InstanceId | ForEach-Object { Add "$($_.Status.ToString().PadRight(8)) $($_.FriendlyName)  [$($_.InstanceId -replace '\\[^\\]+$','')]" }
$dongles = @($valve | Where-Object { $_.InstanceId -match '^USB\\VID_28DE&PID_2101\\' }).Count
$hmdRadios = @($valve | Where-Object { $_.InstanceId -match '^USB\\VID_28DE&PID_2102\\' }).Count
Add "Watchman receivers: $($dongles + $hmdRadios) ($dongles USB dongle(s), $hmdRadios built into an Index headset); need 2 for two controllers"

Section 'Installed SteamVR drivers'
$driverDirs = @()
$vrPaths = Join-Path $env:LOCALAPPDATA 'openvr\openvrpaths.vrpath'
if (Test-Path $vrPaths) {
    try {
        $vp = [IO.File]::ReadAllText($vrPaths) | ConvertFrom-Json
        foreach ($rt in @($vp.runtime)) { $driverDirs += Join-Path $rt 'drivers' }
        foreach ($ed in @($vp.external_drivers)) { if ($ed) { $driverDirs += $ed } }
    } catch { }
}
$driverDirs += Join-Path $steam 'steamapps\common\SteamVR\drivers'
foreach ($d in ($driverDirs | Sort-Object -Unique)) {
    if (Test-Path $d) {
        if ((Split-Path $d -Leaf) -eq 'drivers') {
            Get-ChildItem $d -Directory | ForEach-Object { Add "  $($_.Name)" }
        } else {
            Add "  external: $(Clean $d)"
        }
    }
}

# --- Frame driver settings ---------------------------------------------------
# Each driver's default.vrsettings lists every setting it understands, including
# ones with no menu entry (e.g. a way to stop the Frame claiming the hand roles).
$svrDrivers = Join-Path $steam 'steamapps\common\SteamVR\drivers'
foreach ($drv in 'vrlink', 'frame_hmd', 'frame_controller') {
    $root = Join-Path $svrDrivers $drv
    Section "Driver '$drv' settings files"
    if (-not (Test-Path $root)) { Add 'driver not installed'; continue }
    $files = @(Get-ChildItem $root -Recurse -File -Include *.vrsettings -ErrorAction SilentlyContinue)
    if ($files.Count -eq 0) { Add '(no .vrsettings files)' }
    foreach ($f in $files) {
        Add "--- $($f.FullName.Substring($root.Length + 1))"
        Get-Content $f.FullName -ErrorAction SilentlyContinue | Select-Object -First 400 | ForEach-Object { Add (Clean $_) }
    }
    # Other config files that mention hands or hand tracking (names and matching lines only).
    $hits = @(Get-ChildItem $root -Recurse -File -Include *.json -ErrorAction SilentlyContinue |
        Select-String -Pattern 'hand_?tracking|handtracking|skeletal|hand_?emulat|"hand"' -ErrorAction SilentlyContinue |
        Select-Object -First 60)
    if ($hits.Count) {
        Add '--- .json lines mentioning hand tracking (first 60)'
        $hits | ForEach-Object { Add ("{0}:{1}: {2}" -f $_.Path.Substring($root.Length + 1), $_.LineNumber, $_.Line.Trim()) }
    }
}

# Input bindings: the Frame controller has one for the Steam client UI
# (steam.client); the Index controller ("knuckles") may not, which drops its input there.
Section 'Input bindings for the Steam client UI'
$bindFiles = @(
    (Join-Path $svrDrivers 'frame_controller\resources\input\steam_vrgamepad_bindings_frame_controller.json'),
    (Join-Path $svrDrivers 'indexcontroller\resources\input\steam_vrgamepad_bindings_index_controller.json'),
    (Join-Path $svrDrivers 'indexcontroller\resources\input\steam_vrgamepad_bindings_knuckles.json')
)
foreach ($b in $bindFiles) {
    if (Test-Path $b) {
        Add "--- $($b.Substring($svrDrivers.Length + 1))"
        Get-Content $b -ErrorAction SilentlyContinue | Select-Object -First 300 | ForEach-Object { Add $_ }
    } else { Add "--- not present: $($b.Substring($svrDrivers.Length + 1))" }
}
Add '--- indexcontroller input folder'
Get-ChildItem (Join-Path $svrDrivers 'indexcontroller\resources\input') -File -ErrorAction SilentlyContinue | ForEach-Object { Add "  $($_.Name)" }
# Per-app bindings the user picked or made in SteamVR (stored under Steam\config).
foreach ($cfg in 'config\input', 'config\steamvr_input') {
    $d = Join-Path $steam $cfg
    if (Test-Path $d) {
        Add "--- $cfg (files mentioning steam.client or knuckles)"
        Get-ChildItem $d -Recurse -File -ErrorAction SilentlyContinue |
            Where-Object { $_.Name -match 'steam\.client|knuckles|index' } |
            Select-Object -First 40 | ForEach-Object { Add "  $($_.FullName.Substring($d.Length + 1))" }
    }
}

Section 'steamvr.vrsettings sections for the Frame / Steam Link'
if ($json) {
    foreach ($p in $json.PSObject.Properties) {
        if ($p.Name -match 'vrlink|frame|steamlink|deckard') {
            Add "[$($p.Name)]"
            ($p.Value | ConvertTo-Json -Depth 8) -split "`n" | ForEach-Object { Add (Clean $_) }
        }
    }
}

# --- Logs -----------------------------------------------------------------
$logDir = Join-Path $steam 'logs'
$interesting = 'driver|Loaded server|Unable to load|lighthouse|watchman|TrackedDevice|Device .* (added|connected|activated)|HMD|controller|SpaceCal|universe|error|fail'

foreach ($log in 'vrserver.txt', 'vrmonitor.txt', 'driver_lighthouse.txt') {
    $path = Join-Path $logDir $log
    Section "logs\$log (filtered, last 200 matching lines)"
    if (Test-Path $path) {
        $all = @(Get-Content $path -ErrorAction SilentlyContinue)
        $hits = @($all | Where-Object { $_ -match $interesting } | Select-Object -Last 200)
        if ($hits.Count -eq 0) { Add '(no matching lines)' }
        $hits | ForEach-Object { Add (Clean $_) }
    } else { Add "not found: logs\$log" }
}

$outFile = Join-Path $PSScriptRoot "IndexOnFrame-report-$(Get-Date -Format 'yyyyMMdd-HHmmss').txt"
[IO.File]::WriteAllLines($outFile, $lines)
Write-Host ''
Write-Host "Report saved: $outFile" -ForegroundColor Cyan
