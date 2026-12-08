@echo off
setlocal
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0export_build.ps1" -Target android_release %*
exit /b %ERRORLEVEL%
