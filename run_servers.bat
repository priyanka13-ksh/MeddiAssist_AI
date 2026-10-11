@echo off
echo =========================================================
echo Starting MedVision AI Backend and Web Servers...
echo =========================================================
echo.

start "MedVision FastAPI Backend" cmd /k "cd /d %~dp0backend && python -m uvicorn app.main:app --host 0.0.0.0 --port 8000 --reload"
start "MedVision Web App Server" cmd /k "cd /d %~dp0mobile\build\web && python -m http.server 3001 --bind 0.0.0.0"

echo.
echo Servers started successfully!
echo Backend: http://127.0.0.1:8000 (Local) | http://192.168.31.51:8000 (Network)
echo Web App: http://localhost:3001 (Local) | http://192.168.31.51:3001 (Phone)
echo =========================================================
pause
