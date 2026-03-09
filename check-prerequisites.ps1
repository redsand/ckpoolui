# Check prerequisites for CKPool UI
# Run this before setting up the service

Write-Host "CKPool UI - Prerequisites Check" -ForegroundColor Cyan
Write-Host "===============================" -ForegroundColor Cyan
Write-Host ""

$AllGood = $true

# Check Node.js
Write-Host "Checking Node.js..." -NoNewline
$NodeVersion = node --version 2>$null
if ($NodeVersion) {
    $VersionNumber = $NodeVersion.TrimStart('v')
    $MajorVersion = [int]$VersionNumber.Split('.')[0]
    if ($MajorVersion -ge 18) {
        Write-Host " OK ($NodeVersion)" -ForegroundColor Green
    } else {
        Write-Host " WARNING - Node.js 18+ recommended (found $NodeVersion)" -ForegroundColor Yellow
    }
} else {
    Write-Host " FAILED - Node.js not found" -ForegroundColor Red
    Write-Host "  Please install Node.js 18+ from https://nodejs.org/" -ForegroundColor Red
    $AllGood = $false
}

# Check npm
Write-Host "Checking npm..." -NoNewline
$NpmVersion = npm --version 2>$null
if ($NpmVersion) {
    Write-Host " OK (v$NpmVersion)" -ForegroundColor Green
} else {
    Write-Host " FAILED - npm not found" -ForegroundColor Red
    $AllGood = $false
}

# Check server.js
Write-Host "Checking server.js..." -NoNewline
$ServerJsPath = "C:\Users\tshel\source\repos\ckpool_ui\server.js"
if (Test-Path $ServerJsPath) {
    Write-Host " OK" -ForegroundColor Green
} else {
    Write-Host " FAILED - server.js not found" -ForegroundColor Red
    $AllGood = $false
}

# Check config.json
Write-Host "Checking config.json..." -NoNewline
$ConfigPath = "C:\Users\tshel\source\repos\ckpool_ui\config.json"
if (Test-Path $ConfigPath) {
    try {
        $Config = Get-Content $ConfigPath -Raw | ConvertFrom-Json
        Write-Host " OK" -ForegroundColor Green

        # Validate config
        if (-not $Config.address) {
            Write-Host "  WARNING: No address configured in config.json" -ForegroundColor Yellow
        } else {
            Write-Host "  Address: $($Config.address)" -ForegroundColor Gray
        }

        if (-not $Config.intervalSeconds) {
            Write-Host "  Using default interval: 60 seconds" -ForegroundColor Gray
        } else {
            Write-Host "  Interval: $($Config.intervalSeconds) seconds" -ForegroundColor Gray
        }
    }
    catch {
        Write-Host " FAILED - Invalid JSON in config.json" -ForegroundColor Red
        Write-Host "  $_" -ForegroundColor Red
        $AllGood = $false
    }
} else {
    Write-Host " FAILED - config.json not found" -ForegroundColor Red
    $AllGood = $false
}

# Check public directory
Write-Host "Checking public directory..." -NoNewline
$PublicPath = "C:\Users\tshel\source\repos\ckpool_ui\public"
if (Test-Path $PublicPath) {
    $IndexFile = Join-Path $PublicPath "index.html"
    if (Test-Path $IndexFile) {
        Write-Host " OK" -ForegroundColor Green
    } else {
        Write-Host " WARNING - index.html not found" -ForegroundColor Yellow
    }
} else {
    Write-Host " FAILED - public directory not found" -ForegroundColor Red
    $AllGood = $false
}

# Check data directory
Write-Host "Checking data directory..." -NoNewline
$DataPath = "C:\Users\tshel\source\repos\ckpool_ui\data"
if (Test-Path $DataPath) {
    Write-Host " OK" -ForegroundColor Green
} else {
    Write-Host " CREATING" -ForegroundColor Yellow
    New-Item -ItemType Directory -Path $DataPath -Force | Out-Null
}

# Test if app can start
Write-Host "Testing application startup..." -NoNewline
try {
    $TestProcess = Start-Process node -ArgumentList $ServerJsPath -PassThru -WindowStyle Hidden
    Start-Sleep -Seconds 3

    if (-not $TestProcess.HasExited) {
        Write-Host " OK" -ForegroundColor Green
        Stop-Process -Id $TestProcess.Id -Force
    } else {
        Write-Host " WARNING - Process exited early" -ForegroundColor Yellow
    }
}
catch {
    Write-Host " WARNING - Could not test startup" -ForegroundColor Yellow
}

# Check port availability (default 3000)
Write-Host "Checking port 3000..." -NoNewline
$PortTest = Test-NetConnection -ComputerName localhost -Port 3000 -WarningAction SilentlyContinue
if ($PortTest.TcpTestSucceeded) {
    Write-Host " WARNING - Port 3000 is in use" -ForegroundColor Yellow
    Write-Host "  The app will fail to start or use a different port" -ForegroundColor Yellow
} else {
    Write-Host " OK" -ForegroundColor Green
}

Write-Host ""
if ($AllGood) {
    Write-Host "All checks passed! Ready to set up as a service." -ForegroundColor Green
    Write-Host ""
    Write-Host "Run one of these to set up:"
    Write-Host "  - node install-service.js    (node-windows method)"
    Write-Host "  - setup.bat                  (interactive menu)"
    Write-Host "  - setup-taskscheduler.ps1    (Task Scheduler method)"
    Write-Host "  - setup-nssm.ps1            (NSSM method)"
} else {
    Write-Host "Some checks failed. Please fix the issues above before continuing." -ForegroundColor Red
    exit 1
}
