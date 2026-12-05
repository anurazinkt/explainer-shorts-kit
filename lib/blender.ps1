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
