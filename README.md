# CKPool UI - Windows Service Setup

This guide explains how to set up the CKPool UI application to run as a Windows service that starts automatically on boot.

## Prerequisites

- Node.js 18+ installed
- Application files in `C:\Users\tshel\source\repos\ckpool_ui\`
- Configured `config.json` with your CKPool address

## Setup Methods

### Method 1: Using node-windows (Recommended)

This method creates a native Windows service using the node-windows package.

1. Install node-windows:
```powershell
npm install -g node-windows
```

2. Install the service:
```powershell
node install-service.js
```

3. The service will be installed as "CKPool UI" and set to start automatically.

### Method 2: Using NSSM (Alternative)

NSSM (Non-Sucking Service Manager) is a reliable third-party tool.

1. Download NSSM from https://nssm.cc/download

2. Install the service:
```powershell
nssm install "CKPool UI"
```

3. In the NSSM GUI, configure:
   - Path: `C:\Program Files\nodejs\node.exe`
   - Arguments: `C:\Users\tshel\source\repos\ckpool_ui\server.js`
   - Startup directory: `C:\Users\tshel\source\repos\ckpool_ui\`

4. Set startup type to "Automatic"

### Method 3: Using Windows Task Scheduler (Simplest)

1. Open Task Scheduler
2. Create basic task named "CKPool UI"
3. Set trigger: "When the computer starts"
4. Set action: "Start a program"
   - Program: `node.exe`
   - Arguments: `C:\Users\tshel\source\repos\ckpool_ui\server.js`
   - Start in: `C:\Users\tshel\source\repos\ckpool_ui\`
5. Check "Run whether user is logged on or not"
6. Check "Run with highest privileges"

## Service Management

Once installed, you can manage the service using these commands:

```powershell
# Start the service
net start "CKPool UI"

# Stop the service
net stop "CKPool UI"

# Check service status
sc query "CKPool UI"

# Remove the service (node-windows method)
node uninstall-service.js

# Remove the service (NSSM method)
nssm remove "CKPool UI" confirm
```

## Logs and Monitoring

- Application logs: `C:\Users\tshel\source\repos\ckpool_ui\data\`
- Service logs: Event Viewer → Windows Logs → Application
- Web UI: http://localhost:3000 (or your configured port)
- Health endpoint: http://localhost:3000/api/health

## Production Configuration

1. Set environment variable for port (optional):
```powershell
setx PORT "3000" /M
```

2. Configure Windows Firewall if needed:
```powershell
New-NetFirewallRule -DisplayName "CKPool UI" -Direction Inbound -Protocol TCP -LocalPort 3000 -Action Allow
```

3. For remote access, consider:
   - Using a reverse proxy (IIS, nginx)
   - Enabling HTTPS
   - Configuring authentication

## Troubleshooting

1. **Service fails to start**: Check Node.js is in PATH and config.json is valid
2. **Port conflicts**: Change PORT in environment variables or config
3. **Permission issues**: Ensure the service runs with appropriate permissions
4. **API errors**: Verify config.json has correct CKPool address

## Uninstallation

To completely remove the service:

1. Stop the service: `net stop "CKPool UI"`
2. Remove using your installation method
3. Delete application directory (optional)
