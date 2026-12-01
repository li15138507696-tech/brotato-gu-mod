@echo off
setlocal
set "APPDATA=D:\daima\steam\tools\ice-storm-visible-appdata"
set "LOCALAPPDATA=D:\daima\steam\tools\ice-storm-visible-localappdata"
set "SteamAppId=1942280"
set "SteamGameId=1942280"
start "Ice Storm Test" /D "D:\steam\steamapps\common\Brotato" "D:\steam\steamapps\common\Brotato\Brotato.exe" --enable-mods --main-pack "D:\daima\steam\tools\local-loader\Brotato-local.pck" "--mods-path=D:/daima/steam/dist/ice-playtest-hud-lock"
