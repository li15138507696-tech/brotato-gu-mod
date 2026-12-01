param([Parameter(Mandatory=$true)][string]$Frames,[Parameter(Mandatory=$true)][string]$Out)
$ErrorActionPreference='Stop'
Add-Type -AssemblyName PresentationCore
$files=@(Get-ChildItem -LiteralPath $Frames -Filter 'frame-*.png'|Sort-Object Name)
if($files.Count -lt 80){throw "Too few frames: $($files.Count)"}
$encoder=[System.Windows.Media.Imaging.GifBitmapEncoder]::new()
foreach($file in $files){
 $b=[System.Windows.Media.Imaging.BitmapImage]::new();$b.BeginInit();$b.CacheOption=[System.Windows.Media.Imaging.BitmapCacheOption]::OnLoad;$b.UriSource=[Uri]::new($file.FullName);$b.EndInit();$b.Freeze()
 $m=[System.Windows.Media.Imaging.BitmapMetadata]::new('gif');$m.SetQuery('/grctlext/Delay',[uint16]5)
 $encoder.Frames.Add([System.Windows.Media.Imaging.BitmapFrame]::Create($b,$null,$m,$null))
}
$stream=[IO.File]::Open((Join-Path $Out 'actual-trial.gif'),[IO.FileMode]::Create)
try{$encoder.Save($stream)}finally{$stream.Dispose()}
Copy-Item -LiteralPath $files[[int]($files.Count*0.30)].FullName -Destination (Join-Path $Out 'trial-stage.png') -Force
Write-Host "GIF frames=$($files.Count) 50ms"
