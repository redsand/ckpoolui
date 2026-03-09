@echo off
:: This script starts the CKPool UI service with administrator privileges

:: Check if running as admin
net session >nul 2>&1
if %errorLevel% == 0 (
    echo Starting CKPool UI service...
    echo.
    schtasks /run /tn "CKPool UI"
    if %errorLevel% == 0 (
        echo.
        echo Service started successfully!
        timeout /t 3
        echo.
        echo Checking status...
        powershell -ExecutionPolicy Bypass -File "%~dp0manage-service.ps1" -Action status
    ) else (
        echo.
        echo Failed to start service. Error code: %errorLevel%
        echo The service might not be installed. Run setup-taskscheduler.ps1 as administrator first.
    )
    pause
) else (
    echo Requesting administrator privileges to start the service...
    powershell -Command "Start-Process '%~0' -Verb RunAs"
)
