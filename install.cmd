@echo off
rem Double-click this file to run the setup. It runs setup.ps1 for this one session only,
rem without changing your PowerShell security settings.
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0setup.ps1" %*
pause
