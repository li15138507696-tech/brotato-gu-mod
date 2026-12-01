$ErrorActionPreference = 'Stop'
$root = (Resolve-Path (Join-Path $PSScriptRoot '../../..')).Path
$source = Join-Path $root 'mods-unpacked/Local-Starter'
$out = Join-Path $root ('dist/water-tide-vfx-' + (Get-Date -Format 'yyyyMMdd-HHmmss-fff'))
$clean = Join-Path $out 'clean'
New-Item -ItemType Directory -Path $clean | Out-Null
Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem
$zip = Join-Path $clean 'Local-Starter-0.1.0.zip'
$archive = [IO.Compression.ZipFile]::Open($zip, [IO.Compression.ZipArchiveMode]::Create)
try {
 foreach ($file in Get-ChildItem -LiteralPath $source -Recurse -File | Sort-Object FullName) {
  $relative = $file.FullName.Substring($source.Length).TrimStart('\').Replace('\','/')
  if ($relative -match '(?i)(^|/)(tests?|probes?)(/|\.)' -or $relative -match '(?i)(^|/)(integration_probe|probe)\.') { throw "Unexpected test file in production source: $relative" }
  [IO.Compression.ZipFileExtensions]::CreateEntryFromFile($archive, $file.FullName, ('mods-unpacked/Local-Starter/' + $relative)) | Out-Null
 }
} finally { $archive.Dispose() }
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
$hash = (Get-FileHash -Algorithm SHA256 -LiteralPath $zip).Hash
[IO.File]::WriteAllText((Join-Path $out 'SHA256.txt'), "$hash  clean/Local-Starter-0.1.0.zip`r`n", [Text.Encoding]::ASCII)
Write-Host "Package: $out"
Write-Host "SHA256: $hash"
