@echo off
REM Start Here - double-click this file. Installs on first run, then shows menu.
cd /d "%~dp0"
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0start.ps1"
