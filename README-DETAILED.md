# 🔓 Remote Mac Unlock

> **Unlock your Mac from your phone on the same WiFi network**

[![macOS](https://img.shields.io/badge/macOS-10.15+-blue.svg)](https://www.apple.com/macos/)
[![Swift](https://img.shields.io/badge/Swift-6.0+-orange.svg)](https://swift.org/)
[![Node.js](https://img.shields.io/badge/Node.js-14+-green.svg)](https://nodejs.org/)

A WebSocket-based system for remotely unlocking a macOS lock screen from a phone or browser. Perfect for when you lend your laptop to someone and want them to unlock it using their phone instead of typing the password.

---

## ⚠️ **SECURITY WARNING**

**THIS IS A PROOF OF CONCEPT - USE AT YOUR OWN RISK**

Security limitations:
- ❌ **Password stored in PLAINTEXT** in the source code and compiled binary
- ❌ **No encryption** - Uses `ws://` not `wss://`
- ❌ **No authentication** - Anyone on the same WiFi can unlock
- ❌ **Local network only** - Not designed for internet access

**Best for:**
- 🎯 Lending your laptop to someone temporarily
- 🏠 Same-WiFi unlock scenarios
- 🧪 Testing and proof-of-concept

**Do NOT use with:**
- 💼 Work machines with sensitive data
- 🌐 Public WiFi networks
- ☁️ Internet-exposed servers

---

## 📋 Table of Contents

- [Quick Start](#-quick-start)
- [Use Case: Lending Your Laptop](#-use-case-lending-your-laptop)
- [How to Change Password](#-how-to-change-password)
- [Architecture](#-architecture)
- [What Works & What Doesn't](#-what-works--what-doesnt)
- [Troubleshooting](#-troubleshooting)
- [Advanced: LaunchDaemon Installation](#-advanced-launchdaemon-installation)
- [Project Structure](#-project-structure)
- [Security Deep Dive](#-security-deep-dive)

---

## 🚀 Quick Start

### Prerequisites

- **macOS** 10.15+ with Xcode Command Line Tools (`xcode-select --install`)
- **Node.js** 14+ installed ([nodejs.org](https://nodejs.org/))
- **Admin access** for granting permissions

### 1. Install Dependencies

```bash
cd server
npm install
```

### 2. Set Your Password

Edit `macos-agent/UnlockAgent.swift` and change line 14:

```swift
let unlockPassword = "test123"  // ← Change to your Mac password
```

### 3. Compile the Agent

```bash
cd macos-agent
swiftc -O UnlockAgent.swift -o UnlockAgent
cp UnlockAgent UnlockAgent.app/Contents/MacOS/UnlockAgent
```

### 4. Grant Permissions

Go to **System Settings → Privacy & Security → Accessibility** and add **Terminal** to the list.

### 5. Start the System

```bash
./start-unlock.sh
```

This will show you the URL to visit on your phone:
```
📱 To unlock this Mac from your phone:
   Go to: http://192.168.1.X:8080
```

### 6. Test It!

1. Open that URL on your phone (must be on the same WiFi)
2. Lock your Mac (Cmd+Ctrl+Q)
3. Click the green **UNLOCK** button on your phone
4. Your Mac unlocks! 🎉

### 7. Stop When Done

```bash
./stop-unlock.sh
```

---

## 💡 Use Case: Lending Your Laptop

**Perfect scenario:** You're lending your laptop to someone who needs to use it, but you don't want to tell them your password.

### How to use it:

1. **Before lending:** Run `./start-unlock.sh`
   - Shows them the URL: `http://192.168.1.105:8080`
   
2. **They connect:**
   - On their phone, open that URL in a browser
   - Both devices must be on the same WiFi
   
3. **When screen locks:**
   - They click the UNLOCK button on their phone
   - Your Mac unlocks without them knowing the password

4. **When they return it:** Run `./stop-unlock.sh`
   - System disabled
   - Back to normal password-only unlock

### Why this works:
- ✅ They never see or type your password
- ✅ You control when the system is active
- ✅ Only works on your WiFi network
- ✅ One command to start, one to stop

---

## 🔐 How to Change Password

### Method 1: Edit and Recompile

1. **Edit the password:**
   ```bash
   nano macos-agent/UnlockAgent.swift
   ```
   
   Change line 14:
   ```swift
   let unlockPassword = "your-real-password-here"
   ```

2. **Recompile:**
   ```bash
   cd macos-agent
   swiftc -O UnlockAgent.swift -o UnlockAgent
   cp UnlockAgent UnlockAgent.app/Contents/MacOS/UnlockAgent
   ```

3. **Done!** Next time you run `./start-unlock.sh`, it uses the new password.

### Important Notes

- ⚠️ **The password file is in `.gitignore`** - it won't be committed to Git
- ⚠️ **The compiled binary contains the password in plaintext** - anyone with file access can extract it
- ⚠️ **Change your Mac password back after testing** if you used a test password

---

## 🎯 System Flow

```
Your Phone (Browser)          Mac (Relay Server + Agent)
┌─────────────────┐          ┌──────────────────────────┐
│                 │          │  ┌────────────────────┐  │
│  Open Browser   │          │  │  Node.js Server    │  │
│  192.168.1.X    │◄────────►│  │  Port 8080         │  │
│                 │          │  └────────┬───────────┘  │
│  [UNLOCK]       │   WiFi   │           │              │
│   Button        │          │  ┌────────▼───────────┐  │
└─────────────────┘          │  │  Swift Agent       │  │
                             │  │  AppleScript       │  │
                             │  │  Keystroke         │  │
                             │  └────────┬───────────┘  │
                             │           │              │
                             │  ┌────────▼───────────┐  │
                             │  │   Lock Screen      │  │
                             │  │    UNLOCKED ✓     │  │
                             │  └────────────────────┘  │
                             └──────────────────────────┘
```

---

## 🏗️ Architecture

### Components

#### 1. **start-unlock.sh** - One-Command Startup
Automatically:
- Detects your local IP address
- Starts the Node.js relay server on port 8080
- Starts the Swift agent
- Displays the URL for your phone

#### 2. **stop-unlock.sh** - One-Command Shutdown  
Automatically:
- Stops the relay server
- Stops the Swift agent
- Closes port 8080
- Disables the unlock system

#### 3. **Relay Server** (`server/server.js`)
- Node.js WebSocket server
- Routes UNLOCK commands from browser to agent
- Serves the web interface at `http://IP:8080`
- Status endpoint at `/status`

#### 4. **Web Interface** (`server/index.html`)
- Clean, mobile-friendly UI
- Big green UNLOCK button
- Real-time connection status
- Activity log
- Auto-reconnects if disconnected

#### 5. **Swift Agent** (`macos-agent/UnlockAgent.swift`)
- Connects to relay server via WebSocket
- Listens for UNLOCK commands
- Types password using AppleScript `keystroke`
- Presses Return to submit
- Requires Terminal to have Accessibility permissions

---

## ✅ What Works & What Doesn't

### ✅ Works

- **Lock Screen** - Unlocks when screen is locked (Cmd+Ctrl+Q)
- **Screen Saver** - Works with screen saver active
- **Same WiFi** - Phone and Mac on same network
- **Multiple Characters** - Supports letters, numbers, symbols
- **Auto-Reconnect** - Agent reconnects if connection drops
- **Real-time Status** - Web UI shows if Mac is online

### ❌ Does NOT Work

- **Login Window** - Cannot unlock from logged-out state (macOS security restriction)
- **FileVault Boot** - Cannot unlock disk encryption screen
- **Internet Access** - Only works on local WiFi (not designed for cloud deployment)
- **Without Permissions** - Requires Terminal to have Accessibility access

### Why Login Window Doesn't Work

macOS uses **Secure Event Input** mode at the login window, which blocks **all** synthetic keyboard events (CGEvent, AppleScript, IOKit). This is a fundamental security feature. The workaround: only use when already logged in.

---

## 🛠️ Troubleshooting

### Problem: "Permission denied" when running scripts

**Solution:**
```bash
chmod +x start-unlock.sh stop-unlock.sh
```

### Problem: Password doesn't type / "No accessibility permissions"

**Solution:** Grant Terminal accessibility access:
1. Open **System Settings**
2. Go to **Privacy & Security → Accessibility**  
3. Click the lock 🔒 to unlock
4. Click the **+ button**
5. Navigate to `/Applications/Utilities/` and add **Terminal.app**
6. Check the box next to Terminal
7. Restart the agent: `./stop-unlock.sh && ./start-unlock.sh`

### Problem: "Port 8080 already in use"

**Solution:** Kill the existing process:
```bash
lsof -ti :8080 | xargs kill -9
```

### Problem: Phone can't connect to the URL

**Checklist:**
- ✅ Phone and Mac on same WiFi network
- ✅ Mac's firewall allows incoming connections
- ✅ Try the IP address shown by `start-unlock.sh`
- ✅ Relay server is running: `curl http://localhost:8080/status`

### Problem: Button doesn't work / types in wrong place

**Cause:** When Mac is **unlocked**, keystrokes go to the active window (Terminal, browser, etc.)

**Solution:** Lock your Mac first (Cmd+Ctrl+Q), **then** click UNLOCK.

### Problem: Want to see logs

**Check server logs:**
```bash
tail -f /tmp/unlock-relay.log
```

**Check agent logs:**
```bash
tail -f /tmp/unlock-agent.log
```

---

## 🔬 Advanced: LaunchDaemon Installation

For persistent background operation that survives reboots, install as a LaunchDaemon:

### Install as Service

```bash
cd install
sudo ./install.sh
```

This will:
1. Copy agent to `/usr/local/bin/UnlockAgent`
2. Configure LaunchDaemon at `/Library/LaunchDaemons/com.nabhan.unlocker.plist`
3. Load and start the service
4. Agent runs at boot automatically

### Check Status

```bash
sudo launchctl list | grep unlocker
```

### View Logs

```bash
tail -f /tmp/unlocker.log
tail -f /tmp/unlocker.err
```

### Uninstall

```bash
cd install
sudo ./uninstall.sh
```

---

## 📁 Project Structure

```
external_unlock/
├── server/
│   ├── server.js           # WebSocket relay server
│   ├── index.html          # Web control interface
│   └── package.json        # Node dependencies
│
├── macos-agent/
│   ├── UnlockAgent.swift   # Swift agent source (NOT in git)
│   ├── UnlockAgent.swift.template  # Template version (safe)
│   ├── UnlockAgent         # Compiled binary
│   └── UnlockAgent.app/    # App bundle structure
│       └── Contents/
│           ├── Info.plist
│           └── MacOS/
│               └── UnlockAgent
│
├── install/
│   ├── com.nabhan.unlocker.plist  # LaunchDaemon config
│   ├── install.sh                 # Install as service
│   ├── uninstall.sh              # Remove service
│   └── check-status.sh           # Status checker
│
├── start-unlock.sh         # ⭐ Quick start script
├── stop-unlock.sh          # ⭐ Quick stop script
├── README.md               # This file
├── LICENSE                 # MIT License
└── .gitignore             # Protects password file
```

---

## 🔒 Security Deep Dive

### Password Storage

**Where is it?**
- Source code: Line 14 of `UnlockAgent.swift`
- Compiled binary: Stored as plaintext string
- Memory: Loaded when agent runs

**Who can see it?**
- Anyone with file access to your Mac
- Anyone who can inspect the running process
- Network sniffers (if they capture the keystroke commands)

**Protection:**
- ✅ `.gitignore` prevents Git commits
- ✅ Manual scripts = only active when you enable it  
- ❌ No encryption at rest
- ❌ No encryption in transit
- ❌ No authentication required

### Network Security

**Current:** Unencrypted WebSocket (`ws://`)
- Commands sent in plaintext
- Anyone on your WiFi can monitor traffic
- No certificate validation

**For Production:** Would need:
- SSL/TLS (`wss://` with valid certificate)
- Authentication tokens
- End-to-end encryption
- Rate limiting
- IP whitelisting

### Risk Assessment for "Lending Laptop" Use Case

**LOW RISK** because:
- ✅ You control when it's active (start/stop scripts)
- ✅ Only works on your WiFi
- ✅ Person already has physical access anyway
- ✅ Temporary (disable when laptop returned)

**HIGHER RISK** if:
- ❌ Left running permanently
- ❌ Used on public WiFi
- ❌ Sensitive data on the Mac
- ❌ Untrusted network environment

---

## 🚀 Future Improvements

Ideas for making this production-ready:

### Security Enhancements
- [ ] Store password in macOS Keychain
- [ ] Implement SSL/TLS (`wss://`)
- [ ] Add authentication (tokens, challenge-response)
- [ ] Rate limiting (prevent brute force)
- [ ] Audit logging
- [ ] Time-based access (auto-expire after X hours)

### Architecture
- [ ] Cloud relay server deployment guide
- [ ] Docker containers
- [ ] Multiple Mac support (choose which to unlock)
- [ ] Push notifications when unlock triggered
- [ ] Web UI password change (no recompile needed)

### Features
- [ ] Unlock verification (did it actually unlock?)
- [ ] Lock command (lock the Mac remotely)
- [ ] Status check (is Mac locked or unlocked?)
- [ ] Wake-on-LAN integration
- [ ] Mobile app (iOS/Android)

---

## 📚 Additional Resources

### Documentation

- [macOS LaunchDaemon Documentation](https://developer.apple.com/library/archive/documentation/MacOSX/Conceptual/BPSystemStartup/Chapters/CreatingLaunchdJobs.html)
- [AppleScript Reference](https://developer.apple.com/library/archive/documentation/AppleScript/Conceptual/AppleScriptLangGuide/introduction/ASLR_intro.html)
- [Accessibility API](https://developer.apple.com/documentation/applicationservices/accessibility)
- [WebSocket Protocol (RFC 6455)](https://tools.ietf.org/html/rfc6455)

### Similar Projects

- [NoMAD Login AD](https://nomad.menu/products/#nomad-login-ad) - Enterprise Mac authentication
- [Unlox](https://unlox.it/) - Apple Watch-based Mac unlock
- [MacID](https://macid.co/) - Touch ID Mac unlock from iPhone

### Security Research

- [macOS Security and Privacy Guide](https://github.com/drduh/macOS-Security-and-Privacy-Guide)
- [Automating Mac Setup with AppleScript](https://aplawrence.com/MacOSX/applescript.html)

---

## 📝 License

MIT License - See LICENSE file for details.

This project is provided as-is for educational and personal use. Use at your own risk.

---

## 👏 Acknowledgments

- Built for the practical use case of lending laptops while maintaining convenience
- Inspired by the need for simple, trusted remote Mac access
- Thanks to the Swift, Node.js, and AppleScript communities

---

## 📞 Support

For issues or questions:
- Check the [Troubleshooting](#-troubleshooting) section first
- Review logs: `/tmp/unlock-relay.log` and `/tmp/unlock-agent.log`
- Verify Terminal has Accessibility permissions
- Ensure Mac and phone are on the same WiFi network

---

**Enjoy secure, convenient remote unlocking! 🔓**
