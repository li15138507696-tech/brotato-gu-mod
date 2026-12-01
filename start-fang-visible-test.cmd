@echo off
setlocal
set "APPDATA=D:\daima\steam\tools\fang-killer-visible-appdata"
set "LOCALAPPDATA=D:\daima\steam\tools\fang-killer-visible-localappdata"
set "SteamAppId=1942280"
set "SteamGameId=1942280"

if not exist "D:\daima\steam\dist\local-play\Local-Starter-0.1.0.zip" (
    echo The Fang Yuan test package is missing.
    pause
    exit /b 1
)
if not exist "%APPDATA%" mkdir "%APPDATA%"
if not exist "%LOCALAPPDATA%" mkdir "%LOCALAPPDATA%"

start "Fang Yuan Test" /D "D:\steam\steamapps\common\Brotato" "D:\steam\steamapps\common\Brotato\Brotato.exe" --enable-mods --main-pack "D:\daima\steam\tools\local-loader\Brotato-local.pck" "--mods-path=D:/daima/steam/dist/local-play"
