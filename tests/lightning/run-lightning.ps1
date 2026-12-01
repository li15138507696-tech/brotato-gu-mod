param([int]$TimeoutSeconds = 45)
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path (Join-Path $PSScriptRoot '../..')).Path
$game = 'D:\steam\steamapps\common\Brotato'
$pack = Join-Path $root 'tools/local-loader/Brotato-local.pck'
$seed = Join-Path $root 'tools/shop-reload-fixed-appdata/Brotato'
$run = Join-Path $root ('tools/lightning-regression-' + [guid]::NewGuid().ToString('N'))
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
        if ($diagnostic) { [IO.Compression.ZipFileExtensions]::CreateEntryFromFile($archive,(Join-Path $PSScriptRoot 'lightning_probe.gd'),'mods-unpacked/Local-Starter/lightning_probe.gd') | Out-Null }
    } finally { $archive.Dispose() }
}
Write-Host "Artifacts: $run"
Get-FileHash (Join-Path $diag 'Local-Starter-0.1.0.zip'),(Join-Path $clean 'Local-Starter-0.1.0.zip')
$env:APPDATA = $app
$env:LOCALAPPDATA = $local
$env:SteamAppId = '1942280'
$env:SteamGameId = '1942280'
Remove-Item Env:LIGHTNING_RESUME,Env:LIGHTNING_EXPECT_SPEED -ErrorAction SilentlyContinue
foreach ($phase in @('shop','resume')) {
    if ($phase -eq 'resume') {
        $trace = Get-Content -LiteralPath (Join-Path $app 'Brotato/lightning-shop.txt')
        $speed = $trace | Where-Object { $_ -match '^SAVED_SPEED ' } | Select-Object -Last 1
        if (-not $speed) { throw 'Shop did not save speed; resume skipped' }
        Copy-Item -LiteralPath $app -Destination (Join-Path $run 'wave-save-snapshot') -Recurse
        $env:LIGHTNING_RESUME = '1'
        $env:LIGHTNING_EXPECT_SPEED = $speed.Substring(12)
    }
    $args = @('--audio-driver', 'Dummy', '--main-pack', ('"' + $pack + '"'), ('"--mods-path=' + $diag.Replace('\','/') + '"'))
    $proc = Start-Process -FilePath (Join-Path $game 'Brotato.exe') -ArgumentList $args -WorkingDirectory $game -WindowStyle Hidden -PassThru
    if (-not $proc.WaitForExit($TimeoutSeconds * 1000)) { Stop-Process -Id $proc.Id -Force; throw "$phase timed out after ${TimeoutSeconds}s; inspect $app/Brotato/logs" }
    $tracePath = Join-Path $app "Brotato/lightning-$phase.txt"
    if (!(Test-Path $tracePath)) { throw "$phase exited without trace, exit=$($proc.ExitCode); inspect $app/Brotato/logs" }
    Get-Content $tracePath
    if ($proc.ExitCode -ne 0 -or -not (Select-String -Quiet -Path $tracePath -Pattern '^RESULT failures=0$')) { throw "$phase failed; inspect $tracePath" }
}
