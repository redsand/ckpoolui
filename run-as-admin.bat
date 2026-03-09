@echo off
:: This script will self-elevate to run with administrator privileges

:: Check if running as admin
net session >nul 2>&1
if %errorLevel% == 0 (
    echo Running with administrator privileges...
    echo.
    powershell -ExecutionPolicy Bypass -File "%~dp0setup-taskscheduler.ps1"
    echo.
    echo Setup complete! Press any key to check status...
    pause >nul
    powershell -ExecutionPolicy Bypass -File "%~dp0manage-service.ps1" -Action status
) else (
    echo Requesting administrator privileges...
    echo.
    powershell -Command "Start-Process '%~0' -Verb RunAs"
)
