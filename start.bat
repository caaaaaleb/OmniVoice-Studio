@echo off
title OmniVoice Studio
echo OmniVoice Studio v0.2.7
echo.

set "PROJECT_DIR=%~dp0"
set "VENV_PYTHON=%PROJECT_DIR%.venv\Scripts\python.exe"
set "TAURI_EXE=%PROJECT_DIR%frontend\src-tauri\target\debug\omnivoice-studio.exe"

REM -- Check deps ---------------------------------------------------------
if not exist "%VENV_PYTHON%" (
    echo [ERROR] .venv not found. Run: uv sync
    pause
    exit /b 1
)

if not exist "%TAURI_EXE%" (
    echo [ERROR] Tauri exe not built. Run start-dev.bat first to build.
    pause
    exit /b 1
)

REM -- Kill old processes -------------------------------------------------
for /f "tokens=5" %%a in ('netstat -ano ^| findstr ":3900.*LISTENING" 2^>nul') do (
    taskkill /pid %%a /f >nul 2>&1
)
for /f "tokens=5" %%a in ('netstat -ano ^| findstr ":3901.*LISTENING" 2^>nul') do (
    taskkill /pid %%a /f >nul 2>&1
)

REM -- Start backend -------------------------------------------------------
echo [1/3] Starting backend on port 3900...
start "OmniVoice-Backend" "%VENV_PYTHON%" -m uvicorn main:app --app-dir "%PROJECT_DIR%backend" --host 127.0.0.1 --port 3900

echo [INFO] Waiting for backend...
:wait_be
curl.exe -s -o nul http://127.0.0.1:3900/health 2>nul
if errorlevel 1 ( ping 127.0.0.1 -n 2 >nul & goto :wait_be )

REM -- Start Vite ----------------------------------------------------------
echo [2/3] Starting Vite on port 3901...
start "OmniVoice-Vite" bun run --cwd "%PROJECT_DIR%frontend" dev

echo [INFO] Waiting for Vite...
:wait_vite
curl.exe -s -o nul http://127.0.0.1:3901 2>nul
if errorlevel 1 ( ping 127.0.0.1 -n 2 >nul & goto :wait_vite )

REM -- Launch Tauri --------------------------------------------------------
echo [3/3] Launching desktop app...
start "" "%TAURI_EXE%"

echo.
echo ========================================
echo   OmniVoice Studio is running
echo   Backend : http://127.0.0.1:3900
echo   Frontend: http://127.0.0.1:3901
echo ========================================
echo.
echo Press any key to stop all services.
pause >nul

REM -- Cleanup -------------------------------------------------------------
for %%p in (3900 3901) do (
    for /f "tokens=5" %%a in ('netstat -ano ^| findstr ":%%p.*LISTENING" 2^>nul') do (
        taskkill /pid %%a /f >nul 2>&1
    )
)
echo [INFO] Stopped.
pause
