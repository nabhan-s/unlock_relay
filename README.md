# 🔓 Remote Mac Unlock - PoC

> **A WebSocket-based system for remotely unlocking a macOS lock screen from a phone or remote device.**

[![macOS](https://img.shields.io/badge/macOS-10.15+-blue.svg)](https://www.apple.com/macos/)
[![Swift](https://img.shields.io/badge/Swift-5.0+-orange.svg)](https://swift.org/)
[![Node.js](https://img.shields.io/badge/Node.js-14+-green.svg)](https://nodejs.org/)

---

## ⚠️ **CRITICAL SECURITY WARNING**

**THIS IS A PROOF OF CONCEPT ONLY. DO NOT USE IN PRODUCTION!**

This system has **SEVERE SECURITY VULNERABILITIES**:
- ❌ **Password stored in PLAINTEXT** in the compiled binary and memory
- ❌ **Unencrypted WebSocket** connection (ws://, not wss://)
- ❌ **No authentication** - anyone with the server URL can trigger unlock
- ❌ **Memory dump attacks** - password can be extracted from process memory
- ❌ **Network sniffing** - commands sent in clear text over the network

**Use only for:**
- Educational purposes
- Proof of concept demonstrations
- Private network testing
- Understanding macOS security constraints

**Never use this system on:**
- Production machines
- Machines with sensitive data
- Public networks
- Internet-facing servers without proper security

---

## 📋 Table of Contents

- [Overview](#overview)
- [Architecture](#architecture)
- [Scope & Limitations](#scope--limitations)
- [Prerequisites](#prerequisites)
- [Quick Start](#quick-start)
- [Detailed Installation](#detailed-installation)
- [Usage](#usage)
- [Troubleshooting](#troubleshooting)
- [Uninstallation](#uninstallation)
- [How It Works](#how-it-works)
- [Security Deep Dive](#security-deep-dive)
- [Future Improvements](#future-improvements)

---

## 🎯 Overview

This system allows you to remotely unlock your Mac's **lock screen** (when you're logged in but the screen is locked) from a phone or any web browser. It consists of three main components:

1. **Node.js Relay Server** - WebSocket server that bridges phone and Mac
2. **Swift macOS Agent** - LaunchDaemon that simulates password keystrokes
3. **Web Control Interface** - HTML/JS page with an UNLOCK button

### System Flow

```
┌──────────────┐         ┌──────────────┐         ┌──────────────┐
│    Phone     │         │   Relay      │         │   Mac Agent  │
│  (Browser)   │───────→ │   Server     │───────→ │ (LaunchDaemon)│
│              │  UNLOCK │  (Node.js)   │  UNLOCK │              │
│   [Button]   │  cmd    │  WebSocket   │  cmd    │  CGEvent API │
└──────────────┘         └──────────────┘         └──────────────┘
                                                           │
                                                           ↓
                                                   ┌──────────────┐
                                                   │  Lock Screen │
                                                   │   UNLOCKED   │
                                                   └──────────────┘
```

---

## 🏗️ Architecture

### Components

#### 1. **Relay Server** (`server/`)
- **Technology**: Node.js with `ws` WebSocket library
- **Port**: 8080 (configurable via `PORT` env var)
- **Function**: Maintains persistent connections to both controllers (phones) and clients (Mac agents)
- **Features**:
  - Connection type registration (controller vs client)
  - Message relay from controllers to Mac agents
  - Keep-alive ping/pong every 30 seconds
  - Status endpoint at `/status`
  - Web interface at `/` or `/index.html`

#### 2. **Web Control Interface** (`server/index.html`)
- **Technology**: Pure HTML/CSS/JavaScript (no dependencies)
- **Features**:
  - Large touch-friendly UNLOCK button
  - Real-time Mac connection status indicator
  - Activity log with timestamps
  - Auto-reconnection on disconnect
  - Mobile-responsive design

#### 3. **macOS Agent** (`macos-agent/UnlockAgent.swift`)
- **Technology**: Swift with Foundation, CoreGraphics, Network frameworks
- **Deployment**: LaunchDaemon at `/usr/local/bin/UnlockAgent`
- **Features**:
  - WebSocket client with reconnection logic (exponential backoff)
  - Keystroke simulation via `CGEvent` API
  - Character mapping including uppercase, numbers, symbols
  - Accessibility permission checking
  - Network connectivity monitoring (using `NWPathMonitor`)
  - Graceful signal handling (SIGTERM/SIGINT)
  - RunLoop-based persistent execution

#### 4. **LaunchDaemon** (`install/com.nabhan.unlocker.plist`)
- **Location**: `/Library/LaunchDaemons/`
- **Function**: System-level daemon that starts at boot
- **Configuration**:
  - `RunAtLoad`: Starts at system boot
  - `KeepAlive`: Auto-restarts on crash
  - Logs to `/tmp/unlocker.log` and `/tmp/unlocker.err`
  - Resource limits to prevent runaways

---

## 🚧 Scope & Limitations

### ✅ What Works

- **Lock Screen Unlock**: Unlocks the screen when user is logged in but screen is locked
- **Screen Saver Unlock**: Works when screen saver is active
- **Remote Trigger**: Can be triggered from anywhere the relay server is accessible
- **Persistent Agent**: Survives reboots, stays running in background
- **Automatic Reconnection**: Reconnects to server if connection drops

### ❌ What DOES NOT Work

- **Login Window**: Cannot unlock from a logged-out state (macOS security restriction)
- **FileVault Pre-boot**: Cannot unlock FileVault disk encryption screen
- **Fast User Switching**: If multiple users are logged in, unlocks current user only
- **Remote Desktop**: May not work reliably in remote desktop sessions

### Technical Limitation Explanation

macOS employs **Secure Event Input** mode at the Login Window, which blocks all synthetic keyboard events (CGEvent, AppleScript, IOKit HID injection, etc.) from being processed. This is a fundamental security feature that prevents exactly what this PoC attempts to do.

The workaround: Only use this when a user is **already logged in** but the screen is simply locked. In this context, accessibility permissions allow keystroke simulation.

---

## 📦 Prerequisites

### For the Relay Server

- **Node.js** 14+ ([Download](https://nodejs.org/))
- **npm** (comes with Node.js)
- **Server** or machine to host (can be the Mac itself for local testing)

### For the macOS Agent

- **macOS** 10.15 (Catalina) or later
- **Xcode Command Line Tools** or Xcode
  ```bash
  xcode-select --install
  ```
- **Administrative access** (sudo permissions)
- **Accessibility permissions** (granted during installation)

### Network Requirements

- Mac must have network connectivity to the relay server
- If hosting relay server externally:
  - Open port 8080 (or your chosen port) on firewall
  - Static IP or dynamic DNS recommended
  - Consider using a reverse proxy (nginx, Caddy) for wss:// support

---

## 🚀 Quick Start

### 1. Clone the Repository

```bash
git clone https://github.com/yourusername/external_unlock.git
cd external_unlock
```

### 2. Deploy the Relay Server

**Option A: Run on the Mac itself (for testing)**

```bash
cd server
npm install ws
node server.js
```

**Option B: Run on a separate server/VPS**

```bash
cd server
npm install ws

# Run with custom port
PORT=8080 node server.js

# Or use PM2 for production-like setup
npm install -g pm2
pm2 start server.js --name unlock-relay
pm2 save
```

### 3. Configure the Mac Agent

Edit the password in the Swift source:

```bash
cd macos-agent
nano UnlockAgent.swift
```

Find and modify this line:
```swift
let unlockPassword = "YOUR_PASSWORD_HERE"  // ← Change this!
```

**Optional**: If your relay server is not on localhost, also update:
```swift
var serverURL = "ws://YOUR_SERVER_IP:8080"
```

### 4. Install the Mac Agent

```bash
cd ../install
sudo ./install.sh
```

Follow the on-screen instructions, especially:
- Grant **Accessibility permissions** in System Settings
- Verify daemon is running

### 5. Test the System

1. **Lock your Mac**: Press `Cmd + Ctrl + Q`
2. **Open the web interface** on your phone: `http://YOUR_SERVER_IP:8080`
3. **Verify Mac shows as "Online"** in the status
4. **Press the UNLOCK button**
5. **Watch your Mac unlock!** 🎉

---

## 📖 Detailed Installation

### Server Installation

#### 1. Install Dependencies

```bash
cd server
npm install ws
```

#### 2. Configure Server (Optional)

Set environment variables:

```bash
# Custom port
export PORT=8080

# Run server
node server.js
```

#### 3. Run as a Service (Production-like)

**Using PM2 (recommended):**

```bash
npm install -g pm2
pm2 start server.js --name unlock-relay
pm2 startup  # Enable auto-start on boot
pm2 save     # Save current process list
```

**Using systemd (Linux servers):**

Create `/etc/systemd/system/unlock-relay.service`:

```ini
[Unit]
Description=Remote Unlock Relay Server
After=network.target

[Service]
Type=simple
User=your-user
WorkingDirectory=/path/to/external_unlock/server
ExecStart=/usr/bin/node server.js
Restart=on-failure
Environment=PORT=8080

[Install]
WantedBy=multi-user.target
```

Then:
```bash
sudo systemctl enable unlock-relay
sudo systemctl start unlock-relay
sudo systemctl status unlock-relay
```

### macOS Agent Installation

#### 1. Edit Password

```bash
cd macos-agent
nano UnlockAgent.swift
```

Change:
```swift
let unlockPassword = "YOUR_ACTUAL_PASSWORD"
```

If using external server:
```swift
var serverURL = "ws://your-server.example.com:8080"
```

#### 2. Run Installation Script

```bash
cd ../install
sudo ./install.sh
```

The script will:
1. ✅ Compile the Swift agent
2. ✅ Install to `/usr/local/bin/UnlockAgent`
3. ✅ Copy plist to `/Library/LaunchDaemons/`
4. ✅ Load the daemon
5. ⚠️ **Prompt you to grant Accessibility permissions**

#### 3. Grant Accessibility Permissions

**This step is MANDATORY for keystroke simulation to work!**

1. Open **System Settings** (or **System Preferences** on older macOS)
2. Navigate to: **Privacy & Security** → **Accessibility**
3. Click the 🔒 lock icon and authenticate
4. Click the **+** button
5. Navigate to and select: `/usr/local/bin/UnlockAgent`
6. Ensure the checkbox is **✅ CHECKED**

**Screenshot locations would go here in a real README**

#### 4. Verify Installation

```bash
sudo ./check-status.sh
```

Look for:
- ✅ Binary installed
- ✅ Plist installed  
- ✅ Daemon loaded and running
- ✅ Accessibility permissions granted
- ✅ WebSocket connected

---

## 🎮 Usage

### Via Web Interface (Phone/Browser)

1. Open browser on your phone
2. Navigate to: `http://YOUR_SERVER:8080`
3. Check that **Mac Status** shows "Online"
4. Lock your Mac (Cmd+Ctrl+Q or screen saver)
5. Press the **🔒 UNLOCK MAC** button
6. Mac should unlock within 2-3 seconds

### Via Command Line (Testing/Debugging)

**Start server:**
```bash
cd server
node server.js
```

**Check Mac agent logs:**
```bash
tail -f /tmp/unlocker.log
```

**Manually run agent (for testing):**
```bash
sudo /usr/local/bin/UnlockAgent ws://localhost:8080
```

**Check daemon status:**
```bash
sudo launchctl list | grep unlocker
sudo ./install/check-status.sh
```

---

## 🔧 Troubleshooting

### Issue: Unlock button says "Mac is offline"

**Possible causes:**
1. Agent not running
2. Network connectivity issue
3. Wrong server URL configured

**Solutions:**
```bash
# Check if agent is running
sudo launchctl list | grep unlocker
ps aux | grep UnlockAgent

# Check logs for connection errors
tail -f /tmp/unlocker.log

# Verify server URL in plist
cat /Library/LaunchDaemons/com.nabhan.unlocker.plist

# Restart daemon
sudo launchctl unload /Library/LaunchDaemons/com.nabhan.unlocker.plist
sudo launchctl load -w /Library/LaunchDaemons/com.nabhan.unlocker.plist
```

### Issue: Unlock button pressed but nothing happens

**Possible causes:**
1. Accessibility permissions not granted
2. Wrong password configured
3. Agent crashed

**Solutions:**
```bash
# Check accessibility permissions in logs
grep -i "accessibility" /tmp/unlocker.log

# Check for errors
cat /tmp/unlocker.err

# Verify UNLOCK command was received
grep "UNLOCK COMMAND RECEIVED" /tmp/unlocker.log

# Test manually
sudo /usr/local/bin/UnlockAgent ws://localhost:8080
# Then trigger unlock and watch terminal output
```

### Issue: Agent crashes or restarts repeatedly

**Possible causes:**
1. Memory issues
2. Network unreachable
3. Corrupted binary

**Solutions:**
```bash
# Check crash logs
cat /tmp/unlocker.err

# Check system logs
log show --predicate 'process == "UnlockAgent"' --last 5m

# Recompile and reinstall
cd ~/external_unlock/install
sudo ./uninstall.sh
sudo ./install.sh
```

### Issue: Password types incorrectly or has wrong characters

**Possible causes:**
1. Special characters not mapped correctly
2. Keyboard layout differences
3. Timing issues

**Solutions:**
```bash
# Test with a simple password first (letters/numbers only)
# Check logs for "Unknown character" warnings
grep "Unknown character" /tmp/unlocker.log

# Increase delays in SwiftmacOS Agent (edit UnlockAgent.swift)
# Change usleep(50_000) to usleep(100_000) for slower typing
```

### Common Commands

```bash
# View live logs
tail -f /tmp/unlocker.log

# Restart daemon
sudo launchctl kickstart -k system/com.nabhan.unlocker

# Stop daemon
sudo launchctl stop com.nabhan.unlocker

# Unload daemon (disable)
sudo launchctl unload /Library/LaunchDaemons/com.nabhan.unlocker.plist

# Load daemon (enable)
sudo launchctl load -w /Library/LaunchDaemons/com.nabhan.unlocker.plist

# Check status
sudo ~/external_unlock/install/check-status.sh

# Test server connectivity
curl http://your-server:8080/status
```

---

## 🗑️ Uninstallation

### Quick Uninstall

```bash
cd ~/external_unlock/install
sudo ./uninstall.sh
```

This will:
1. Stop and unload the daemon
2. Remove the binary from `/usr/local/bin/`
3. Remove the plist from `/Library/LaunchDaemons/`
4. Clean up log files

### Manual Uninstall

If the script fails:

```bash
# Unload daemon
sudo launchctl unload /Library/LaunchDaemons/com.nabhan.unlocker.plist

# Remove files
sudo rm /usr/local/bin/UnlockAgent
sudo rm /Library/LaunchDaemons/com.nabhan.unlocker.plist
rm /tmp/unlocker.log
rm /tmp/unlocker.err
```

### Remove Accessibility Permissions

1. Open System Settings → Privacy & Security → Accessibility
2. Find "UnlockAgent" in the list
3. Select it and click the **-** (minus) button

---

## 🔬 How It Works

### Keystroke Simulation Deep Dive

The agent uses **CoreGraphics** (`CGEvent`) to simulate hardware-level keyboard input:

```swift
// Create event source that mimics hardware input
let eventSource = CGEventSource(stateID: .hidSystemState)

// Create key down event
let keyDown = CGEvent(keyboardEventSource: eventSource, 
                      virtualKey: keyCode, 
                      keyDown: true)

// Post to system event tap
keyDown?.post(tap: .cghidEventTap)
```

#### Key Components:

1. **Virtual Key Codes**: Each key has a numeric code (e.g., `A` = 0, `Return` = 36)
2. **Shift Modifier**: For uppercase/symbols, Shift key is pressed beforehand
3. **Timing**: 50ms delays between keys prevent race conditions
4. **Event Tap**: `.cghidEventTap` simulates hardware input (vs software)

### WebSocket Communication

**Registration (Mac → Server):**
```json
{
  "type": "register",
  "role": "client"
}
```

**Unlock Command (Phone → Server → Mac):**
```json
{
  "command": "UNLOCK",
  "timestamp": 1234567890
}
```

**Status Update (Server → Phone):**
```json
{
  "type": "client_status",
  "status": "online",
  "count": 1
}
```

### LaunchDaemon Lifecycle

```
System Boot
    ↓
launchd reads /Library/LaunchDaemons/*.plist
    ↓
Starts UnlockAgent as root
    ↓
Agent connects to WebSocket server
    ↓
Registers as "client"
    ↓
Listens for "UNLOCK" commands
    ↓
[Command received]
    ↓
Types password via CGEvent
    ↓
Presses Return
    ↓
Mac unlocks!
```

---

## 🔐 Security Deep Dive

### Vulnerability Analysis

#### 1. **Plaintext Password Storage**

**Risk Level**: 🔴 **CRITICAL**

- Password stored as Swift String literal in source code
- Compiled into binary in readable format
- Can be extracted with `strings` command:
  ```bash
  strings /usr/local/bin/UnlockAgent | grep -A5 -B5 "password"
  ```
- Remains in process memory while agent is running
- Can be dumped with debugger or memory forensics tools

**Mitigation (for production)**:
- Use macOS Keychain to store password (encrypted)
- Require challenge-response authentication (never send password)
- Use certificate-based authentication
- Implement password phrase obfuscation (limited effectiveness)

#### 2. **Unencrypted Transport**

**Risk Level**: 🔴 **CRITICAL**

- WebSocket uses `ws://` not `wss://` (TLS)
- All commands sent in plaintext over network
- Vulnerable to:
  - Packet sniffing (Wireshark, tcpdump)
  - Man-in-the-middle attacks
  - Network eavesdropping on WiFi

**Mitigation**:
- Use `wss://` (WebSocket Secure with TLS)
- Implement end-to-end encryption in messages
- Use VPN between phone and server
- Message signing with HMAC

#### 3. **No Authentication**

**Risk Level**: 🔴 **CRITICAL**

- Any device that reaches the server can send unlock commands
- No verification of command source
- No rate limiting

**Mitigation**:
- Implement token-based authentication (JWT)
- Challenge-response protocol (server sends nonce, client signs it)
- IP whitelist for controllers
- Multi-factor authentication (push notification + approval)
- Rate limiting (max N unlock attempts per minute)

#### 4. **Root Daemon Attack Surface**

**Risk Level**: 🟡 **HIGH**

- Daemon runs as root with full system privileges
- If compromised, attacker has root access
- Network-facing process as root is inherently risky

**Mitigation**:
- Drop privileges after binding (run as unprivileged user)
- Use XPC service for privilege separation
- Sandbox the daemon with restricted entitlements
- Code sign the binary with hardened runtime

#### 5. **Memory Dump Attacks**

**Risk Level**: 🟠 **MEDIUM**

- Password in memory can be extracted if attacker has physical/debug access
- `lldb attach` or `sample` can dump process memory
- Swap file may contain password

**Mitigation**:
- Use `mlock()` to prevent memory from being swapped
- Overwrite password memory immediately after use
- Enable Hardened Runtime to prevent debugging
- Use secure memory allocation (limited in Swift)

### Attack Scenarios

#### Scenario 1: Network Sniffing

1. Attacker on same WiFi network
2. Uses Wireshark to capture WebSocket traffic
3. Sees `{"command":"UNLOCK"}` message in plaintext
4. Replays message to server → your Mac unlocks

**Defense**: Use wss:// with TLS 1.3

#### Scenario 2: Physical Access

1. Attacker has brief physical access to your Mac
2. Runs: `strings /usr/local/bin/UnlockAgent`
3. Finds your password in output
4. Copies password → unlimited access

**Defense**: Encrypt password, use Keychain, code obfuscation

#### Scenario 3: Server Compromise

1. Attacker compromises relay server
2. Sends unlock commands at will
3. Monitors all unlock activity
4. Could potentially inject malicious commands

**Defense**: Authentication, encryption, server hardening

---

## 🚀 Future Improvements

### Security Enhancements

- [ ] **Use wss:// (TLS)**: Add TLS support to WebSocket server
- [ ] **Keychain Integration**: Store password in macOS Keychain
- [ ] **Token Authentication**: Implement JWT or similar
- [ ] **HMAC Signing**: Sign all commands with shared secret
- [ ] **Rate Limiting**: Prevent brute force attempts
- [ ] **IP Whitelist**: Only allow specific IPs to connect
- [ ] **Audit Logging**: Log all unlock attempts with timestamp/IP
- [ ] **Two-Factor**: Require second verification step

### Feature Additions

- [ ] **Multiple Mac Support**: Control multiple Macs from one interface
- [ ] **Mobile App**: Native iOS/Android app instead of web interface
- [ ] **Geofencing**: Only allow unlock from certain locations
- [ ] **Time-based Restrictions**: Only unlock during business hours
- [ ] **Notification System**: Push notification to Mac when unlocked
- [ ] **Status API**: REST API to query Mac lock status
- [ ] **User Sessions**: Track who unlocked when

### Technical Improvements

- [ ] **Privilege Separation**: Run as non-root user with XPC service
- [ ] **Better Reconnection**: Smarter backoff algorithm
- [ ] **Health Checks**: Periodic verification agent is working
- [ ] **Auto-update**: Self-updating mechanism for agent
- [ ] **Configuration File**: External config instead of hardcoded values
- [ ] **Docker Container**: Containerize relay server
- [ ] **Metrics/Monitoring**: Prometheus metrics, Grafana dashboards

---

## 📚 Additional Resources

### Documentation

- [macOS LaunchDaemon Documentation](https://developer.apple.com/library/archive/documentation/MacOSX/Conceptual/BPSystemStartup/Chapters/CreatingLaunchdJobs.html)
- [CGEvent Reference](https://developer.apple.com/documentation/coregraphics/cgevent)
- [Accessibility API](https://developer.apple.com/documentation/applicationservices/accessibility)
- [WebSocket Protocol (RFC 6455)](https://tools.ietf.org/html/rfc6455)

### Similar Projects

- [NoMAD Login AD](https://nomad.menu/products/#nomad-login-ad) - Enterprise Mac authentication
- [Unlox](https://unlox.it/) - Apple Watch-based Mac unlock
- [MacID](https://macid.co/) - Touch ID Mac unlock from iPhone

### Security Research

- [macOS Security and Privacy Guide](https://github.com/drduh/macOS-Security-and-Privacy-Guide)
- [Keylogging on macOS](https://objective-see.com/blog/blog_0x4E.html)
- [TCC Database Security](https://wojciechregula.blog/post/play-the-music-and-bypass-tcc-aka-cve-2020-29621/)

---

## 📝 License

This project is provided as-is for educational purposes. Use at your own risk.

**MIT License** - See LICENSE file for details.

---

## 👏 Acknowledgments

- Inspired by the need for convenient remote access to personal Macs
- Built as a learning exercise in macOS security, LaunchDaemons, and WebSocket communication
- Thanks to the Swift and Node.js communities for excellent documentation

---

## 📞 Support

For issues, questions, or improvements:
- Open an issue on GitHub
- Check [Troubleshooting](#troubleshooting) section first
- Review logs at `/tmp/unlocker.log` and `/tmp/unlocker.err`

---

**Remember**: This is a **PROOF OF CONCEPT** with known security vulnerabilities. Never use on production systems!
