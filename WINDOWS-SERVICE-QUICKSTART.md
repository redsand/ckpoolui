# Quick Start: Windows Service Setup

## Recommended Method: Task Scheduler (Easiest)

This method uses built-in Windows tools and requires no additional downloads.

### Prerequisites
- Node.js 18+ installed
- Application in `C:\Users\tshel\source\repos\ckpool_ui\`
- Valid `config.json` with your CKPool address

### Setup Steps

1. **Run as Administrator**: Right-click PowerShell and select "Run as Administrator"

2. **Check prerequisites**:
```powershell
.\check-prerequisites.ps1
```

3. **Install as scheduled task**:
```powershell
powershell -ExecutionPolicy Bypass -File setup-taskscheduler.ps1
```

4. **Verify the service is running**:
```powershell
.\manage-service.ps1 -Action status
```

That's it! The application will now start automatically when Windows boots.

### Management Commands

```powershell
# Check status
.\manage-service.ps1 -Action status

# Start manually
.\manage-service.ps1 -Action start

# Stop
.\manage-service.ps1 -Action stop

# Restart
.\manage-service.ps1 -Action restart

# View logs
Get-Content C:\Users\tshel\source\repos\ckpool_ui\data\metrics.jsonl -Tail 10
```

## Alternative Methods

### Method 2: node-windows (Native Service)

Requires Node.js package but creates a true Windows service.

```powershell
# Install node-windows globally
npm install -g node-windows

# Install service
node install-service.js

# Manage service
net start "CKPool UI"
net stop "CKPool UI"
```

### Method 3: NSSM (Most Reliable)

Best for production environments. Requires downloading NSSM.

```powershell
# Install NSSM
powershell -ExecutionPolicy Bypass -File setup-nssm.ps1 -InstallNssm

# Or if NSSM is already installed
powershell -ExecutionPolicy Bypass -File setup-nssm.ps1 -NssmPath "C:\Path\To\nssm.exe"
```

### Method 4: Interactive Setup

Run the batch file for an interactive menu:

```cmd
setup.bat
```

## Testing the Installation

After setup, test these URLs:

- Web UI: http://localhost:3000
- Health check: http://localhost:3000/api/health
- Metrics API: http://localhost:3000/api/metrics

## Troubleshooting

### Service fails to start
1. Check Node.js is in system PATH: `node --version`
2. Verify config.json is valid JSON
3. Check logs in Event Viewer → Windows Logs → Application
4. Test manual start: `node server.js`

### Port 3000 in use
1. Find what's using it: `netstat -ano | findstr :3000`
2. Change port in environment: `setx PORT "3001" /M`
3. Restart the service

### Permission issues
1. Run setup as Administrator
2. Check service runs as Local System or appropriate user
3. Verify directory permissions: `icacls C:\Users\tshel\source\repos\ckpool_ui`

### Network access issues
1. Check Windows Firewall: `Get-NetFirewallRule -DisplayName "CKPool UI"`
2. Add firewall rule if needed:
```powershell
New-NetFirewallRule -DisplayName "CKPool UI" -Direction Inbound -Protocol TCP -LocalPort 3000 -Action Allow
```

## Uninstalling

### For Task Scheduler method:
```powershell
Unregister-ScheduledTask -TaskName "CKPool UI" -Confirm:$false
```

### For node-windows method:
```cmd
node uninstall-service.js
```

### For NSSM method:
```cmd
nssm remove "CKPool UI" confirm
```

## Production Tips

1. **Use environment variables for configuration:**
```powershell
setx CKPOOL_ADDRESS "your-address" /M
setx CKPOOL_INTERVAL "60" /M
```

2. **Set up log rotation** (NSSM does this automatically)

3. **Monitor the service**:
```powershell
# Check every 5 minutes
Register-ScheduledJob -Name "Monitor CKPool UI" -ScriptBlock {
    $status = (Get-Service "CKPool UI").Status
    if ($status -ne 'Running') {
        Send-MailMessage -To admin@example.com -From monitor@example.com -Subject "CKPool UI Service Down" -Body "Service status: $status"
    }
} -Trigger (New-JobTrigger -Once -At (Get-Date) -RepetitionInterval (New-TimeSpan -Minutes 5) -RepetitionDuration ([TimeSpan]::MaxValue))
```

4. **Backup data**:
```powershell
# Schedule daily backup of metrics
copy "C:\Users\tshel\source\repos\ckpool_ui\data\metrics.jsonl" "C:\Backups\ckpool-metrics-$(Get-Date -Format yyyyMMdd).jsonl"
```

## Getting Help

- Check the README.md for detailed documentation
- Review server logs in the logs directory (NSSM method)
- Use Event Viewer for Windows service errors
- Test API endpoints: `curl http://localhost:3000/api/health`

## Security Considerations

1. **For public/internet access:**
   - Use a reverse proxy with SSL (nginx, IIS)
   - Implement authentication
   - Consider VPN access only

2. **Firewall configuration:**
   - Restrict access to trusted IPs if possible
   - Use Windows Firewall to control inbound connections

3. **Service account:**
   - Don't run as Administrator unless necessary
   - Create a dedicated service account with minimal permissions

4. **Keep updated:**
   - Regularly update Node.js to latest LTS
   - Monitor for security updates

---

**Need more help?** Run `check-prerequisites.ps1` to verify your setup, or check the full README.md for detailed documentation.
