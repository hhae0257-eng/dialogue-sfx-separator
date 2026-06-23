@echo off
REM Build a clean shareable zip (excludes venv/models/temp).
cd /d "%~dp0"
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0make_package.ps1"
