# Detects the graphics card, its video memory, RAM and free disk space,
# then picks a profile: low, medium or high.
# Works in Windows PowerShell 5.1 and PowerShell 7.

function Get-GpuInfo {
    $gpus = @()
    $controllers = Get-CimInstance Win32_VideoController -ErrorAction SilentlyContinue
    foreach ($c in $controllers) {
        $name = [string]$c.Name
        if ($name -match 'Microsoft Basic|Remote Display|Virtual|Parsec|Meta') { continue }

        $vendor = 'other'
        if ($name -match 'NVIDIA')            { $vendor = 'nvidia' }
        elseif ($name -match 'AMD|Radeon')    { $vendor = 'amd' }
        elseif ($name -match 'Intel')         { $vendor = 'intel' }

        # Win32_VideoController.AdapterRAM stops at 4 GB, so ask better sources first.
        $vramMB = 0
        if ($vendor -eq 'nvidia') {
            $smi = Get-Command nvidia-smi -ErrorAction SilentlyContinue
            if ($smi) {
                $out = & nvidia-smi --query-gpu=memory.total --format=csv,noheader,nounits 2>$null | Select-Object -First 1
                if ($out -match '^\s*(\d+)') { $vramMB = [int]$Matches[1] }
            }
        }
        if ($vramMB -eq 0) {
            $classKey = 'HKLM:\SYSTEM\CurrentControlSet\Control\Class\{4d36e968-e325-11ce-bfc1-08002be10318}'
            Get-ChildItem $classKey -ErrorAction SilentlyContinue | ForEach-Object {
                $p = Get-ItemProperty $_.PSPath -ErrorAction SilentlyContinue
                if ($p -and $p.DriverDesc -eq $name -and $p.'HardwareInformation.qwMemorySize') {
                    $vramMB = [int]([int64]$p.'HardwareInformation.qwMemorySize' / 1MB)
                }
            }
        }
        if ($vramMB -eq 0 -and $c.AdapterRAM) { $vramMB = [int]([int64]$c.AdapterRAM / 1MB) }

        # Intel integrated graphics share system memory; treat them as no dedicated GPU.
        $integrated = ($vendor -eq 'intel' -and $name -notmatch 'Arc')

        $gpus += [pscustomobject]@{ Name = $name; Vendor = $vendor; VramMB = $vramMB; Integrated = $integrated }
    }
    return $gpus
}

function Get-HardwareProfile {
    param([string]$Override = '')

    $gpus = @(Get-GpuInfo)
    $best = $gpus | Where-Object { -not $_.Integrated } | Sort-Object VramMB -Descending | Select-Object -First 1

    $ramGB  = [math]::Round((Get-CimInstance Win32_ComputerSystem).TotalPhysicalMemory / 1GB)
    $freeGB = [math]::Round((Get-PSDrive -Name ($env:USERPROFILE.Substring(0,1))).Free / 1GB)

    $tier = 'low'
    $device  = 'NONE'
    if ($best) {
        if ($best.VramMB -ge 8000)     { $tier = 'high' }
        elseif ($best.VramMB -ge 3900) { $tier = 'medium' }

        switch ($best.Vendor) {
            'nvidia' { $device = 'OPTIX' }   # RTX cards; the doctor check falls back to CUDA, then CPU
            'amd'    { $device = 'HIP' }
            'intel'  { $device = 'ONEAPI' }
        }
    }
    if ($tier -eq 'low') { $device = 'NONE' }

    if ($Override -in @('low','medium','high')) { $tier = $Override }

    return [pscustomobject]@{
        Profile     = $tier
        GpuName     = $(if ($best) { $best.Name } else { 'none found' })
        GpuVendor   = $(if ($best) { $best.Vendor } else { 'none' })
        VramMB      = $(if ($best) { $best.VramMB } else { 0 })
        CyclesDevice= $device
        RamGB       = $ramGB
        FreeDiskGB  = $freeGB
    }
}
