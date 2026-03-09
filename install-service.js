// Install CKPool UI as a Windows service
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
    script: path.join(__dirname, 'server.js'),
    env: [{
      name: 'NODE_ENV',
      value: 'production'
    }],
    grow: 0.25, // Wait 25% of the restart delay before restarting
    maxRestarts: 5, // Maximum restart attempts
    wait: 2, // Wait time between restarts (seconds)
    maxRetries: 10 // Maximum retries to start
  });

  // Listen for the "install" event
  svc.on('install', function() {
    console.log('Service installed successfully');
    console.log('Starting service...');
    svc.start();
  });

  // Listen for the "alreadyinstalled" event
  svc.on('alreadyinstalled', function() {
    console.log('Service is already installed');
    console.log('Starting service...');
    svc.start();
  });

  // Listen for the "start" event
  svc.on('start', function() {
    console.log('Service started successfully');
    console.log('CKPool UI is now running as a Windows service');
    console.log('Visit http://localhost:3000 to access the UI');
  });

  // Listen for errors
  svc.on('error', function(err) {
    console.error('Error:', err.message);
  });

  // Install the service
  console.log('Installing CKPool UI as a Windows service...');
  svc.install();

} catch (err) {
  if (err.code === 'MODULE_NOT_FOUND') {
    console.error('Error: node-windows is not installed');
    console.error('Please run: npm install -g node-windows');
  } else {
    console.error('Error:', err.message);
  }
  process.exit(1);
}
