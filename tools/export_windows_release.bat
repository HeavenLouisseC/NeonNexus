@echo off
setlocal
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0export_build.ps1" -Target windows_release %*
exit /b %ERRORLEVEL%
