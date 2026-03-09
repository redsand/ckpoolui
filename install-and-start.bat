@echo off
echo ====================================================
echo CKPool UI - Install and Start Service
echo ====================================================
echo.

:checkAdmin
net session >nul 2>&1
if %errorLevel% == 0 (
    goto :installService
) else (
    echo This script needs administrator privileges.
    echo A UAC prompt will appear...
    echo.
    powershell -Command "Start-Process '%~0' -Verb RunAs"
    exit /b
)

:installService
echo Checking if service is already installed...
schtasks /query /tn "CKPool UI" >nul 2>&1
if %errorLevel% == 0 (
    echo Service is already installed.
    goto :startService
)

echo Installing CKPool UI as a scheduled task...
echo.
powershell -ExecutionPolicy Bypass -File "%~dp0setup-taskscheduler.ps1"
if %errorLevel% neq 0 (
    echo.
    echo ERROR: Failed to install service.
    pause
    exit /b 1
)

:startService
echo.
echo Starting the CKPool UI service...
schtasks /run /tn "CKPool UI"
if %errorLevel% == 0 (
    echo.
    echo ====================================================
    echo SUCCESS! CKPool UI is now running as a service.
    echo ====================================================
    echo.
    echo It will automatically start when Windows boots.
    echo.
    timeout /t 5
    echo.
    echo Checking service status...
    powershell -ExecutionPolicy Bypass -File "%~dp0manage-service.ps1" -Action status
) else (
    echo.
    echo ERROR: Failed to start service. Error code: %errorLevel%
)

pause
