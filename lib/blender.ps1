# Finds blender.exe: on PATH, or in the usual install folders (newest version first).
function Find-Blender {
    $cmd = Get-Command blender -ErrorAction SilentlyContinue
    if ($cmd) { return $cmd.Source }
    $roots = @("$env:ProgramFiles\Blender Foundation", "${env:ProgramFiles(x86)}\Blender Foundation", "$env:LOCALAPPDATA\Programs\Blender Foundation")
    $exe = Get-ChildItem $roots -Filter blender.exe -Recurse -Depth 2 -ErrorAction SilentlyContinue |
           Sort-Object { $v = [version]'0.0'; [void][version]::TryParse((($_.Directory.Name -replace '[^\d.]', '').Trim('.') + '.0'), [ref]$v); $v } -Descending |
           Select-Object -First 1
    if ($exe) { return $exe.FullName }
    return $null
}

# Windows PowerShell 5.1 writes UTF-8 with a byte-order mark, which Python's json module rejects.
function Write-Utf8NoBom {
    param([string]$Path, [string]$Text)
    [IO.File]::WriteAllText($Path, $Text, (New-Object Text.UTF8Encoding $false))
}

# "5.3" from "Blender 5.3.0 ..." so we can find Blender's per-user folder before Blender has ever run.
function Get-BlenderVersionDir {
    param([string]$Blender)
    $line = (& $Blender --version 2>&1 | ForEach-Object { "$_" } | Select-String -Pattern 'Blender (\d+)\.(\d+)' | Select-Object -First 1)
    if ($line -and $line.Matches[0]) { return "$($line.Matches[0].Groups[1].Value).$($line.Matches[0].Groups[2].Value)" }
    return $null
}

# Installs MPFB from the official Blender extensions site.
# First Blender's own installer (online mode), then a direct download of the package for this Blender.
function Install-Mpfb {
    param([string]$Blender, [string]$Version, [string]$DownloadDir)
    $out = & $Blender --online-mode --command extension install --sync --enable mpfb 2>&1 | ForEach-Object { "$_" } | Out-String
    if ($LASTEXITCODE -eq 0 -and $out -notmatch '(?i)error') { return 'ok' }

    try {
        $api = "https://extensions.blender.org/api/v1/extensions/?blender_version=$Version&platform=windows-x64"
        $list = Invoke-RestMethod -Uri $api -UseBasicParsing -UserAgent 'ExplainerShortsKit/0.2'
        $entry = @($list.data | Where-Object { $_.id -eq 'mpfb' }) | Select-Object -First 1
        if (-not $entry) { return "not found on extensions.blender.org: $($out.Trim())" }
        $zip = Join-Path $DownloadDir "mpfb-$($entry.version).zip"
        Invoke-WebRequest -Uri $entry.archive_url -OutFile $zip -UseBasicParsing -UserAgent 'ExplainerShortsKit/0.2'
        $out2 = & $Blender --command extension install-file --repo user_default --enable $zip 2>&1 | ForEach-Object { "$_" } | Out-String
        if ($LASTEXITCODE -eq 0) { return 'ok' }
        return $out2.Trim()
    } catch {
        return "$($out.Trim()) / $($_.Exception.Message)"
    }
}
