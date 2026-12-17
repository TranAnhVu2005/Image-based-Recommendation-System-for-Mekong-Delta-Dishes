@echo off
chcp 65001 >nul
echo Starting Food AI Service (TSV2026-122) on http://127.0.0.1:8000 ...
where py >nul 2>&1
if %ERRORLEVEL%==0 (
    py -3.13 run_ai.py
) else (
    python run_ai.py
)
pause
