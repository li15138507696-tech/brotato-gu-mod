param([Parameter(Mandatory=$true)][string]$Frames, [Parameter(Mandatory=$true)][string]$Out)
$ErrorActionPreference='Stop'
Add-Type -AssemblyName PresentationCore
New-Item -ItemType Directory -Force $Out | Out-Null
$files = @(Get-ChildItem -LiteralPath $Frames -Filter 'frame-*.png' | Sort-Object Name)
if ($files.Count -ne 105) { throw "Expected 105 frames, got $($files.Count)" }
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
@{11='01-stakes';28='02-discharge-one';46='03-discharge-two';64='04-discharge-three';80='05-overload';91='06-rupture';90='09-impact-flash';101='07-collapse';19='08-telegraph'}.GetEnumerator() | ForEach-Object {Copy-Item -LiteralPath $files[$_.Key].FullName -Destination (Join-Path $Out ($_.Value+'.png'))}
$decoder=[System.Windows.Media.Imaging.GifBitmapDecoder]::new([Uri]::new((Join-Path $Out 'lightning-preview.gif')),[System.Windows.Media.Imaging.BitmapCreateOptions]::None,[System.Windows.Media.Imaging.BitmapCacheOption]::OnLoad)
Write-Host "GIF frames=$($decoder.Frames.Count) dimensions=$($decoder.Frames[0].PixelWidth)x$($decoder.Frames[0].PixelHeight) delay=50ms"
Get-ChildItem -LiteralPath $Out -File | Select-Object Name,Length
