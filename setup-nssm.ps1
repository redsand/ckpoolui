# Setup CKPool UI using NSSM (Non-Sucking Service Manager)
# Download NSSM from: https://nssm.cc/download

param(
    [string]$NssmPath = "",
    [switch]$InstallNssm
)

$ServiceName = "CKPool UI"
$ScriptPath = "C:\Users\tshel\source\repos\ckpool_ui\server.js"
$WorkingDirectory = "C:\Users\tshel\source\repos\ckpool_ui"
$NodePath = (Get-Command node.exe -ErrorAction SilentlyContinue).Source

# Check if Node.js is installed
if (-not $NodePath) {
    Write-Error "Node.js is not installed or not in PATH. Please install Node.js 18+ first."
    exit 1
}

# Check if server.js exists
if (-not (Test-Path $ScriptPath)) {
    Write-Error "server.js not found at $ScriptPath"
    exit 1
}

# Find or install NSSM
if (-not $NssmPath) {
    # Try common locations
    $PossiblePaths = @(
        "C:\Program Files\NSSM\win64\nssm.exe",
        "C:\Program Files (x86)\NSSM\win64\nssm.exe",
        "C:\Windows\System32\nssm.exe",
        "$env:USERPROFILE\bin\nssm.exe"
    )

    foreach ($Path in $PossiblePaths) {
        if (Test-Path $Path) {
            $NssmPath = $Path
            break
        }
    }
}

# Download NSSM if requested
if (-not $NssmPath -and $InstallNssm) {
    Write-Host "Downloading NSSM..."
    $NssmZip = "$env:TEMP\nssm.zip"
    $NssmUrl = "https://nssm.cc/release/nssm-2.24.zip"

    try {
        Invoke-WebRequest -Uri $NssmUrl -OutFile $NssmZip -UseBasicParsing
        Expand-Archive -Path $NssmZip -DestinationPath "$env:TEMP\nssm" -Force

        # Copy to Program Files
        $NssmDir = "C:\Program Files\NSSM"
        if (-not (Test-Path $NssmDir)) {
            New-Item -ItemType Directory -Path $NssmDir -Force | Out-Null
        }

        # Use 64-bit version on 64-bit Windows
        $Arch = if ([Environment]::Is64BitOperatingSystem) { "win64" } else { "win32" }
        Copy-Item "$env:TEMP\nssm\nssm-2.24\$Arch\nssm.exe" -Destination "$NssmDir\nssm.exe"

        $NssmPath = "$NssmDir\nssm.exe"

        # Clean up
        Remove-Item $NssmZip -Force
        Remove-Item "$env:TEMP\nssm" -Recurse -Force

        Write-Host "NSSM installed to $NssmPath" -ForegroundColor Green
    }
    catch {
        Write-Error "Failed to download NSSM: $_"
        Write-Host "Please download NSSM manually from https://nssm.cc/download"
        exit 1
    }
}

if (-not $NssmPath -or -not (Test-Path $NssmPath)) {
    Write-Error "NSSM not found at $NssmPath"
    Write-Host "Please specify the path to nssm.exe with -NssmPath parameter"
    Write-Host "Or use -InstallNssm to download and install NSSM automatically"
    exit 1
}

# Stop service if it exists
$Service = Get-Service -Name $ServiceName -ErrorAction SilentlyContinue
if ($Service) {
    Write-Host "Stopping existing service..."
    Stop-Service -Name $ServiceName -Force

    Write-Host "Removing existing service..."
    & $NssmPath remove $ServiceName confirm
    Start-Sleep -Seconds 2
}

# Install the service
Write-Host "Installing service '$ServiceName' with NSSM..."

& $NssmPath install $ServiceName $NodePath "$ScriptPath"
& $NssmPath set $ServiceName AppDirectory "$WorkingDirectory"
& $NssmPath set $ServiceName Description "CKPool metrics tracker and web UI"
& $NssmPath set $ServiceName DisplayName "CKPool UI"
& $NssmPath set $ServiceName Start SERVICE_AUTO_START
& $NssmPath set $ServiceName Type SERVICE_WIN32_OWN_PROCESS
& $NssmPath set $ServiceName AppStdout "$WorkingDirectory\logs\service.out.log"
& $NssmPath set $ServiceName AppStderr "$WorkingDirectory\logs\service.err.log"
& $NssmPath set $ServiceName AppRotateFiles 1
& $NssmPath set $ServiceName AppRotateOnline 1
& $NssmPath set $ServiceName AppRotateSeconds 86400
& $NssmPath set $ServiceName AppRotateBytes 1048576

# Create logs directory if it doesn't exist
$LogsDir = "C:\Users\tshel\source\repos\ckpool_ui\logs"
if (-not (Test-Path $LogsDir)) {
    New-Item -ItemType Directory -Path $LogsDir -Force | Out-Null
}

# Start the service
Write-Host "Starting service..."
& $NssmPath start $ServiceName

Write-Host "Service installed and started successfully!" -ForegroundColor Green
Write-Host ""
Write-Host "Service details:"
Write-Host "  - Name:     $ServiceName"
Write-Host "  - Status:   Get-Service -Name '$ServiceName'"
Write-Host "  - Control:  Start-Service / Stop-Service -Name '$ServiceName'"
Write-Host "  - NSSM:     & '$NssmPath' edit $ServiceName"
Write-Host "  - Logs:     $LogsDir"
Write-Host ""
Write-Host "To uninstall: & '$NssmPath' remove $ServiceName confirm"
