#!/usr/bin/env node

/**
 * Remote Unlock Relay Server
 * 
 * This WebSocket server acts as a bridge between:
 * - Controller clients (phone/browser with the unlock button)
 * - Mac agents (the Swift daemon running on the Mac)
 * 
 * When a controller sends {"command": "UNLOCK"}, it's relayed
 * to all connected Mac agents.
 * 
 * ⚠️  SECURITY WARNING: This PoC has NO AUTHENTICATION
 * Anyone who can reach this server can trigger unlock commands.
 */

const WebSocket = require('ws');
const http = require('http');
const fs = require('fs');
const path = require('path');

const PORT = process.env.PORT || 8080;
const PING_INTERVAL = 30000; // 30 seconds

// Track connected clients by type
const controllers = new Set();  // Web browsers with unlock button
const macAgents = new Set();    // Mac daemons waiting for unlock commands

// Create HTTP server for serving the web interface
const server = http.createServer((req, res) => {
  if (req.url === '/' || req.url === '/index.html') {
    const indexPath = path.join(__dirname, 'index.html');
    fs.readFile(indexPath, (err, data) => {
      if (err) {
        res.writeHead(404, { 'Content-Type': 'text/plain' });
        res.end('index.html not found');
        return;
      }
      res.writeHead(200, { 'Content-Type': 'text/html' });
      res.end(data);
    });
  } else if (req.url === '/status') {
    // Status endpoint for monitoring
    res.writeHead(200, { 'Content-Type': 'application/json' });
    res.end(JSON.stringify({
      controllers: controllers.size,
      macAgents: macAgents.size,
      uptime: process.uptime()
    }));
  } else {
    res.writeHead(404, { 'Content-Type': 'text/plain' });
    res.end('Not found');
  }
});

// Create WebSocket server
const wss = new WebSocket.Server({ server });

wss.on('connection', (ws, req) => {
  const clientIp = req.socket.remoteAddress;
  console.log(`[${new Date().toISOString()}] New connection from ${clientIp}`);
  
  // Track if this client has identified itself
  let clientType = null;
  let isAlive = true;

  ws.on('pong', () => {
    isAlive = true;
  });

  ws.on('message', (data) => {
    try {
      const message = JSON.parse(data.toString());
      
      // Client identification
      if (message.type === 'IDENTIFY') {
        clientType = message.role; // "controller" or "mac-agent"
        
        if (clientType === 'controller') {
          controllers.add(ws);
          console.log(`[${new Date().toISOString()}] Controller connected (${controllers.size} total)`);
          
          // Notify controller of Mac agent status
          ws.send(JSON.stringify({
            type: 'STATUS',
            macAgentsOnline: macAgents.size
          }));
        } else if (clientType === 'mac-agent') {
          macAgents.add(ws);
          console.log(`[${new Date().toISOString()}] Mac agent connected (${macAgents.size} total)`);
          
          // Notify all controllers that a Mac came online
          broadcastToControllers({
            type: 'MAC_ONLINE',
            macAgentsOnline: macAgents.size
          });
        }
        return;
      }

      // Handle unlock command from controller
      if (message.command === 'UNLOCK' && clientType === 'controller') {
        console.log(`[${new Date().toISOString()}] UNLOCK command received from controller`);
        
        if (macAgents.size === 0) {
          ws.send(JSON.stringify({
            type: 'ERROR',
            message: 'No Mac agents connected'
          }));
          return;
        }

        // Relay to all Mac agents
        let successCount = 0;
        macAgents.forEach((agent) => {
          if (agent.readyState === WebSocket.OPEN) {
            agent.send(JSON.stringify({ command: 'UNLOCK' }));
            successCount++;
          }
        });

        console.log(`[${new Date().toISOString()}] UNLOCK relayed to ${successCount} Mac agent(s)`);
        
        ws.send(JSON.stringify({
          type: 'SUCCESS',
          message: `Unlock command sent to ${successCount} Mac(s)`
        }));
      }

      // Handle ping from any client
      if (message.type === 'PING') {
        ws.send(JSON.stringify({ type: 'PONG' }));
      }

    } catch (err) {
      console.error(`[${new Date().toISOString()}] Error parsing message:`, err.message);
    }
  });

  ws.on('close', () => {
    if (clientType === 'controller') {
      controllers.delete(ws);
      console.log(`[${new Date().toISOString()}] Controller disconnected (${controllers.size} remaining)`);
    } else if (clientType === 'mac-agent') {
      macAgents.delete(ws);
      console.log(`[${new Date().toISOString()}] Mac agent disconnected (${macAgents.size} remaining)`);
      
      // Notify controllers that Mac went offline
      broadcastToControllers({
        type: 'MAC_OFFLINE',
        macAgentsOnline: macAgents.size
      });
    }
  });

  ws.on('error', (err) => {
    console.error(`[${new Date().toISOString()}] WebSocket error:`, err.message);
  });

  // Send initial handshake request
  ws.send(JSON.stringify({
    type: 'HANDSHAKE',
    message: 'Please identify with {"type": "IDENTIFY", "role": "controller|mac-agent"}'
  }));
});

// Broadcast helper for controllers
function broadcastToControllers(message) {
  const data = JSON.stringify(message);
  controllers.forEach((controller) => {
    if (controller.readyState === WebSocket.OPEN) {
      controller.send(data);
    }
  });
}

// Keep-alive ping mechanism
const pingInterval = setInterval(() => {
  wss.clients.forEach((ws) => {
    if (ws.isAlive === false) {
      return ws.terminate();
    }
    
    ws.isAlive = false;
    ws.ping();
  });
}, PING_INTERVAL);

wss.on('close', () => {
  clearInterval(pingInterval);
});

// Start the server
server.listen(PORT, () => {
  console.log(`=================================================`);
  console.log(`Remote Unlock Relay Server`);
  console.log(`=================================================`);
  console.log(`WebSocket Server: ws://localhost:${PORT}`);
  console.log(`Web Interface:    http://localhost:${PORT}`);
  console.log(`Status Endpoint:  http://localhost:${PORT}/status`);
  console.log(`=================================================`);
  console.log(`⚠️  WARNING: No authentication enabled!`);
  console.log(`⚠️  This is for PoC/testing only.`);
  console.log(`=================================================\n`);
  console.log(`Waiting for connections...`);
});

// Graceful shutdown
process.on('SIGINT', () => {
  console.log('\n\nShutting down gracefully...');
  wss.close(() => {
    server.close(() => {
      console.log('Server closed');
      process.exit(0);
    });
  });
});
