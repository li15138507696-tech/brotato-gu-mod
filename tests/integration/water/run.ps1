param([switch]$VisualCapture)
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path (Join-Path $PSScriptRoot '../../..')).Path
$game = 'D:\steam\steamapps\common\Brotato'
$pack = Join-Path $root 'tools/local-loader/Brotato-local.pck'
$run = Join-Path $env:TEMP ('water-integration-' + [guid]::NewGuid().ToString('N'))
$diag = Join-Path $run 'diagnostic'
$app = Join-Path $run 'appdata'
$local = Join-Path $run 'localappdata'
New-Item -ItemType Directory -Force $diag, $app, $local | Out-Null
Copy-Item -LiteralPath (Join-Path $root 'tools/shop-reload-fixed-appdata/Brotato') -Destination $app -Recurse
foreach ($settingsFile in Get-ChildItem -LiteralPath (Join-Path $app 'Brotato') -Filter 'settings.json' -Recurse -File) {
 $settings = [IO.File]::ReadAllText($settingsFile.FullName) | ConvertFrom-Json
 $settings.settings.volume.master = 0
 [IO.File]::WriteAllText($settingsFile.FullName, ($settings | ConvertTo-Json -Depth 100 -Compress), [Text.UTF8Encoding]::new($false))
}
Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem
$source = Join-Path $root 'mods-unpacked/Local-Starter'
$archive = [IO.Compression.ZipFile]::Open((Join-Path $diag 'Local-Starter-0.1.0.zip'), [IO.Compression.ZipArchiveMode]::Create)
try {
 foreach ($file in Get-ChildItem -LiteralPath $source -File -Recurse) {
  $relative = $file.FullName.Substring($source.Length).TrimStart('\').Replace('\','/')
  $entry = 'mods-unpacked/Local-Starter/' + $relative
  if ($relative -eq 'mod_main.gd') {
   $content = [IO.File]::ReadAllText($file.FullName)
   $marker = 'var item_set = ItemService.base_game_item_set'
   if (($content.Split(@($marker), [StringSplitOptions]::None).Count - 1) -ne 1) { throw 'Injection marker not unique' }
   $content = $content.Replace($marker, $marker + "`n`t" + 'add_child(load("res://mods-unpacked/Local-Starter/paths/water/probe.gd").new())')
   $writer = [IO.StreamWriter]::new($archive.CreateEntry($entry).Open(), [Text.UTF8Encoding]::new($false))
   try { $writer.Write($content) } finally { $writer.Dispose() }
  } else {
   [IO.Compression.ZipFileExtensions]::CreateEntryFromFile($archive, $file.FullName, $entry) | Out-Null
  }
 }
 [IO.Compression.ZipFileExtensions]::CreateEntryFromFile($archive, (Join-Path $PSScriptRoot 'probe.gd'), 'mods-unpacked/Local-Starter/paths/water/probe.gd') | Out-Null
} finally { $archive.Dispose() }
$env:APPDATA = $app
$env:LOCALAPPDATA = $local
$env:SteamAppId = '1942280'
$env:SteamGameId = '1942280'
$env:WATER_TIDE_DIAGNOSTIC = if ($VisualCapture) { '1' } else { '0' }
$arguments = @('--audio-driver', 'Dummy', '--main-pack', ('"' + $pack + '"'), ('"--mods-path=' + $diag.Replace('\','/') + '"'))
$process = Start-Process -FilePath (Join-Path $game 'Brotato.exe') -ArgumentList $arguments -WorkingDirectory $game -WindowStyle Hidden -PassThru
if (-not $process.WaitForExit(60000)) { Stop-Process -Id $process.Id -Force; throw "Timed out: $run" }
$trace = Join-Path $app 'Brotato/water-integration.txt'
if (Test-Path $trace) { Get-Content $trace }
Write-Host "Evidence: $run"
if (-not (Test-Path $trace) -or $process.ExitCode -ne 0 -or -not (Select-String -Quiet -Path $trace -SimpleMatch 'RESULT failures=0')) { throw 'Water integration failed' }
