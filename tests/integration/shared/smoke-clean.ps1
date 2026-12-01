param([Parameter(Mandatory=$true)][string]$Bundle)
$ErrorActionPreference = 'Stop'
$bundlePath = (Resolve-Path -LiteralPath $Bundle).Path
$game = 'D:\steam\steamapps\common\Brotato'
$root = (Resolve-Path (Join-Path $PSScriptRoot '../../..')).Path
$pack = Join-Path $root 'tools/local-loader/Brotato-local.pck'
$mods = Join-Path $bundlePath 'clean'
$stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
$env:APPDATA = Join-Path $bundlePath ('smoke-appdata-' + $stamp)
$env:LOCALAPPDATA = Join-Path $bundlePath ('smoke-localappdata-' + $stamp)
$env:SteamAppId = '1942280'
$env:SteamGameId = '1942280'
New-Item -ItemType Directory -Force $env:APPDATA, $env:LOCALAPPDATA | Out-Null
$arguments = @('--audio-driver', 'Dummy', '--main-pack', ('"' + $pack + '"'), ('"--mods-path=' + $mods.Replace('\','/') + '"'))
$p = Start-Process -FilePath (Join-Path $game 'Brotato.exe') -ArgumentList $arguments -WorkingDirectory $game -WindowStyle Hidden -PassThru
try {
    Start-Sleep -Seconds 15
    if ($p.HasExited) { throw "Clean game exited before startup check: $($p.ExitCode)" }
    $logDir = Join-Path $env:APPDATA 'Brotato/logs'
    $logs = @(Get-ChildItem -LiteralPath $logDir -Filter 'godot*.log' -File)
    $content = ($logs | Get-Content -Raw) -join "`n"
    if ($content -notmatch 'M1 registration ready') { throw "Registration marker missing: $logDir" }
    if ($content -match 'SCRIPT ERROR|Parse Error|Failed loading resource') { throw "Script or resource loading error: $logDir" }
    Write-Host "PASS clean startup; logs: $logDir"
} finally {
    if (-not $p.HasExited) {
        $null = $p.CloseMainWindow()
        if (-not $p.WaitForExit(5000)) { Stop-Process -Id $p.Id -Force; Write-Warning 'Clean smoke process required forced shutdown' }
    }
}
