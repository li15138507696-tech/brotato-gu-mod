param(
    [switch]$BuildOnly,
    [string]$DataDirectory = 'tools\play-appdata'
)
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $MyInvocation.MyCommand.Path
$gameDir = 'D:\steam\steamapps\common\Brotato'
$originalPack = Join-Path $gameDir 'Brotato.pck'
$patchedPack = Join-Path $root 'tools\local-loader\Brotato-local.pck'
$steamProfile = Join-Path $root 'tools\local-loader\steam.tres'
$gdre = Join-Path $root 'tools\gdre\gdre_tools.exe'
$modDir = Join-Path $root 'mods-unpacked\Local-Starter'
$distDir = Join-Path $root 'dist\local-play'
$zip = Join-Path $distDir 'Local-Starter-0.1.0.zip'

$appDataPath = if ([System.IO.Path]::IsPathRooted($DataDirectory)) { $DataDirectory } else { Join-Path $root $DataDirectory }
$env:APPDATA = $appDataPath
$env:LOCALAPPDATA = Join-Path $root 'tools\play-localappdata'
$env:SteamAppId = '1942280'
$env:SteamGameId = '1942280'
New-Item -ItemType Directory -Force -Path $env:APPDATA,$env:LOCALAPPDATA,$distDir | Out-Null

if (-not (Test-Path -LiteralPath $originalPack)) { throw "Game pack missing: $originalPack" }
if (-not (Test-Path -LiteralPath $steamProfile)) { throw "Local loader profile missing: $steamProfile" }

if (-not (Test-Path -LiteralPath $patchedPack) -or
    (Get-Item -LiteralPath $patchedPack).LastWriteTimeUtc -lt (Get-Item -LiteralPath $originalPack).LastWriteTimeUtc -or
    (Get-Item -LiteralPath $patchedPack).LastWriteTimeUtc -lt (Get-Item -LiteralPath $steamProfile).LastWriteTimeUtc) {
    $patchArgs = @('--headless', "--pck-patch=$originalPack", "--output=$patchedPack", "--patch-file=$steamProfile=res://addons/mod_loader/options/profiles/steam.tres")
    $patch = Start-Process -FilePath $gdre -ArgumentList $patchArgs -WorkingDirectory (Split-Path $gdre) -WindowStyle Hidden -Wait -PassThru
    if ($patch.ExitCode -ne 0 -or -not (Test-Path -LiteralPath $patchedPack)) { throw 'Failed to build local test pack.' }
}

Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem
if (Test-Path -LiteralPath $zip) { Remove-Item -LiteralPath $zip -Force }
$archive = [System.IO.Compression.ZipFile]::Open($zip,[System.IO.Compression.ZipArchiveMode]::Create)
try {
    foreach ($source in Get-ChildItem -LiteralPath $modDir -File -Recurse) {
        $relative = $source.FullName.Substring($modDir.Length).TrimStart('\').Replace('\','/')
        [System.IO.Compression.ZipFileExtensions]::CreateEntryFromFile($archive,$source.FullName,"mods-unpacked/Local-Starter/$relative") | Out-Null
    }
} finally { $archive.Dispose() }

if ($BuildOnly) {
    Write-Host "Built local mod: $zip"
    return
}

$args = @('--main-pack', $patchedPack, "--mods-path=$($distDir.Replace('\','/'))")
Start-Process -FilePath (Join-Path $gameDir 'Brotato.exe') -ArgumentList $args -WorkingDirectory $gameDir
Write-Host "Started Brotato with local mod. Log: $env:APPDATA\Brotato\logs\modloader.log"
