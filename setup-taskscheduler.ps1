# Setup CKPool UI to run via Windows Task Scheduler
# This script creates a task that runs on system startup

$TaskName = "CKPool UI"
$TaskDescription = "CKPool metrics tracker and web UI"
$ScriptPath = "C:\Users\tshel\source\repos\ckpool_ui\server.js"
$WorkingDirectory = "C:\Users\tshel\source\repos\ckpool_ui"
$NodePath = (Get-Command node.exe).Source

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

# Create the scheduled task
Write-Host "Creating scheduled task '$TaskName'..."

$Action = New-ScheduledTaskAction `
    -Execute $NodePath `
    -Argument "`"$ScriptPath`"" `
    -WorkingDirectory $WorkingDirectory

$Trigger = New-ScheduledTaskTrigger `
    -AtStartup

$Settings = New-ScheduledTaskSettingsSet `
    -AllowStartIfOnBatteries `
    -DontStopIfGoingOnBatteries `
    -StartWhenAvailable `
    -RestartCount 3 `
    -RestartInterval (New-TimeSpan -Minutes 1)

$Principal = New-ScheduledTaskPrincipal `
    -UserId "NT AUTHORITY\SYSTEM" `
    -LogonType ServiceAccount `
    -RunLevel Highest

Register-ScheduledTask `
    -TaskName $TaskName `
    -Description $TaskDescription `
    -Action $Action `
    -Trigger $Trigger `
    -Settings $Settings `
    -Principal $Principal `
    -Force

# Enable the task
Enable-ScheduledTask -TaskName $TaskName

Write-Host "Task created successfully!" -ForegroundColor Green
Write-Host "The CKPool UI will start automatically on boot." -ForegroundColor Green
Write-Host ""
Write-Host "Manage the task:"
Write-Host "  - Start:    Start-ScheduledTask -TaskName '$TaskName'"
Write-Host "  - Stop:     Stop-ScheduledTask -TaskName '$TaskName'"
Write-Host "  - Status:   Get-ScheduledTask -TaskName '$TaskName'"
Write-Host "  - Remove:   Unregister-ScheduledTask -TaskName '$TaskName' -Confirm:`$false"
Write-Host ""
Write-Host "View logs in Event Viewer: Applications and Services Logs -> Microsoft -> Windows -> TaskScheduler -> Operational"
