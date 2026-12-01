param([int]$TimeoutSeconds = 45)
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path (Join-Path $PSScriptRoot '../..')).Path
$game = 'D:\steam\steamapps\common\Brotato'
$pack = Join-Path $root 'tools/local-loader/Brotato-local.pck'
$seed = Join-Path $root 'tools/shop-reload-fixed-appdata/Brotato'
$run = Join-Path $root ('tools/lightning-preview-v6-' + [guid]::NewGuid().ToString('N'))
$diag = Join-Path $run 'diagnostic'
$clean = Join-Path $run 'clean'
$app = Join-Path $run 'appdata'
$local = Join-Path $run 'localappdata'
foreach ($path in @($pack, (Join-Path $game 'Brotato.exe'), $seed)) { if (!(Test-Path -LiteralPath $path)) { throw "Missing prerequisite: $path" } }
New-Item -ItemType Directory -Force $diag,$clean,$app,$local | Out-Null
Copy-Item -LiteralPath $seed -Destination $app -Recurse
Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem
$source = Join-Path $root 'mods-unpacked/Local-Starter'
foreach ($diagnostic in @($false,$true)) {
    $folder = if ($diagnostic) { $diag } else { $clean }
    $zip = Join-Path $folder 'Local-Starter-0.1.0.zip'
    $archive = [IO.Compression.ZipFile]::Open($zip, [IO.Compression.ZipArchiveMode]::Create)
    try {
        foreach ($file in Get-ChildItem -LiteralPath $source -File -Recurse) {
            $relative = $file.FullName.Substring($source.Length).TrimStart('\').Replace('\','/')
            $entry = 'mods-unpacked/Local-Starter/' + $relative
            if ($diagnostic -and $relative -eq 'mod_main.gd') {
                $original = [IO.File]::ReadAllText($file.FullName)
                $marker = 'FANG_LOCALIZATION.register()'
                if (($original.Split(@($marker), [StringSplitOptions]::None).Count - 1) -ne 1) { throw 'Probe injection marker is not unique' }
                $content = $original.Replace($marker, $marker + "`n`t" + 'add_child(load("res://mods-unpacked/Local-Starter/lightning_probe.gd").new())')
                $writer = [IO.StreamWriter]::new($archive.CreateEntry($entry).Open(), [Text.UTF8Encoding]::new($false))
                try { $writer.Write($content) } finally { $writer.Dispose() }
            } else { [IO.Compression.ZipFileExtensions]::CreateEntryFromFile($archive,$file.FullName,$entry) | Out-Null }
        }
        if ($diagnostic) {
            [IO.Compression.ZipFileExtensions]::CreateEntryFromFile($archive,(Join-Path $PSScriptRoot 'preview_probe_v6.gd'),'mods-unpacked/Local-Starter/lightning_probe.gd') | Out-Null
            foreach ($asset in @('thunder_stake.png','rail_discharge.png')) {
                $assetPath = Join-Path $PSScriptRoot ('assets/' + $asset)
                if (!(Test-Path -LiteralPath $assetPath)) { throw "Missing preview asset: $assetPath" }
                $signature = [IO.File]::ReadAllBytes($assetPath)
                if ($signature.Length -lt 8 -or ([BitConverter]::ToString($signature,0,8) -ne '89-50-4E-47-0D-0A-1A-0A')) { throw "Invalid PNG signature: $assetPath" }
                [IO.Compression.ZipFileExtensions]::CreateEntryFromFile($archive,$assetPath,('mods-unpacked/Local-Starter/preview-assets/' + $asset)) | Out-Null
            }
        }
    } finally { $archive.Dispose() }
}
Write-Host "Artifacts: $run"
Get-FileHash (Join-Path $diag 'Local-Starter-0.1.0.zip'),(Join-Path $clean 'Local-Starter-0.1.0.zip')
$env:APPDATA = $app
$env:LOCALAPPDATA = $local
$env:SteamAppId = '1942280'
$env:SteamGameId = '1942280'
Remove-Item Env:LIGHTNING_RESUME,Env:LIGHTNING_EXPECT_SPEED -ErrorAction SilentlyContinue
$args = @('--audio-driver', 'Dummy', '--main-pack', ('"' + $pack + '"'), ('"--mods-path=' + $diag.Replace('\','/') + '"'))
$proc = Start-Process -FilePath (Join-Path $game 'Brotato.exe') -ArgumentList $args -WorkingDirectory $game -WindowStyle Hidden -PassThru
if (-not $proc.WaitForExit($TimeoutSeconds * 1000)) { Stop-Process -Id $proc.Id -Force; throw 'Capture timed out' }
$tracePath = Join-Path $app 'Brotato/lightning-preview-v6-result.txt'
if (!(Test-Path $tracePath)) { throw "Missing trace: $tracePath" }
Get-Content $tracePath
if ($proc.ExitCode -ne 0 -or -not (Select-String -Quiet -Path $tracePath -Pattern '^RESULT frames=105 duration=5.20 native_combat=true$')) { throw 'Capture failed' }


if (-not (Select-String -Quiet -Path $tracePath -Pattern '^MASTER_MUTED True$')) { throw 'Master bus was not muted' }
if (-not (Select-String -Quiet -Path $tracePath -Pattern '^TEXTURES_OK preview-assets/thunder_stake.png preview-assets/rail_discharge.png$')) { throw 'Preview textures not loaded' }
