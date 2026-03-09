# CKPool UI Service Management Script
param(
    [Parameter(Mandatory=$true)]
    [ValidateSet("status","start","stop","restart","install","uninstall")]
    [string]$Action
)

$ServiceName = "CKPool UI"

switch ($Action) {
    "status" {
        $Service = Get-Service -Name $ServiceName -ErrorAction SilentlyContinue
        if ($Service) {
            Write-Host "Service: $ServiceName" -ForegroundColor Cyan
            Write-Host "Status:  $($Service.Status)" -ForegroundColor $(if ($Service.Status -eq 'Running') { 'Green' } else { 'Red' })
            Write-Host "Start:   $($Service.StartType)" -ForegroundColor Gray

            # Check if web UI is accessible
            Write-Host ""
            Write-Host "Checking web UI..." -NoNewline
            try {
                $Response = Invoke-WebRequest -Uri "http://localhost:3000/api/health" -UseBasicParsing -TimeoutSec 5
                if ($Response.StatusCode -eq 200) {
                    Write-Host " OK" -ForegroundColor Green
                    Write-Host "URL:     http://localhost:3000" -ForegroundColor Green
                } else {
                    Write-Host " Warning (HTTP $($Response.StatusCode))" -ForegroundColor Yellow
                }
            }
            catch {
                Write-Host " Not responding" -ForegroundColor Yellow
            }

            # Show recent errors from logs if available
            $LogFile = "C:\Users\tshel\source\repos\ckpool_ui\logs\service.err.log"
            if (Test-Path $LogFile) {
                Write-Host ""
                Write-Host "Recent errors (last 5 lines):" -ForegroundColor Yellow
                Get-Content $LogFile -Tail 5 | ForEach-Object {
                    Write-Host "  $_" -ForegroundColor Red
                }
            }
        } else {
            # Check for scheduled task
            $Task = Get-ScheduledTask -TaskName $ServiceName -ErrorAction SilentlyContinue
            if ($Task) {
                Write-Host "Scheduled Task: $ServiceName" -ForegroundColor Cyan
                Write-Host "Status: $($Task.State)" -ForegroundColor $(if ($Task.State -eq 'Ready') { 'Green' } else { 'Red' })
                Write-Host ""
                Write-Host "Note: This is a scheduled task, not a Windows service." -ForegroundColor Yellow
                Write-Host "Use Task Scheduler to manage this task." -ForegroundColor Yellow
            } else {
                Write-Host "Service not found" -ForegroundColor Red
                Write-Host ""
                Write-Host "To install the service, run:"
                Write-Host "  - node install-service.js" -ForegroundColor Green
                Write-Host "  - setup.bat" -ForegroundColor Green
            }
        }
    }

    "start" {
        $Service = Get-Service -Name $ServiceName -ErrorAction SilentlyContinue
        if ($Service) {
            if ($Service.Status -eq 'Running') {
                Write-Host "Service is already running" -ForegroundColor Yellow
            } else {
                Write-Host "Starting service..." -NoNewline
                Start-Service -Name $ServiceName
                Start-Sleep -Seconds 2
                $Service.Refresh()
                if ($Service.Status -eq 'Running') {
                    Write-Host " OK" -ForegroundColor Green
                } else {
                    Write-Host " Failed" -ForegroundColor Red
                }
            }
        } else {
            Write-Error "Service not found. Install it first with: node install-service.js"
        }
    }

    "stop" {
        $Service = Get-Service -Name $ServiceName -ErrorAction SilentlyContinue
        if ($Service) {
            if ($Service.Status -eq 'Stopped') {
                Write-Host "Service is already stopped" -ForegroundColor Yellow
            } else {
                Write-Host "Stopping service..." -NoNewline
                Stop-Service -Name $ServiceName
                Start-Sleep -Seconds 2
                $Service.Refresh()
                if ($Service.Status -eq 'Stopped') {
                    Write-Host " OK" -ForegroundColor Green
                } else {
                    Write-Host " Failed" -ForegroundColor Red
                }
            }
        } else {
            Write-Error "Service not found"
        }
    }

    "restart" {
        & $PSCommandPath -Action stop
        Start-Sleep -Seconds 3
        & $PSCommandPath -Action start
    }

    "install" {
        if (Get-Service -Name $ServiceName -ErrorAction SilentlyContinue) {
            Write-Warning "Service already exists. Run with 'uninstall' first if you want to reinstall."
        } else {
            Write-Host "Installing service..."
            if (Test-Path "$PSScriptRoot\install-service.js") {
                node "$PSScriptRoot\install-service.js"
            } else {
                Write-Error "install-service.js not found"
            }
        }
    }

    "uninstall" {
        $Service = Get-Service -Name $ServiceName -ErrorAction SilentlyContinue
        if ($Service) {
            Write-Host "Uninstalling service..."
            if (Test-Path "$PSScriptRoot\uninstall-service.js") {
                node "$PSScriptRoot\uninstall-service.js"
            } else {
                Write-Error "uninstall-service.js not found"
            }
        } else {
            Write-Error "Service not found"
        }
    }
}

Write-Host ""
Write-Host "Tip: Run 'manage-service.ps1 -Action status' to check service status"
