param([Parameter(Mandatory=$true)][string]$Frames, [Parameter(Mandatory=$true)][string]$Out)
$ErrorActionPreference='Stop'
Add-Type -AssemblyName PresentationCore
New-Item -ItemType Directory -Force $Out | Out-Null
$files = @(Get-ChildItem -LiteralPath $Frames -Filter 'frame-*.png' | Sort-Object Name)
if ($files.Count -ne 91) { throw "Expected 91 frames, got $($files.Count)" }
$encoder=[System.Windows.Media.Imaging.GifBitmapEncoder]::new()
foreach ($file in $files) {
  $bitmap=[System.Windows.Media.Imaging.BitmapImage]::new()
  $bitmap.BeginInit(); $bitmap.CacheOption=[System.Windows.Media.Imaging.BitmapCacheOption]::OnLoad; $bitmap.UriSource=[Uri]::new($file.FullName); $bitmap.EndInit(); $bitmap.Freeze()
  $metadata=[System.Windows.Media.Imaging.BitmapMetadata]::new('gif')
  $metadata.SetQuery('/grctlext/Delay',[uint16]5)
  $encoder.Frames.Add([System.Windows.Media.Imaging.BitmapFrame]::Create($bitmap,$null,$metadata,$null))
}
$stream=[IO.File]::Open((Join-Path $Out 'lightning-preview.gif'),[IO.FileMode]::Create)
try {$encoder.Save($stream)} finally {$stream.Dispose()}
@{12='01-rise';30='02-circling';48='03-crossing';62='04-charge';68='05-impact';78='06-corona';86='07-afterglow'}.GetEnumerator() | ForEach-Object {Copy-Item -LiteralPath $files[$_.Key].FullName -Destination (Join-Path $Out ($_.Value+'.png'))}
$decoder=[System.Windows.Media.Imaging.GifBitmapDecoder]::new([Uri]::new((Join-Path $Out 'lightning-preview.gif')),[System.Windows.Media.Imaging.BitmapCreateOptions]::None,[System.Windows.Media.Imaging.BitmapCacheOption]::OnLoad)
Write-Host "GIF frames=$($decoder.Frames.Count) dimensions=$($decoder.Frames[0].PixelWidth)x$($decoder.Frames[0].PixelHeight) delay=50ms"
Get-ChildItem -LiteralPath $Out -File | Select-Object Name,Length
