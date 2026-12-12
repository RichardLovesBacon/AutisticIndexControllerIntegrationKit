<#
.SYNOPSIS
  Lets SteamVR run Index controllers (Lighthouse tracking) alongside a Steam Frame
  streamed from this PC.

.DESCRIPTION
  - Finds the Steam install and its config\steamvr.vrsettings
  - Backs the file up (timestamped)
  - Sets steamvr.activateMultipleDrivers = true and driver_lighthouse.enable = true
  - Turns off the Frame's hand tracking in SteamVR (driver_vrlink.enableHandTracking),
    which otherwise holds the left/right hand roles
  - Enables Space Calibrator's driver and clears a safe-mode block on it
  - Warns about settings that would stop the Frame being used as the headset
  - Checks for Valve USB devices (Watchman dongles for the controllers)

  Run with -Revert to undo the settings change (keeps everything else).
  SteamVR must be closed: it rewrites steamvr.vrsettings when it exits.
#>
[CmdletBinding()]
param(
    [switch]$Revert
)

$ErrorActionPreference = 'Stop'

function Write-Ok($m)   { Write-Host "[ OK ] $m" -ForegroundColor Green }
function Write-Warn($m) { Write-Host "[WARN] $m" -ForegroundColor Yellow }
function Write-Bad($m)  { Write-Host "[FAIL] $m" -ForegroundColor Red }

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

# Ensure obj.<name> exists as an object and return it (PowerShell 5.1 safe).
function Get-Section($obj, [string]$name) {
    if (-not ($obj.PSObject.Properties.Name -contains $name)) {
        $obj | Add-Member -MemberType NoteProperty -Name $name -Value ([pscustomobject]@{})
    }
    return $obj.$name
}

function Set-Prop($obj, [string]$name, $value) {
    if ($obj.PSObject.Properties.Name -contains $name) { $obj.$name = $value }
    else { $obj | Add-Member -MemberType NoteProperty -Name $name -Value $value }
}

function Remove-Prop($obj, [string]$name) {
    if ($obj -and ($obj.PSObject.Properties.Name -contains $name)) { $obj.PSObject.Properties.Remove($name) }
}

# --- 1. SteamVR must not be running ---------------------------------------
$running = Get-Process -Name vrserver, vrmonitor, vrcompositor -ErrorAction SilentlyContinue
if ($running) {
    Write-Bad "SteamVR is running ($($running.Name -join ', ')). Close SteamVR fully, then run this again."
    exit 1
}

# --- 2. Locate settings ---------------------------------------------------
$steam = Get-SteamPath
if (-not $steam) { Write-Bad 'Could not find a Steam install.'; exit 1 }
Write-Ok "Steam found at $steam"

$cfgDir   = Join-Path $steam 'config'
$settings = Join-Path $cfgDir 'steamvr.vrsettings'

if (Test-Path $settings) {
    $raw = [IO.File]::ReadAllText($settings)
    try { $json = $raw | ConvertFrom-Json }
    catch { Write-Bad "steamvr.vrsettings is not valid JSON: $($_.Exception.Message)"; exit 1 }
    if (-not $json) { $json = [pscustomobject]@{} }

    $backup = "$settings.bak-$(Get-Date -Format 'yyyyMMdd-HHmmss')"
    Copy-Item $settings $backup
    Write-Ok "Backup saved: $backup"
} else {
    if ($Revert) { Write-Ok 'No steamvr.vrsettings found, nothing to revert.'; exit 0 }
    Write-Warn 'steamvr.vrsettings not found (SteamVR never run?). Creating a new one.'
    New-Item -ItemType Directory -Force -Path $cfgDir | Out-Null
    $json = [pscustomobject]@{}
}

$steamvr    = Get-Section $json 'steamvr'
$lighthouse = Get-Section $json 'driver_lighthouse'

# --- 3. Apply or revert -----------------------------------------------------
if ($Revert) {
    Remove-Prop $steamvr 'activateMultipleDrivers'
    Remove-Prop $lighthouse 'enable'
    Write-Ok 'Removed activateMultipleDrivers and driver_lighthouse.enable (SteamVR defaults restored).'
    if ($json.PSObject.Properties.Name -contains 'driver_vrlink') {
        Remove-Prop $json.driver_vrlink 'enableHandTracking'
        Write-Ok 'Removed driver_vrlink.enableHandTracking (Frame hand tracking back to its default, on).'
    }
} else {
    Set-Prop $steamvr 'activateMultipleDrivers' $true
    Set-Prop $lighthouse 'enable' $true
    Write-Ok 'Set steamvr.activateMultipleDrivers = true'
    Write-Ok 'Set driver_lighthouse.enable = true'

    # The Frame's Steam Link driver (vrlink) streams hand tracking to SteamVR as
    # left- and right-hand devices. Those hold the hand roles, so games ignore the
    # Index controllers (tracked, but no model and no buttons). There's no menu
    # switch on the Frame; this is "Enable Hand Tracking Passthrough" in SteamVR.
    $vrlink = Get-Section $json 'driver_vrlink'
    Set-Prop $vrlink 'enableHandTracking' $false
    Write-Ok 'Set driver_vrlink.enableHandTracking = false (Frame hand tracking off in SteamVR, so the Index controllers get the hands)'

    # Space Calibrator's SteamVR driver ("01spacecalibrator"). SteamVR blocks
    # add-ons after a crash (safe mode), and they stay blocked until re-enabled;
    # Space Calibrator then reports "driver unavailable".
    $scNames = @($json.PSObject.Properties.Name | Where-Object { $_ -like 'driver_*spacecalibrator*' })
    if ($scNames -notcontains 'driver_01spacecalibrator') { $scNames += 'driver_01spacecalibrator' }
    foreach ($n in $scNames) {
        $sc = Get-Section $json $n
        if ($sc.blocked_by_safe_mode -eq $true) { Write-Warn "$n was blocked by SteamVR safe mode (after a crash). Unblocking." }
        Set-Prop $sc 'enable' $true
        Set-Prop $sc 'blocked_by_safe_mode' $false
        Write-Ok "Set $n.enable = true (Space Calibrator driver)"
    }

    # Any other add-on SteamVR blocked after a crash is worth knowing about.
    foreach ($p in $json.PSObject.Properties) {
        if ($p.Name -like 'driver_*' -and $scNames -notcontains $p.Name -and $p.Value.blocked_by_safe_mode -eq $true) {
            Write-Warn "SteamVR has blocked add-on '$($p.Name)' after a crash. Not changing it; re-enable it in SteamVR > Settings > Startup / Shutdown > Manage Add-ons if it's needed."
        }
    }

    # Settings that would make SteamVR use the wrong headset driver
    $forced = $steamvr.forcedDriver
    if ($forced) {
        if ($forced -eq 'lighthouse') {
            Write-Warn "steamvr.forcedDriver is 'lighthouse'. That forces an Index/Vive headset and the Frame will not be used. Removing it."
            Remove-Prop $steamvr 'forcedDriver'
        } else {
            Write-Warn "steamvr.forcedDriver is '$forced'. Leaving it, but if the Frame isn't picked up as the headset, this is the first thing to check."
        }
    }
    if ($steamvr.requireHmd -eq $false) {
        Write-Warn 'steamvr.requireHmd is false. Fine for testing, but normally left at default.'
    }
}

# Write back as UTF-8 without BOM (SteamVR's parser doesn't like a BOM)
$out = $json | ConvertTo-Json -Depth 32
[IO.File]::WriteAllText($settings, $out, (New-Object System.Text.UTF8Encoding($false)))
Write-Ok "Wrote $settings"

# --- Start Space Calibrator with SteamVR -------------------------------------
# Its calibration is only applied while it runs. The Steam version isn't listed
# under SteamVR's "Choose Startup Overlay Apps", so set the per-app autolaunch
# flag SteamVR keeps in config\vrappconfig\<app key>.vrappconfig directly.
# steam.overlay.3368750 is the key SteamVR's logs use for the Steam version.
$appCfgDir = Join-Path $cfgDir 'vrappconfig'
$appCfgFiles = @(Join-Path $appCfgDir 'steam.overlay.3368750.vrappconfig')
if (Test-Path $appCfgDir) {
    $appCfgFiles += @(Get-ChildItem $appCfgDir -File -Filter '*.vrappconfig' -ErrorAction SilentlyContinue |
        Where-Object { $_.Name -match 'spacecalibrator|3368750' } | ForEach-Object { $_.FullName })
}
foreach ($f in ($appCfgFiles | Sort-Object -Unique)) {
    if ($Revert -and -not (Test-Path $f)) { continue }
    $cfg = [pscustomobject]@{}
    if (Test-Path $f) {
        try { $cfg = [IO.File]::ReadAllText($f) | ConvertFrom-Json } catch { $cfg = [pscustomobject]@{} }
        if (-not $cfg) { $cfg = [pscustomobject]@{} }
    } else {
        New-Item -ItemType Directory -Force -Path $appCfgDir | Out-Null
    }
    Set-Prop $cfg 'autolaunch' (-not $Revert)
    [IO.File]::WriteAllText($f, ($cfg | ConvertTo-Json -Depth 8), (New-Object System.Text.UTF8Encoding($false)))
    Write-Ok ("Space Calibrator autolaunch = {0} ({1})" -f (-not $Revert), (Split-Path $f -Leaf))
}

if ($Revert) { exit 0 }

# --- 4. Hardware check ------------------------------------------------------
# Valve's USB vendor ID is 28DE. Controllers connect through a Watchman receiver:
# a USB dongle (PID_2101), or one of the two built into an Index headset (PID_2102).
# Each is a composite device: count the parent node only (no &MI_xx interface suffix).
$valve = @(Get-PnpDevice -PresentOnly -ErrorAction SilentlyContinue |
    Where-Object { $_.InstanceId -match 'VID_28DE' })
$dongleCount = @($valve | Where-Object { $_.InstanceId -match '^USB\\VID_28DE&PID_2101\\' }).Count
$hmdRadioCount = @($valve | Where-Object { $_.InstanceId -match '^USB\\VID_28DE&PID_2102\\' }).Count
$receivers = $dongleCount + $hmdRadioCount

if ($hmdRadioCount -gt 0) { Write-Ok "Found an Index headset with $hmdRadioCount built-in receiver(s)." }
if ($dongleCount -gt 0)   { Write-Ok "Found $dongleCount Watchman USB dongle(s)." }
if ($receivers -ge 2) {
    Write-Ok "$receivers receivers in total, enough for two controllers."
} elseif ($receivers -eq 1) {
    Write-Warn 'Found 1 receiver. Each Index controller needs its own. You need 2.'
} else {
    Write-Warn 'No receivers found for the Index controllers. Plug in two Watchman USB dongles (ideally on a USB extension, in view, away from the PC case), or an Index headset (power + USB) to use its built-in ones.'
}

Write-Host ''
Write-Host 'Next steps:' -ForegroundColor Cyan
Write-Host '  1. Power the base stations and connect the Frame to SteamVR as normal.'
Write-Host '  2. In SteamVR: Devices > Pair Controller, pair each Index controller to a receiver (once only).'
Write-Host '     Switch the Frame controllers off, and switch the Index controllers on after SteamVR has started.'
Write-Host '  3. Install "Space Calibrator" (free on Steam) and calibrate (see README).'
Write-Host '  4. Run Check-IndexOnFrame.ps1 while SteamVR is running and send the report back.'
