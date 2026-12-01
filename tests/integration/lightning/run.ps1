param([int]$TimeoutSeconds = 60)
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path (Join-Path $PSScriptRoot '../../..')).Path
$game = 'D:\steam\steamapps\common\Brotato'
$pack = Join-Path $root 'tools/local-loader/Brotato-local.pck'
$seed = Join-Path $root 'tools/shop-reload-fixed-appdata/Brotato'
$run = Join-Path $root ('tools/lightning-integration-' + [guid]::NewGuid().ToString('N'))
$diag = Join-Path $run 'diagnostic'
$app = Join-Path $run 'appdata'
$local = Join-Path $run 'localappdata'
foreach ($path in @($pack, $seed, (Join-Path $game 'Brotato.exe'))) { if (!(Test-Path -LiteralPath $path)) { throw "Missing: $path" } }
New-Item -ItemType Directory -Force $diag, $app, $local | Out-Null
Copy-Item -LiteralPath $seed -Destination $app -Recurse
Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem
$source = Join-Path $root 'mods-unpacked/Local-Starter'
$archive = [IO.Compression.ZipFile]::Open((Join-Path $diag 'Local-Starter-0.1.0.zip'), [IO.Compression.ZipArchiveMode]::Create)
try {
 foreach ($file in Get-ChildItem -LiteralPath $source -File -Recurse) {
  $relative = $file.FullName.Substring($source.Length).TrimStart('\').Replace('\', '/')
  $entry = 'mods-unpacked/Local-Starter/' + $relative
  if ($relative -eq 'mod_main.gd') {
   $original = [IO.File]::ReadAllText($file.FullName)
   $marker = 'FANG_LOCALIZATION.register()'
   if (($original.Split(@($marker), [StringSplitOptions]::None).Count - 1) -ne 1) { throw 'Injection marker not unique' }
   $content = $original.Replace($marker, $marker + "`n`t" + 'add_child(load("res://mods-unpacked/Local-Starter/lightning-test/probe.gd").new())')
   $writer = [IO.StreamWriter]::new($archive.CreateEntry($entry).Open(), [Text.UTF8Encoding]::new($false))
   try { $writer.Write($content) } finally { $writer.Dispose() }
  } else { [IO.Compression.ZipFileExtensions]::CreateEntryFromFile($archive, $file.FullName, $entry) | Out-Null }
 }
 [IO.Compression.ZipFileExtensions]::CreateEntryFromFile($archive, (Join-Path $PSScriptRoot 'probe.gd'), 'mods-unpacked/Local-Starter/lightning-test/probe.gd') | Out-Null
} finally { $archive.Dispose() }
$env:APPDATA = $app
$env:LOCALAPPDATA = $local
$env:SteamAppId = '1942280'
$env:SteamGameId = '1942280'
$arguments = @('--audio-driver', 'Dummy', '--main-pack', ('"' + $pack + '"'), ('"--mods-path=' + $diag.Replace('\', '/') + '"'))
Write-Host "Isolated test: $run"
$process = Start-Process -FilePath (Join-Path $game 'Brotato.exe') -ArgumentList $arguments -WorkingDirectory $game -WindowStyle Hidden -PassThru
if (-not $process.WaitForExit($TimeoutSeconds * 1000)) { Stop-Process -Id $process.Id -Force; throw "Test timed out: $run" }
$trace = Join-Path $app 'Brotato/lightning-integration.txt'
if (!(Test-Path $trace)) { throw "Missing trace: $trace" }
Get-Content $trace
if ($process.ExitCode -ne 0 -or !(Select-String -Quiet -Path $trace -Pattern '^RESULT failures=0$') -or !(Select-String -Quiet -Path $trace -Pattern '^MASTER_MUTED True$')) { throw "Test failed: $trace" }
