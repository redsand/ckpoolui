// Uninstall CKPool UI Windows service
const path = require('path');

// Only run on Windows
if (process.platform !== 'win32') {
  console.error('This script is for Windows only');
  process.exit(1);
}

try {
  const Service = require('node-windows').Service;

  // Create a new service object
  const svc = new Service({
    name: 'CKPool UI',
    description: 'CKPool metrics tracker and web UI',
    script: path.join(__dirname, 'server.js')
  });

  // Listen for the "uninstall" event
  svc.on('uninstall', function() {
    console.log('Service uninstalled successfully');
  });

  // Listen for the "stop" event (triggered before uninstall)
  svc.on('stop', function() {
    console.log('Service stopped');
  });

  // Check if service exists
  if (svc.exists) {
    console.log('Uninstalling CKPool UI service...');
    svc.uninstall();
  } else {
    console.log('Service is not installed');
  }

} catch (err) {
  if (err.code === 'MODULE_NOT_FOUND') {
    console.error('Error: node-windows is not installed');
    console.error('Please run: npm install -g node-windows');
  } else {
    console.error('Error:', err.message);
  }
  process.exit(1);
}
