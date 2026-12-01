param([Parameter(Mandatory=$true)][string]$PackageDirectory)
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path (Join-Path $PSScriptRoot '../../..')).Path
$game = 'D:\steam\steamapps\common\Brotato'
$pack = Join-Path $root 'tools/local-loader/Brotato-local.pck'
$clean = (Resolve-Path (Join-Path $PackageDirectory 'clean')).Path
$run = Join-Path $env:TEMP ('water-clean-' + [guid]::NewGuid().ToString('N'))
$app = Join-Path $run 'appdata'
$local = Join-Path $run 'localappdata'
New-Item -ItemType Directory -Force $app, $local | Out-Null
Copy-Item -LiteralPath (Join-Path $root 'tools/shop-reload-fixed-appdata/Brotato') -Destination $app -Recurse
foreach ($settingsFile in Get-ChildItem -LiteralPath (Join-Path $app 'Brotato') -Filter 'settings.json' -Recurse -File) {
 $settings = [IO.File]::ReadAllText($settingsFile.FullName) | ConvertFrom-Json
 $settings.settings.volume.master = 0
 [IO.File]::WriteAllText($settingsFile.FullName, ($settings | ConvertTo-Json -Depth 100 -Compress), [Text.UTF8Encoding]::new($false))
}
$env:APPDATA = $app
$env:LOCALAPPDATA = $local
$env:SteamAppId = '1942280'
$env:SteamGameId = '1942280'
$arguments = @('--audio-driver', 'Dummy', '--main-pack', ('"' + $pack + '"'), ('"--mods-path=' + $clean.Replace('\','/') + '"'))
$process = Start-Process -FilePath (Join-Path $game 'Brotato.exe') -ArgumentList $arguments -WorkingDirectory $game -WindowStyle Hidden -PassThru
if ($process.WaitForExit(15000)) { throw "Clean launch exited early with code $($process.ExitCode): $run" }
Stop-Process -Id $process.Id -Force
$log = Join-Path $app 'Brotato/logs/modloader.log'
if (-not (Test-Path $log) -or -not (Select-String -Quiet -Path $log -SimpleMatch 'registration ready')) { throw "Clean mod registration not observed: $run" }
Write-Host "Clean archive loaded; smoke process intentionally stopped after 15 seconds. Evidence: $run"
