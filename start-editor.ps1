$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $MyInvocation.MyCommand.Path
$env:APPDATA = Join-Path $root 'tools\appdata'
$env:LOCALAPPDATA = Join-Path $root 'tools\localappdata'

@('Godot', 'Godot\cache', 'Godot\projects', 'Godot\feature_profiles') | ForEach-Object {
    New-Item -ItemType Directory -Force -Path (Join-Path $env:APPDATA $_) | Out-Null
}
New-Item -ItemType Directory -Force -Path $env:LOCALAPPDATA | Out-Null

$editor = Join-Path $root 'tools\godotsteam\godotsteam.362.editor.win64.exe'
$project = Join-Path $root 'brotato-project'
Start-Process -FilePath $editor -ArgumentList @('--editor', '--path', $project) -WorkingDirectory $project
