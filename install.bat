@echo off
REM Installer - auto installs Python/torch/deps/models. Run once.
cd /d "%~dp0"
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0install.ps1"
