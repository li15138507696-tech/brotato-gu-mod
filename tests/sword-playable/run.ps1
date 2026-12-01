param([ValidateSet('controlled','natural','visible','smoke')][string]$Mode='visible',[int]$TimeoutSeconds=75,[string]$Label='',[ValidateRange(-1,3)][int]$Tier=-1)
$ErrorActionPreference='Stop'
$root=(Resolve-Path (Join-Path $PSScriptRoot '../..')).Path
$game='D:\steam\steamapps\common\Brotato'
$pack=Join-Path $root 'tools/local-loader/Brotato-local.pck'
$seed=Join-Path $root 'tools/shop-reload-fixed-appdata/Brotato'
$run=Join-Path $root ('tools/sword-playable-'+$Mode+'-'+[guid]::NewGuid().ToString('N'))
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
   $content=$original.Replace($marker,$marker+"`n`t"+'add_child(load("res://mods-unpacked/Local-Starter/sword/probe.gd").new())')
   $writer=[IO.StreamWriter]::new($archive.CreateEntry($entry).Open(),[Text.UTF8Encoding]::new($false))
   try{$writer.Write($content)}finally{$writer.Dispose()}
  }else{[IO.Compression.ZipFileExtensions]::CreateEntryFromFile($archive,$file.FullName,$entry)|Out-Null}
 }
 foreach($name in @('probe.gd','cast.gd','sword_entity.gd','weapon.gd','weapon.tscn','gu_body.gd','combo.gd','slash.gd','item_orbits.gd','item_data.gd','sharp_item.tres','sheath_item.tres','sharp_stat.tres')){[IO.Compression.ZipFileExtensions]::CreateEntryFromFile($archive,(Join-Path $PSScriptRoot $name),('mods-unpacked/Local-Starter/sword/'+$name))|Out-Null}
 foreach($name in @('flying_sword.png','whetstone_gu.png','scabbard_gu.png')){
  $asset=Join-Path $root ('tests/sword-playable/assets/'+$name)
  if(!(Test-Path -LiteralPath $asset)){throw "Missing diagnostic asset: $asset"}
  [IO.Compression.ZipFileExtensions]::CreateEntryFromFile($archive,$asset,('mods-unpacked/Local-Starter/sword-assets/'+$name))|Out-Null
 }
} finally{$archive.Dispose()}
$env:APPDATA=$app;$env:LOCALAPPDATA=$local;$env:SteamAppId='1942280';$env:SteamGameId='1942280';$env:SWORD_MODE=$Mode;$env:SWORD_TIER="$Tier"
$args=@('--audio-driver','Dummy','--main-pack',('"'+$pack+'"'),('"--mods-path='+$diag.Replace('\','/')+'"'))
Write-Host "Isolated test: $run"
$style=if($Mode -eq 'visible'){'Normal'}else{'Hidden'}
$proc=Start-Process -FilePath (Join-Path $game 'Brotato.exe') -ArgumentList $args -WorkingDirectory $game -WindowStyle $style -PassThru
if($Mode -eq 'visible'){Write-Host 'Move normally; the equipped diagnostic weapon attacks automatically. Appdata and mods are isolated.';return}
if(-not $proc.WaitForExit($TimeoutSeconds*1000)){Stop-Process -Id $proc.Id -Force;throw "Test timed out: $run"}
$trace=Join-Path $app ('Brotato/sword-'+$Mode+'.txt')
if(!(Test-Path $trace)){throw "Missing trace: $trace"}
Get-Content $trace
if($proc.ExitCode -ne 0 -or !(Select-String -Quiet -Path $trace -Pattern '^RESULT failures=0$') -or !(Select-String -Quiet -Path $trace -Pattern '^MASTER_MUTED True$')){throw "Test failed: $trace"}
if($Mode -eq 'natural') {
 $lines=Get-Content -LiteralPath $trace
 foreach($requirement in @(@('^LAUNCH ',2),@('^AUTO_RECALL ',6),@('^HIT .*phase=out ',1),@('^HIT .*phase=return ',1),@('^COMBO_PRIMED ',1),@('^LAUNCH .*empowered=True ',1))) {
  if(@($lines | Where-Object {$_ -match $requirement[0]}).Count -lt $requirement[1]){throw "Natural evidence missing $($requirement[0]): $trace"}
 }
}
$suffix=if($Label -ne ''){'-'+($Label -replace '[^a-zA-Z0-9_-]','')}else{''}
$outName=if($Label -in @('independent','entity','body','count','combo','wjgz','slim')){$Label+'-'+$Mode}else{'auto-'+$Mode+$suffix}
$out=Join-Path $root ('dist/sword-playable/'+$outName)
New-Item -ItemType Directory -Force $out|Out-Null
Copy-Item -LiteralPath $trace -Destination (Join-Path $out 'trace.txt') -Force
if($Mode -eq 'natural'){
 $frames=Join-Path $app 'Brotato/sword-frames'
 & (Join-Path $PSScriptRoot 'encode.ps1') -Frames $frames -Out $out
 foreach($still in @('ultimate-apex.png','ordinary.png')){Copy-Item -LiteralPath (Join-Path $frames $still) -Destination (Join-Path $out $still) -Force}
}
