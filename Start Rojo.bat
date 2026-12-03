@echo off
rem Double-click to start the Rojo server for Roll an Egg, then press Connect in Studio's Rojo plugin.
rem Leave this window open while you work; closing it stops the sync.
rem Rojo 7.7.1 sometimes crashes when it hears that a file was deleted from a folder it can no longer find
rem ("NotFound" in src\change_processor.rs, line 179). It is a Rojo bug, so this window starts Rojo again by itself.
rem If Rojo stops within 15 seconds of starting (the port is taken, the project file is broken), it waits for you instead.
title Rojo - Roll an Egg
cd /d "%~dp0"
echo Starting Rojo for Roll an Egg...
echo In Studio, press Connect in the Rojo plugin. Close this window to stop syncing.

:serve
echo.
for /f %%s in ('powershell -NoProfile -Command "[DateTimeOffset]::Now.ToUnixTimeSeconds()"') do set started=%%s
rojo serve
for /f %%s in ('powershell -NoProfile -Command "[DateTimeOffset]::Now.ToUnixTimeSeconds()"') do set stopped=%%s
set /a ran=stopped-started
if %ran% LSS 15 goto failed
echo.
echo Rojo crashed (a known Rojo bug, nothing wrong with the game). Starting it again in 3 seconds...
echo When it is back, press Connect in Studio's Rojo plugin again.
timeout /t 3 /nobreak >nul
goto serve

:failed
echo.
echo Rojo stopped right after starting. If you see an error above, show it to Claude.
echo Is another Rojo window already open? Then use that one and close this one.
pause
