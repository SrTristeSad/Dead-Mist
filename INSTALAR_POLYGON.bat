@echo off
setlocal
cd /d "%~dp0"
powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -File "%~dp0tools\instalar_polygon.ps1" %*
set "RESULT=%ERRORLEVEL%"
pause
exit /b %RESULT%
