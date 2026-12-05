# Downloads free CC0 starter assets from their official sources.
# Nothing here is re-hosted: every file comes straight from Poly Haven, ambientCG or MakeHuman.

$script:UserAgent = 'ExplainerShortsKit/0.1 (+setup script)'
$script:Credits = New-Object System.Collections.Generic.List[string]

function Save-Url {
    param([string]$Url, [string]$Path)
    if (Test-Path $Path) { return $true }
    $dir = Split-Path $Path -Parent
    if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Force -Path $dir | Out-Null }
    try {
        Invoke-WebRequest -Uri $Url -OutFile "$Path.part" -UserAgent $script:UserAgent -UseBasicParsing
        Move-Item "$Path.part" $Path -Force
        return $true
    } catch {
        Write-Warning "  Could not download $Url ($($_.Exception.Message))"
        Remove-Item "$Path.part" -ErrorAction SilentlyContinue
        return $false
    }
}

function Get-Json {
    param([string]$Url)
    return Invoke-RestMethod -Uri $Url -UserAgent $script:UserAgent -UseBasicParsing
}

function Get-PolyHavenTop {
    # Most-downloaded assets of a type, as an ordered list of ids.
    param([string]$Type, [int]$Count)
    $all = Get-Json "https://api.polyhaven.com/assets?type=$Type"
    $items = $all.PSObject.Properties | ForEach-Object {
        [pscustomobject]@{ Id = $_.Name; Downloads = [int64]$_.Value.download_count; Name = $_.Value.name; Authors = ($_.Value.authors.PSObject.Properties.Name -join ', ') }
    }
    return $items | Sort-Object Downloads -Descending | Select-Object -First $Count
}

function Install-PolyHaven {
    param([string]$AssetsDir, [string]$Res, [int]$HdriCount, [int]$TextureCount)

    Write-Host "  Poly Haven skies (HDRI), $HdriCount at $Res..."
    foreach ($a in (Get-PolyHavenTop -Type 'hdris' -Count $HdriCount)) {
        $files = Get-Json "https://api.polyhaven.com/files/$($a.Id)"
        $entry = $files.hdri.$Res.hdr
        if ($entry) {
            if (Save-Url $entry.url (Join-Path $AssetsDir "hdri\$($a.Id)_$Res.hdr")) {
                $script:Credits.Add("| $($a.Name) | HDRI | $($a.Authors) | Poly Haven | CC0 | https://polyhaven.com/a/$($a.Id) |")
            }
        }
    }

    Write-Host "  Poly Haven textures, $TextureCount at $Res..."
    $wanted = @('Diffuse', 'nor_gl', 'Rough', 'AO', 'Displacement', 'arm')
    foreach ($a in (Get-PolyHavenTop -Type 'textures' -Count $TextureCount)) {
        $files = Get-Json "https://api.polyhaven.com/files/$($a.Id)"
        $got = $false
        foreach ($map in $wanted) {
            $node = $files.$map
            if (-not $node) { continue }
            $entry = $node.$Res.jpg
            if (-not $entry) { $entry = $node.$Res.png }
            if ($entry) {
                $ext = [IO.Path]::GetExtension(([uri]$entry.url).AbsolutePath)
                if (Save-Url $entry.url (Join-Path $AssetsDir "textures\polyhaven\$($a.Id)\$($a.Id)_$($map)_$Res$ext")) { $got = $true }
            }
        }
        if ($got) { $script:Credits.Add("| $($a.Name) | Texture | $($a.Authors) | Poly Haven | CC0 | https://polyhaven.com/a/$($a.Id) |") }
    }
}

function Install-AmbientCG {
    param([string]$AssetsDir, [string]$Res, [int]$Count)
    $label = "$($Res.ToUpper())-JPG"   # 1K-JPG, 2K-JPG, 4K-JPG
    Write-Host "  ambientCG materials, $Count at $label..."
    $data = Get-Json "https://ambientCG.com/api/v3/assets?type=material&sort=popular&limit=$Count&include=downloads"

    # Walk the response for zip links that match the wanted size, so small API layout changes don't break it.
    $json = $data | ConvertTo-Json -Depth 20
    $links = [regex]::Matches($json, 'https?://[^"\s]+' + [regex]::Escape($label) + '[^"\s]*\.zip') | ForEach-Object { $_.Value } | Select-Object -Unique
    if (-not $links) {
        $links = [regex]::Matches($json, 'https?://[^"\s]*get\?file=[^"\s]*' + [regex]::Escape($label) + '[^"\s]*') | ForEach-Object { $_.Value } | Select-Object -Unique
    }
    foreach ($url in ($links | Select-Object -First $Count)) {
        $file = ($url -split '[=/]')[-1]
        if ($file -notmatch '\.zip$') { $file = "$file.zip" }
        $zip = Join-Path $AssetsDir "textures\ambientcg\_zips\$file"
        if (Save-Url $url $zip) {
            $name = $file -replace "_$label\.zip$", ''
            Expand-Archive $zip -DestinationPath (Join-Path $AssetsDir "textures\ambientcg\$name") -Force
            $script:Credits.Add("| $name | Material | ambientCG | ambientCG | CC0 | https://ambientcg.com/view?id=$name |")
        }
    }
    if (-not $links) { Write-Warning "  ambientCG returned no $label links; skipped. Re-run setup later." }
}

function Install-MakeHumanAssets {
    param([string]$AssetsDir, [string[]]$Urls)
    $zip = Join-Path $AssetsDir 'humans\makehuman_system_assets_cc0.zip'
    foreach ($u in $Urls) { if (Save-Url $u $zip) { break } }
    if (Test-Path $zip) {
        $script:Credits.Add("| MakeHuman system assets | Human skins, eyes, hair, clothes | MakeHuman community | makehumancommunity.org | CC0 | https://static.makehumancommunity.org/assets/assetpacks/makehuman_system_assets.html |")
        return $zip
    }
    return $null
}

function Write-Credits {
    param([string]$Path)
    $head = @(
        '# Asset credits',
        '',
        'Downloaded by the setup script from the official sources below. All are CC0 (public domain): credit is not required, but it is kind and it helps viewers find the creators.',
        '',
        'Powered by Poly Haven (https://polyhaven.com). Materials from ambientCG (https://ambientcg.com). Humans from the MakeHuman community (https://static.makehumancommunity.org).',
        '',
        '| Asset | Kind | Author | From | Licence | Link |',
        '|---|---|---|---|---|---|'
    )
    ($head + $script:Credits) | Set-Content -Path $Path -Encoding UTF8
}
