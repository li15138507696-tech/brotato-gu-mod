param([Parameter(Mandatory=$true)][string]$Frames, [Parameter(Mandatory=$true)][string]$Out)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName PresentationCore
$files = @(Get-ChildItem -LiteralPath $Frames -Filter 'frame-*.png' | Sort-Object Name)
if ($files.Count -ne 40) { throw "Expected 40 frames, got $($files.Count)" }
Copy-Item -LiteralPath $files[12].FullName -Destination (Join-Path $Out 'outgoing.png')
Copy-Item -LiteralPath $files[29].FullName -Destination (Join-Path $Out 'return.png')
$encoder = [System.Windows.Media.Imaging.GifBitmapEncoder]::new()
foreach ($file in $files) {
 $bitmap = [System.Windows.Media.Imaging.BitmapImage]::new()
 $bitmap.BeginInit()
 $bitmap.CacheOption = [System.Windows.Media.Imaging.BitmapCacheOption]::OnLoad
 $bitmap.DecodePixelWidth = 1280
 $bitmap.UriSource = [Uri]::new($file.FullName)
 $bitmap.EndInit()
 $metadata = [System.Windows.Media.Imaging.BitmapMetadata]::new('gif')
 $metadata.SetQuery('/grctlext/Delay', [uint16]5)
 $encoder.Frames.Add([System.Windows.Media.Imaging.BitmapFrame]::Create($bitmap, $null, $metadata, $null))
}
$stream = [IO.File]::Open((Join-Path $Out 'tide.gif'), [IO.FileMode]::Create)
try { $encoder.Save($stream) } finally { $stream.Dispose() }
$decoder = [System.Windows.Media.Imaging.GifBitmapDecoder]::new([Uri]::new((Join-Path $Out 'tide.gif')), [System.Windows.Media.Imaging.BitmapCreateOptions]::None, [System.Windows.Media.Imaging.BitmapCacheOption]::OnLoad)
if ($decoder.Frames.Count -ne 40) { throw 'GIF frame count mismatch' }
Write-Host "GIF frames=$($decoder.Frames.Count) delay=50ms size=$($decoder.Frames[0].PixelWidth)x$($decoder.Frames[0].PixelHeight)"
