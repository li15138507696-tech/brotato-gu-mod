param([int]$TimeoutSeconds = 90, [switch]$Lifecycle)
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path (Join-Path $PSScriptRoot '../../..')).Path
$game = 'D:\steam\steamapps\common\Brotato'
$pack = Join-Path $root 'tools/local-loader/Brotato-local.pck'
$seed = Join-Path $root 'tools/shop-reload-fixed-appdata/Brotato'
$run = Join-Path $root ('tools/sword-integration-' + [guid]::NewGuid().ToString('N'))
$diag = Join-Path $run 'diagnostic'
$app = Join-Path $run 'appdata'
$local = Join-Path $run 'localappdata'
foreach ($path in @($pack, $seed, (Join-Path $game 'Brotato.exe'))) {
    if (!(Test-Path -LiteralPath $path)) { throw "Missing: $path" }
}
New-Item -ItemType Directory -Force $diag, $app, $local | Out-Null
Copy-Item -LiteralPath $seed -Destination $app -Recurse
Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem
$source = Join-Path $root 'mods-unpacked/Local-Starter'
$zip = Join-Path $diag 'Local-Starter-0.1.0.zip'
$archive = [IO.Compression.ZipFile]::Open($zip, [IO.Compression.ZipArchiveMode]::Create)
try {
    foreach ($file in Get-ChildItem -LiteralPath $source -File -Recurse) {
        $relative = $file.FullName.Substring($source.Length).TrimStart('\').Replace('\', '/')
        $entry = 'mods-unpacked/Local-Starter/' + $relative
        if ($relative -eq 'mod_main.gd') {
            $original = [IO.File]::ReadAllText($file.FullName)
            $marker = 'ItemService.invalidate_weapons_cache()'
            if (($original.Split(@($marker), [StringSplitOptions]::None).Count - 1) -ne 1) { throw 'Registration marker not unique' }
            if ($original.Contains('paths/sword/register.gd')) {
                $injection = @'
add_child(load("res://mods-unpacked/Local-Starter/paths/sword/integration_probe.gd").new())
	
'@
            } else {
                $injection = @'
var sword_registry = load("res://mods-unpacked/Local-Starter/paths/sword/register.gd")
	sword_registry.register_content(item_set)
	for sword_index in range(1, 5):
		load("res://mods-unpacked/Local-Starter/paths/sword/weapon_%d.tres" % sword_index)._generate_hashes()
	for sword_name in ["sharp_item.tres", "sheath_item.tres"]:
		load("res://mods-unpacked/Local-Starter/paths/sword/" + sword_name)._generate_hashes()
	add_child(sword_registry.create_runtime())
	add_child(load("res://mods-unpacked/Local-Starter/paths/sword/integration_probe.gd").new())
	
'@
            }
            $content = $original.Replace($marker, $injection + $marker)
            $writer = [IO.StreamWriter]::new($archive.CreateEntry($entry).Open(), [Text.UTF8Encoding]::new($false))
            try { $writer.Write($content) } finally { $writer.Dispose() }
        } else {
            [IO.Compression.ZipFileExtensions]::CreateEntryFromFile($archive, $file.FullName, $entry) | Out-Null
        }
    }
    $probeName = if ($Lifecycle) { 'lifecycle_probe.gd' } else { 'probe.gd' }
    [IO.Compression.ZipFileExtensions]::CreateEntryFromFile($archive, (Join-Path $PSScriptRoot $probeName), 'mods-unpacked/Local-Starter/paths/sword/integration_probe.gd') | Out-Null
} finally { $archive.Dispose() }
$env:APPDATA = $app
$env:LOCALAPPDATA = $local
$env:SteamAppId = '1942280'
$env:SteamGameId = '1942280'
$env:SWORD_MODE = 'controlled'
$arguments = @('--audio-driver', 'Dummy', '--main-pack', ('"' + $pack + '"'), ('"--mods-path=' + $diag.Replace('\', '/') + '"'))
Write-Host "Isolated test: $run"
if ($Lifecycle) { $phases = @('save', 'restore') } else { $phases = @('controlled') }
foreach ($phase in $phases) {
    $env:SWORD_PHASE = $phase
    $process = Start-Process -FilePath (Join-Path $game 'Brotato.exe') -ArgumentList $arguments -WorkingDirectory $game -WindowStyle Hidden -PassThru
    if (-not $process.WaitForExit($TimeoutSeconds * 1000)) {
        Stop-Process -Id $process.Id -Force
        throw "Test timed out: $run"
    }
    $traceName = if ($Lifecycle) { "sword-lifecycle-$phase.txt" } else { 'sword-controlled.txt' }
    $trace = Join-Path $app ('Brotato/' + $traceName)
    if (!(Test-Path -LiteralPath $trace)) { throw "Missing trace: $trace" }
    Get-Content -LiteralPath $trace
    if ($process.ExitCode -ne 0 -or !(Select-String -Quiet -Path $trace -Pattern '^RESULT failures=0$') -or !(Select-String -Quiet -Path $trace -Pattern '^MASTER_MUTED True$')) {
        throw "Test failed: $trace"
    }
}
