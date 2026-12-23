@echo off
rem Same as Play-Windows.bat, but keeps ALL game data (saves, imported disc / ROM caches,
rem logs) on drive D: instead of C:\Users\<you>\AppData\Roaming\LOVE.
rem LOVE puts its save folder under %APPDATA%\LOVE\<identity>, so pointing APPDATA at D:
rem for this process moves everything the game writes. Change DATA below to use another folder.
set "DATA=D:\Gen2RecompData"
if not exist "%DATA%" mkdir "%DATA%"
set "APPDATA=%DATA%"
call "%~dp0Play-Windows.bat"
