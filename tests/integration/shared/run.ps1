param([int]$TimeoutSeconds = 75, [ValidateSet('three-paths', 'water-path', 'earth-path')][string]$Suite = 'three-paths', [switch]$Capture)
$ErrorActionPreference = 'Stop'
if ($Capture -and $Suite -ne 'water-path') { throw 'Capture requires the water-path suite.' }
$root = (Resolve-Path (Join-Path $PSScriptRoot '../../..')).Path
$game = 'D:\steam\steamapps\common\Brotato'
$pack = Join-Path $root 'tools/local-loader/Brotato-local.pck'
$seed = Join-Path $root 'tools/shop-reload-fixed-appdata/Brotato'
$source = Join-Path $root 'mods-unpacked/Local-Starter'
$out = Join-Path $root ('dist/' + $Suite + '-' + (Get-Date -Format 'yyyyMMdd-HHmmss'))
$probe = if ($Suite -eq 'water-path') { 'water_probe.gd' } elseif ($Suite -eq 'earth-path') { 'earth_probe.gd' } else { 'probe.gd' }
$probeEntry = "mods-unpacked/Local-Starter/$Suite-diagnostic/probe.gd"
$clean = Join-Path $out 'clean'
$diag = Join-Path $out 'diagnostic'
$app = Join-Path $out 'test-appdata'
$local = Join-Path $out 'test-localappdata'
foreach ($path in @($pack, $seed, (Join-Path $game 'Brotato.exe'))) { if (!(Test-Path -LiteralPath $path)) { throw "Missing: $path" } }
New-Item -ItemType Directory -Force $clean, $diag, $app, $local | Out-Null
Copy-Item -LiteralPath $seed -Destination $app -Recurse
Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem
function New-ModArchive([string]$zipPath, [bool]$inject) {
    $archive = [IO.Compression.ZipFile]::Open($zipPath, [IO.Compression.ZipArchiveMode]::Create)
    try {
        foreach ($file in Get-ChildItem -LiteralPath $source -Recurse -File | Sort-Object FullName) {
            $relative = $file.FullName.Substring($source.Length).TrimStart('\').Replace('\','/')
            if ($relative -match '(^|/)(tests?|probes?)(/|\.)' -or $relative -match '(?i)(^|/)(integration_probe|probe)\.') { throw "Unexpected test file in production source: $relative" }
            $entry = 'mods-unpacked/Local-Starter/' + $relative
            if ($inject -and $relative -eq 'mod_main.gd') {
                $content = [IO.File]::ReadAllText($file.FullName)
                $marker = 'FANG_LOCALIZATION.register()'
                if (($content.Split(@($marker), [StringSplitOptions]::None).Count - 1) -ne 1) { throw 'Injection marker not unique' }
                $content = $content.Replace($marker, $marker + "`n`t" + ('add_child(load("res://' + $probeEntry + '").new())'))
                $writer = [IO.StreamWriter]::new($archive.CreateEntry($entry).Open(), [Text.UTF8Encoding]::new($false))
                try { $writer.Write($content) } finally { $writer.Dispose() }
            } else { [IO.Compression.ZipFileExtensions]::CreateEntryFromFile($archive, $file.FullName, $entry) | Out-Null }
        }
        if ($inject) { [IO.Compression.ZipFileExtensions]::CreateEntryFromFile($archive, (Join-Path $PSScriptRoot $probe), $probeEntry) | Out-Null }
    } finally { $archive.Dispose() }
}
$cleanZip = Join-Path $clean 'Local-Starter-0.1.0.zip'
New-ModArchive $cleanZip $false
New-ModArchive (Join-Path $diag 'Local-Starter-0.1.0.zip') $true
Get-FileHash -Algorithm SHA256 $cleanZip | Format-List | Out-File (Join-Path $out 'clean-sha256.txt')
$launcher = @'
@echo off
setlocal
set "APPDATA=%~dp0play-appdata"
set "LOCALAPPDATA=%~dp0play-localappdata"
set "SteamAppId=1942280"
set "SteamGameId=1942280"
if not exist "%APPDATA%" mkdir "%APPDATA%"
if not exist "%LOCALAPPDATA%" mkdir "%LOCALAPPDATA%"
cd /d "D:\steam\steamapps\common\Brotato"
start "" "Brotato.exe" --audio-driver Dummy --main-pack "D:\daima\steam\tools\local-loader\Brotato-local.pck" "--mods-path=%~dp0clean"
'@
[IO.File]::WriteAllText((Join-Path $out 'start-clean.cmd'), $launcher, [Text.Encoding]::ASCII)
$env:APPDATA = $app
$env:LOCALAPPDATA = $local
$env:SteamAppId = '1942280'
$env:SteamGameId = '1942280'
$argsList = @('--audio-driver', 'Dummy', '--main-pack', ('"' + $pack + '"'), ('"--mods-path=' + $diag.Replace('\','/') + '"'))
$failed = $false
$env:WATER_CAPTURE = if ($Capture) { '1' } else { '0' }
$phases = if ($Capture) { @('save') } else { @('save', 'restore') }
foreach ($phase in $phases) {
    $env:THREE_PATHS_PHASE = $phase
    $process = Start-Process -FilePath (Join-Path $game 'Brotato.exe') -ArgumentList $argsList -WorkingDirectory $game -WindowStyle Hidden -PassThru
    if (-not $process.WaitForExit($TimeoutSeconds * 1000)) { Stop-Process -Id $process.Id -Force; Write-Warning "Timed out: $phase"; $failed = $true; continue }
    $trace = Join-Path $app ('Brotato/' + $Suite + '-' + $phase + '.txt')
    if (Test-Path $trace) { Get-Content $trace }
    if ($process.ExitCode -ne 0 -or !(Test-Path $trace) -or !(Select-String -Quiet -Path $trace -Pattern '^RESULT failures=0$')) { $failed = $true }
}
Write-Host "Evidence: $out"
if ($failed) { throw "Integration failed; inspect evidence: $out" }
