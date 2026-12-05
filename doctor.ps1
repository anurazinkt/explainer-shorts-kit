<#
  Doctor check: one green or red line for each part of the kit.
  Run any time:  .\doctor.ps1
  If the GPU test render fails, the kit switches this computer to CPU rendering and says so.
#>
$ErrorActionPreference = 'Continue'
$Root = $PSScriptRoot
$StateDir = Join-Path $env:LOCALAPPDATA 'ExplainerShortsKit'
$profileFile = Join-Path $StateDir 'profile.json'
$failures = 0

function Pass($t) { Write-Host "  [PASS] $t" -ForegroundColor Green }
function Fail($t, $fix) { Write-Host "  [FAIL] $t" -ForegroundColor Red; if ($fix) { Write-Host "         Fix: $fix" -ForegroundColor Yellow }; $script:failures++ }

$machine = [Environment]::GetEnvironmentVariable('Path', 'Machine')
$user    = [Environment]::GetEnvironmentVariable('Path', 'User')
$env:Path = "$machine;$user;$env:USERPROFILE\.local\bin"

Write-Host ''
Write-Host '==> Doctor check' -ForegroundColor Cyan

# Command-line tools
$checks = @(
    @{ Name = 'Python';  Cmd = 'python';  Args = @('--version') },
    @{ Name = 'uv';      Cmd = 'uv';      Args = @('--version') },
    @{ Name = 'Node.js'; Cmd = 'node';    Args = @('--version') },
    @{ Name = 'npx';     Cmd = 'npx';     Args = @('--version') },
    @{ Name = 'FFmpeg';  Cmd = 'ffmpeg';  Args = @('-version') },
    @{ Name = 'Git';     Cmd = 'git';     Args = @('--version') },
    @{ Name = 'Claude Code'; Cmd = 'claude'; Args = @('--version') }
)
foreach ($c in $checks) {
    $cmd = Get-Command $c.Cmd -ErrorAction SilentlyContinue
    if (-not $cmd -or ($c.Cmd -eq 'python' -and $cmd.Source -like '*WindowsApps*')) { Fail "$($c.Name) not found" 'run setup.ps1 again'; continue }
    $v = (& $c.Cmd @($c.Args) 2>&1 | ForEach-Object { "$_" } | Select-Object -First 1) -as [string]
    Pass "$($c.Name)  $($v.Trim())"
}

# Blender
. (Join-Path $Root 'lib\blender.ps1')
$blender = Find-Blender
if (-not $blender) { Fail 'Blender not found' 'run setup.ps1 again'; exit 1 }
$ver = (& $blender --version 2>&1 | ForEach-Object { "$_" } | Select-Object -First 1) -as [string]
Pass "Blender  $($ver.Trim())"

$probe = & $blender -b --python-expr "import addon_utils,sys; n=[m.__name__ for m in addon_utils.modules() if addon_utils.check(m.__name__)[1]]; print('SHORTSKIT_ADDONS', ','.join(n))" 2>&1 | ForEach-Object { "$_" } | Out-String
if ($probe -match 'SHORTSKIT_ADDONS (.*)') {
    $enabled = $Matches[1]
    if ($enabled -match 'blender_mcp|mcp_for_blender') { Pass 'MCP add-on enabled in Blender' } else { Fail 'MCP add-on not enabled' 'Blender > Edit > Preferences > Add-ons > enable "MCP for Blender"' }
    if ($enabled -match 'mpfb') { Pass 'MPFB enabled in Blender' } else { Fail 'MPFB not enabled' 'Blender > Edit > Preferences > Get Extensions > search MPFB > Install' }
} else { Fail 'Could not read Blender add-ons' 'open Blender once, then run doctor.ps1 again' }

$mh = & $blender -b --python (Join-Path $Root 'blender\mpfb_status.py') 2>&1 | ForEach-Object { "$_" } | Out-String
if ($mh -match 'SHORTSKIT_MPFB_ASSETS (-?\d+)' -and [int]$Matches[1] -gt 0) { Pass "MakeHuman assets in MPFB ($($Matches[1]) skins, hair and clothes)" }
else { Fail 'MakeHuman assets not loaded into MPFB' 'run setup.ps1 again, or Blender > N panel > MPFB > Apply assets > Load pack > ShortsAssets\humans\makehuman_system_assets_cc0.zip' }

# Claude Code <-> Blender
if (Get-Command claude -ErrorAction SilentlyContinue) {
    $list = & claude mcp list 2>&1 | ForEach-Object { "$_" } | Out-String
    if ($list -match '(?m)^blender') { Pass 'Blender MCP registered in Claude Code' } else { Fail 'Blender MCP not registered' 'claude mcp add --scope user blender -- cmd /c uvx mcp-for-blender' }
}

# Claude Code plugins
if (Get-Command claude -ErrorAction SilentlyContinue) {
    $plugins = & claude plugin list 2>&1 | ForEach-Object { "$_" } | Out-String
    $manifest = Get-Content (Join-Path $Root 'manifest.json') -Raw | ConvertFrom-Json
    foreach ($p in $manifest.plugins) {
        if ($plugins -match [regex]::Escape(($p.id -split '@')[0])) { Pass "Plugin: $($p.name)" }
        else { Fail "Plugin missing: $($p.name)" "claude plugin marketplace add $($p.marketplace); claude plugin install $($p.id)" }
    }
}

# Assets
if (Test-Path $profileFile) {
    $p = Get-Content $profileFile -Raw | ConvertFrom-Json
    if ($p.AssetsDir -and (Test-Path $p.AssetsDir)) {
        $n = (Get-ChildItem $p.AssetsDir -Recurse -File -Include *.hdr, *.jpg, *.png, *.zip -ErrorAction SilentlyContinue).Count
        if ($n -gt 0) { Pass "Assets: $n files in $($p.AssetsDir)" } else { Fail 'Assets folder is empty' 'run setup.ps1 again (downloads resume)' }
    }
}

# FFmpeg can encode a vertical H.264 clip
$tmp = Join-Path $env:TEMP 'shortskit-doctor'
New-Item -ItemType Directory -Force -Path $tmp | Out-Null
& ffmpeg -y -loglevel error -f lavfi -i "color=c=black:s=1080x1920:d=1" -c:v libx264 -pix_fmt yuv420p (Join-Path $tmp 'test.mp4') 2>&1 | Out-Null
if (Test-Path (Join-Path $tmp 'test.mp4')) { Pass 'FFmpeg can make a 1080x1920 H.264 video' } else { Fail 'FFmpeg test encode failed' 'run setup.ps1 again' }

# Test render: GPU first (if the profile has one), then CPU
$device = 'CPU'
if (Test-Path $profileFile) { $p = Get-Content $profileFile -Raw | ConvertFrom-Json; if ($p.CyclesDevice -and $p.CyclesDevice -ne 'NONE') { $device = 'GPU' } }
$renderDir = Join-Path $tmp 'render'
Remove-Item $renderDir -Recurse -Force -ErrorAction SilentlyContinue
$r = & $blender -b --python (Join-Path $Root 'blender\test_render.py') -- $renderDir $device 2>&1 | ForEach-Object { "$_" } | Out-String
$frames = @(Get-ChildItem $renderDir -Filter 'frame_*' -ErrorAction SilentlyContinue).Count
if ($r -match 'SHORTSKIT_RENDER ok' -and $frames -ge 3) { Pass "3-frame test render on $device" }
elseif ($device -eq 'GPU') {
    $r = & $blender -b --python (Join-Path $Root 'blender\test_render.py') -- $renderDir 'CPU' 2>&1 | ForEach-Object { "$_" } | Out-String
    $frames = @(Get-ChildItem $renderDir -Filter 'frame_*' -ErrorAction SilentlyContinue).Count
    if ($r -match 'SHORTSKIT_RENDER ok' -and $frames -ge 3) {
        Write-Host '  [PASS] 3-frame test render on CPU (GPU render failed, so this computer now renders on CPU)' -ForegroundColor Yellow
        $p.CyclesDevice = 'NONE'; Write-Utf8NoBom $profileFile ($p | ConvertTo-Json)
        & $blender -b --python (Join-Path $Root 'blender\configure.py') -- $profileFile 2>&1 | Out-Null
    } else { Fail 'Test render failed on GPU and CPU' "see the Blender output in $StateDir\doctor-render.txt"; $r | Set-Content (Join-Path $StateDir 'doctor-render.txt') }
} else { Fail 'Test render failed' "see $StateDir\doctor-render.txt"; $r | Set-Content (Join-Path $StateDir 'doctor-render.txt') }

Write-Host ''
if ($failures -eq 0) { Write-Host 'All good. Open Claude Code and start making shorts.' -ForegroundColor Green }
else { Write-Host "$failures check(s) failed. Fix those lines, then run .\doctor.ps1 again." -ForegroundColor Red }
exit $failures
