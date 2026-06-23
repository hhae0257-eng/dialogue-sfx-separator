@echo off
REM Launch the browser GUI. Then open http://127.0.0.1:7860
cd /d "%~dp0"
chcp 65001 >nul
set PYTHONIOENCODING=utf-8
call venv\Scripts\activate.bat
python webUI.py
pause
