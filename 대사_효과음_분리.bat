@echo off
REM Drag and drop a video/audio file onto this icon.
cd /d "%~dp0"
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0sep_dialogue.ps1" %*
