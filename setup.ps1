<#
  Explainer Shorts Kit - one-command setup for Windows 10/11
  Installs everything needed to make 3D explainer shorts with Claude Code and Blender.

  Usage (PowerShell):   .\setup.ps1
  Options:
    -Profile low|medium|high   Pick the hardware profile yourself instead of auto-detect
    -AssetsDir <folder>        Where textures, skies and humans go (default: %USERPROFILE%\ShortsAssets)
    -SkipAssets                Install tools only
    -AssetLimit <n>            Download at most n of each asset kind (quick installs and tests)
    -Yes                       Don't ask before starting

  Safe to run again: anything already installed is skipped.
#>
[CmdletBinding()]
param(
    [ValidateSet('', 'low', 'medium', 'high')] [string]$Profile = '',
    [string]$AssetsDir = (Join-Path $env:USERPROFILE 'ShortsAssets'),
    [switch]$SkipAssets,
    [int]$AssetLimit = 0,
    [switch]$Yes
)

$ErrorActionPreference = 'Continue'   # native tools write progress to stderr; we check results ourselves
$ProgressPreference = 'SilentlyContinue'   # makes Invoke-WebRequest much faster in PowerShell 5.1
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

$Root = $PSScriptRoot
. (Join-Path $Root 'lib\hardware.ps1')
. (Join-Path $Root 'lib\assets.ps1')
. (Join-Path $Root 'lib\blender.ps1')
$Manifest = Get-Content (Join-Path $Root 'manifest.json') -Raw | ConvertFrom-Json
$StateDir = Join-Path $env:LOCALAPPDATA 'ExplainerShortsKit'
New-Item -ItemType Directory -Force -Path $StateDir | Out-Null
Start-Transcript -Path (Join-Path $StateDir 'setup-log.txt') -Append | Out-Null

function Step($text) { Write-Host ''; Write-Host "==> $text" -ForegroundColor Cyan }
function Ok($text)   { Write-Host "    [ok] $text" -ForegroundColor Green }
function Warn($text) { Write-Host "    [!]  $text" -ForegroundColor Yellow }

function Update-SessionPath {
    $machine = [Environment]::GetEnvironmentVariable('Path', 'Machine')
    $user    = [Environment]::GetEnvironmentVariable('Path', 'User')
    $env:Path = "$machine;$user"
}

function Invoke-Blender {
    param([string[]]$BlenderArgs)
    $out = & $script:Blender @BlenderArgs 2>&1 | ForEach-Object { "$_" } | Out-String
    return $out
}

# ---------------------------------------------------------------- 1. Hardware
Step 'Checking this computer'
$hw = Get-HardwareProfile -Override $Profile
$tier = $Manifest.profiles.($hw.Profile)
if ($AssetLimit -gt 0) {
    $tier.hdri_count = [math]::Min($tier.hdri_count, $AssetLimit)
    $tier.texture_count = [math]::Min($tier.texture_count, $AssetLimit)
    $tier.ambientcg_count = [math]::Min($tier.ambientcg_count, $AssetLimit)
}
Write-Host ("    Graphics card : {0} ({1} MB)" -f $hw.GpuName, $hw.VramMB)
Write-Host ("    Memory        : {0} GB RAM, {1} GB free on disk" -f $hw.RamGB, $hw.FreeDiskGB)
Write-Host ("    Profile       : {0}  ({1}, textures {2}, renders on {3})" -f $hw.Profile.ToUpper(), $tier.when, $tier.texture_res, $(if ($hw.CyclesDevice -eq 'NONE') { 'CPU' } else { "GPU ($($hw.CyclesDevice))" }))

$needGB = @{ low = 6; medium = 9; high = 14 }[$hw.Profile]
if ($SkipAssets) { $needGB = 4 }
Write-Host "    Needs about   : $needGB GB of disk space"
if ($hw.FreeDiskGB -lt $needGB) {
    Write-Host "Not enough free disk space ($($hw.FreeDiskGB) GB). Free some space or use -Profile low / -SkipAssets." -ForegroundColor Red
    Stop-Transcript | Out-Null; exit 1
}

Write-Host ''
Write-Host 'This will install (skipping anything you already have):'
foreach ($t in $Manifest.tools) { Write-Host "    - $($t.name)  [$($t.license)]" }
foreach ($a in $Manifest.blender_addons) { Write-Host "    - $($a.name)  [$($a.license)]" }
foreach ($p in $Manifest.plugins) { Write-Host "    - Claude Code plugin: $($p.name)  [$($p.license)]" }
if (-not $SkipAssets) { foreach ($p in $Manifest.asset_packs) { Write-Host "    - $($p.name)  [$($p.license)]" } }
Write-Host "    Assets folder: $AssetsDir"
if (-not $Yes) {
    $answer = Read-Host 'Continue? (y/n)'
    if ($answer -notmatch '^(y|yes)$') { Write-Host 'Stopped. Nothing was installed.'; Stop-Transcript | Out-Null; exit 0 }
}

# ---------------------------------------------------------------- 2. Tools via winget
Step 'Installing tools'
if (-not (Get-Command winget -ErrorAction SilentlyContinue)) {
    Write-Host 'winget (App Installer) is missing. Install "App Installer" from the Microsoft Store, then run setup again.' -ForegroundColor Red
    Stop-Transcript | Out-Null; exit 1
}
foreach ($t in $Manifest.tools) {
    $present = Get-Command $t.check -ErrorAction SilentlyContinue
    if ($t.id -eq 'blender' -and -not $present) { $present = Find-Blender }
    if ($t.id -eq 'python' -and $present -and $present.Source -like '*WindowsApps*') { $present = $null }  # Store stub, not real Python
    if ($present) { Ok "$($t.name) already installed"; continue }
    Write-Host "    Installing $($t.name)..."
    & winget install --id $t.winget -e --silent --accept-package-agreements --accept-source-agreements --disable-interactivity | Out-Host
    Update-SessionPath
    if ($LASTEXITCODE -ne 0 -and -not (Get-Command $t.check -ErrorAction SilentlyContinue)) { Warn "$($t.name) did not install (winget code $LASTEXITCODE). See the log." }
    else { Ok "$($t.name) installed" }
}
Update-SessionPath

$script:Blender = Find-Blender
if (-not $script:Blender) { Write-Host 'Blender was not found after install. Install it from blender.org and run setup again.' -ForegroundColor Red; Stop-Transcript | Out-Null; exit 1 }
Ok "Blender at $script:Blender"

# ---------------------------------------------------------------- 3. Claude Code (not bundled)
Step 'Checking Claude Code'
$claude = Get-Command claude -ErrorAction SilentlyContinue
if ($claude) { Ok 'Claude Code found' }
else {
    Warn 'Claude Code is not installed. It is not part of this kit (Anthropic does not allow redistributing it).'
    Write-Host '    Official installer: irm https://claude.ai/install.ps1 | iex'
    if (-not $Yes) {
        $a = Read-Host '    Run the official Claude Code installer now? (y/n)'
        if ($a -match '^(y|yes)$') {
            Invoke-RestMethod https://claude.ai/install.ps1 | Invoke-Expression
            Update-SessionPath
            $env:Path = "$env:Path;$env:USERPROFILE\.local\bin"
            $claude = Get-Command claude -ErrorAction SilentlyContinue
        }
    }
}

# ---------------------------------------------------------------- 4. Assets
$mhZip = $null
if (-not $SkipAssets) {
    Step "Downloading free CC0 assets to $AssetsDir"
    New-Item -ItemType Directory -Force -Path $AssetsDir | Out-Null
    $mh = $Manifest.asset_packs | Where-Object id -eq 'makehuman_system_assets'
    $mhZip = Install-MakeHumanAssets -AssetsDir $AssetsDir -Urls $mh.urls
    try   { Install-PolyHaven -AssetsDir $AssetsDir -Res $tier.texture_res -HdriCount $tier.hdri_count -TextureCount $tier.texture_count }
    catch { Warn "Poly Haven download stopped: $($_.Exception.Message)" }
    try   { Install-AmbientCG -AssetsDir $AssetsDir -Res $tier.texture_res -Count $tier.ambientcg_count }
    catch { Warn "ambientCG download stopped: $($_.Exception.Message)" }
    Write-Credits -Path (Join-Path $AssetsDir 'CREDITS.md')
    Ok "Credits written to $(Join-Path $AssetsDir 'CREDITS.md')"
}

# ---------------------------------------------------------------- 5. Blender add-ons and settings
Step 'Setting up Blender'
$profileFile = Join-Path $StateDir 'profile.json'
$hw | Add-Member -NotePropertyName AssetsDir -NotePropertyValue $AssetsDir -Force
$hw | Add-Member -NotePropertyName TextureRes -NotePropertyValue $tier.texture_res -Force
$hw | Add-Member -NotePropertyName PreviewScale -NotePropertyValue $tier.preview_scale -Force
Write-Utf8NoBom $profileFile ($hw | ConvertTo-Json)

$blenderVer = Get-BlenderVersionDir $script:Blender
$userDir = Join-Path $env:APPDATA "Blender Foundation\Blender\$blenderVer"
$addonsDir = Join-Path $userDir 'scripts\addons'
New-Item -ItemType Directory -Force -Path $addonsDir | Out-Null

# MCP add-on: copied into Blender's add-ons folder by the official installer.
# Pointing it at the folder works even when Blender has never been opened.
$env:BLENDERMCP_ADDONS_DIR = $addonsDir
& uvx mcp-for-blender install-addon 2>&1 | ForEach-Object { "$_" } | Out-Host
if (-not (Test-Path (Join-Path $addonsDir 'blender_mcp.py'))) {
    Warn 'uvx could not install the add-on (Smart App Control can block it). Trying through Python.'
    & python -m pip install --user --quiet --no-warn-script-location mcp-for-blender 2>&1 | ForEach-Object { "$_" } | Out-Host
    & python -m blender_mcp install-addon 2>&1 | ForEach-Object { "$_" } | Out-Host
}
if (Test-Path (Join-Path $addonsDir 'blender_mcp.py')) { Ok 'MCP add-on copied into Blender' } else { Warn 'MCP add-on was not copied; see the log.' }

# MPFB from the official Blender extensions site
$mpfb = Install-Mpfb -Blender $script:Blender -Version $blenderVer -DownloadDir $StateDir
if ($mpfb -eq 'ok') { Ok 'MPFB installed' } else { Warn "MPFB did not install: $mpfb" }

if ($mhZip) {
    $packOut = Invoke-Blender @('-b', '--python', (Join-Path $Root 'blender\mpfb_pack.py'), '--', $mhZip)
    if ($packOut -match 'SHORTSKIT_MPFB_PACK ok') { Ok 'MakeHuman assets loaded into MPFB' }
    else {
        $packOut | Set-Content (Join-Path $StateDir 'mpfb-pack-log.txt')
        $why = ($packOut -split "`r?`n" | Where-Object { $_ -match 'SHORTSKIT_MPFB|Error|Traceback' } | Select-Object -Last 3) -join ' | '
        Warn "Human pack not loaded ($why). Load it by hand once: Blender > N panel > MPFB > Apply assets > Load pack, and pick $mhZip"
    }
}

$cfgOut = Invoke-Blender @('-b', '--python', (Join-Path $Root 'blender\configure.py'), '--', $profileFile)
if ($cfgOut -match 'SHORTSKIT_CONFIG (\{.*\})') {
    $cfg = $Matches[1] | ConvertFrom-Json
    if ($cfg.mcp_addon) { Ok "MCP add-on enabled ($($cfg.mcp_addon))" } else { Warn 'MCP add-on not enabled; enable "MCP for Blender" in Edit > Preferences > Add-ons' }
    Ok "Cycles renders on $($cfg.cycles_device) $(($cfg.gpu_devices) -join ', ')"
    if ($cfg.asset_library) { Ok 'Asset library "Shorts Kit" added to Blender' }
} else { Warn 'Blender settings step gave no report; see the log.' }

# ---------------------------------------------------------------- 6. Connect Claude Code to Blender
Step 'Connecting Claude Code to Blender'
if (Get-Command claude -ErrorAction SilentlyContinue) {
    $list = & claude mcp list 2>&1 | ForEach-Object { "$_" } | Out-String
    if ($list -match '(?m)^blender') { Ok 'Blender MCP already registered' }
    else {
        & claude mcp add --scope user blender -- cmd /c uvx mcp-for-blender 2>&1 | ForEach-Object { "$_" } | Out-Host
        Ok 'Blender MCP registered for all your projects'
    }
} else { Warn 'Skipped: install Claude Code, then run setup again.' }

# ---------------------------------------------------------------- 7. Claude Code plugins
Step 'Installing the Claude Code plugins'
if (Get-Command claude -ErrorAction SilentlyContinue) {
    $installed = & claude plugin list 2>&1 | ForEach-Object { "$_" } | Out-String
    foreach ($p in $Manifest.plugins) {
        if ($installed -match [regex]::Escape($p.id)) { Ok "$($p.name) already installed"; continue }
        $mk = & claude plugin marketplace add $p.marketplace 2>&1 | ForEach-Object { "$_" } | Out-String
        if ($LASTEXITCODE -ne 0 -and $p.local_fallback) {
            # Repo not reachable (private or offline): use the copy of the marketplace in this folder.
            $mk = & claude plugin marketplace add $Root 2>&1 | ForEach-Object { "$_" } | Out-String
        }
        $out = & claude plugin install $p.id --scope user 2>&1 | ForEach-Object { "$_" } | Out-String
        if ($LASTEXITCODE -eq 0) { Ok "$($p.name) installed" }
        else { Warn "$($p.name) did not install: $($out.Trim())" }
    }
} else { Warn 'Skipped: install Claude Code, then run setup again.' }

# ---------------------------------------------------------------- 8. Doctor
Stop-Transcript | Out-Null
& (Join-Path $Root 'doctor.ps1')
exit $LASTEXITCODE
