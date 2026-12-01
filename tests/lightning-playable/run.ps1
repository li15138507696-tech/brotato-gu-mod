param([ValidateSet('controlled','natural','visible','smoke')][string]$Mode='visible',[int]$TimeoutSeconds=75,[string]$Label='')
$ErrorActionPreference='Stop'
$root=(Resolve-Path (Join-Path $PSScriptRoot '../..')).Path
$game='D:\steam\steamapps\common\Brotato'
$pack=Join-Path $root 'tools/local-loader/Brotato-local.pck'
$seed=Join-Path $root 'tools/shop-reload-fixed-appdata/Brotato'
$run=Join-Path $root ('tools/thunder-playable-'+$Mode+'-'+[guid]::NewGuid().ToString('N'))
$diag=Join-Path $run 'diagnostic';$app=Join-Path $run 'appdata';$local=Join-Path $run 'localappdata'
foreach($p in @($pack,$seed,(Join-Path $game 'Brotato.exe'))) {if(!(Test-Path -LiteralPath $p)){throw "Missing: $p"}}
New-Item -ItemType Directory -Force $diag,$app,$local | Out-Null
Copy-Item -LiteralPath $seed -Destination $app -Recurse
Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem
$source=Join-Path $root 'mods-unpacked/Local-Starter'
$zip=Join-Path $diag 'Local-Starter-0.1.0.zip'
$archive=[IO.Compression.ZipFile]::Open($zip,[IO.Compression.ZipArchiveMode]::Create)
try {
 foreach($file in Get-ChildItem -LiteralPath $source -File -Recurse) {
  $relative=$file.FullName.Substring($source.Length).TrimStart('\').Replace('\','/')
  $entry='mods-unpacked/Local-Starter/'+$relative
  if($relative -eq 'mod_main.gd') {
   $original=[IO.File]::ReadAllText($file.FullName);$marker='FANG_LOCALIZATION.register()'
   if(($original.Split(@($marker),[StringSplitOptions]::None).Count-1) -ne 1){throw 'Injection marker not unique'}
   $content=$original.Replace($marker,$marker+"`n`t"+'add_child(load("res://mods-unpacked/Local-Starter/playable/probe.gd").new())')
   $writer=[IO.StreamWriter]::new($archive.CreateEntry($entry).Open(),[Text.UTF8Encoding]::new($false))
   try{$writer.Write($content)}finally{$writer.Dispose()}
  }else{[IO.Compression.ZipFileExtensions]::CreateEntryFromFile($archive,$file.FullName,$entry)|Out-Null}
 }
 foreach($name in @('probe.gd','cast.gd','visual.gd')){[IO.Compression.ZipFileExtensions]::CreateEntryFromFile($archive,(Join-Path $PSScriptRoot $name),('mods-unpacked/Local-Starter/playable/'+$name))|Out-Null}
 foreach($name in @('thunder_stake.png','rail_discharge.png')){[IO.Compression.ZipFileExtensions]::CreateEntryFromFile($archive,(Join-Path $root ('tests/lightning-preview/assets/'+$name)),('mods-unpacked/Local-Starter/preview-assets/'+$name))|Out-Null}
} finally{$archive.Dispose()}
$env:APPDATA=$app;$env:LOCALAPPDATA=$local;$env:SteamAppId='1942280';$env:SteamGameId='1942280';$env:THUNDER_PLAY_MODE=$Mode
$args=@('--audio-driver','Dummy','--main-pack',('"'+$pack+'"'),('"--mods-path='+$diag.Replace('\','/')+'"'))
Write-Host "Isolated test: $run"
$style=if($Mode -eq 'visible'){'Normal'}else{'Hidden'}
$proc=Start-Process -FilePath (Join-Path $game 'Brotato.exe') -ArgumentList $args -WorkingDirectory $game -WindowStyle $style -PassThru
if($Mode -eq 'visible'){Write-Host 'F8 casts in battle; appdata and mods are isolated.';return}
if(-not $proc.WaitForExit($TimeoutSeconds*1000)){Stop-Process -Id $proc.Id -Force;throw "Test timed out: $run"}
$trace=Join-Path $app ('Brotato/thunder-playable-'+$Mode+'.txt')
if(!(Test-Path $trace)){throw "Missing trace: $trace"}
Get-Content $trace
if($proc.ExitCode -ne 0 -or !(Select-String -Quiet -Path $trace -Pattern '^RESULT failures=0$') -or !(Select-String -Quiet -Path $trace -Pattern '^MASTER_MUTED True$')){throw "Test failed: $trace"}
if($Mode -eq 'smoke' -and !(Select-String -Quiet -Path $trace -SimpleMatch 'PASS hidden_launcher_start_and_f8')){throw 'Launcher smoke test failed'}
if($Mode -eq 'controlled'){
 foreach($name in @('f8_test_trigger','anchors_world_fixed_player_moved','prewarm_and_gap_no_hit','charmed_excluded','rail_one_once','next_rail_rehit_shared_endpoint','finale_once','native_damage_three_times_12','corrupted_tree_excluded')){
  if(!(Select-String -Quiet -Path $trace -SimpleMatch ("PASS "+$name))){throw "Missing assertion: $name"}
 }
}
$suffix=if($Label -ne ''){'-'+($Label -replace '[^a-zA-Z0-9_-]','')}else{''}
$out=Join-Path $root ('dist/lightning-playable/'+$Mode+$suffix)
New-Item -ItemType Directory -Force $out|Out-Null
Copy-Item -LiteralPath $trace -Destination (Join-Path $out 'trace.txt') -Force
if($Mode -eq 'natural'){
 $frames=Join-Path $app 'Brotato/thunder-playable-frames'
 & (Join-Path $PSScriptRoot 'encode.ps1') -Frames $frames -Out $out
}
