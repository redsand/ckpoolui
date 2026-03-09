@echo off
setlocal

echo CKPool UI - Windows Service Setup
echo ===================================
echo.

:menu
echo Choose installation method:
echo 1. Use node-windows (requires Node.js, creates native Windows service)
echo 2. Use Task Scheduler (built-in Windows, simple and reliable)
echo 3. Use NSSM (requires download, very reliable)
echo 4. Exit
echo.
set /p choice="Enter your choice (1-4): "

if "%choice%"=="1" goto nodewindows
if "%choice%"=="2" goto taskscheduler
if "%choice%"=="3" goto nssm
if "%choice%"=="4" goto end
echo Invalid choice. Please try again.
echo.
goto menu

:nodewindows
echo.
echo Setting up with node-windows...
echo.
echo Step 1: Installing node-windows globally...
call npm install -g node-windows
if errorlevel 1 (
    echo Failed to install node-windows. Make sure Node.js is installed and npm is in PATH.
    pause
    goto end
)
echo.
echo Step 2: Installing service...
node install-service.js
if errorlevel 1 (
    echo Failed to install service. Check the error messages above.
    pause
    goto end
)
echo.
echo Setup complete! The service will start automatically on boot.
echo To manage: net start/stop "CKPool UI"
pause
goto end

:taskscheduler
echo.
echo Setting up with Task Scheduler...
echo.
echo Checking for PowerShell...powershell -Command "Set-ExecutionPolicy -ExecutionPolicy Bypass -Scope Process -Force" >nul 2>&1
powershell -ExecutionPolicy Bypass -File setup-taskscheduler.ps1
if errorlevel 1 (
    echo.
    echo Setup failed. Please check the error messages above.
    echo Make sure you run this as Administrator.
    pause
    goto end
)
echo.
echo Setup complete!
pause
goto end

:nssm
echo.
echo Setting up with NSSM...
echo.
echo Checking for PowerShell...powershell -Command "Set-ExecutionPolicy -ExecutionPolicy Bypass -Scope Process -Force" >nul 2>&1
powershell -ExecutionPolicy Bypass -File setup-nssm.ps1
if errorlevel 1 (
    echo.
    echo Setup failed. Please check the error messages above.
    echo Make sure you run this as Administrator.
    pause
    goto end
)
echo.
echo Setup complete!
pause
goto end

:end
echo.
echo Exiting setup.
endlocal
