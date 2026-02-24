# 🔓 Remote Mac Unlock

> **Unlock your Mac from your phone on the same WiFi**

A simple system for unlocking your locked Mac screen from your phone. Perfect for when you lend your laptop to someone.

⚠️ **Security Note:** Password is stored in plaintext in the code. Only works on same WiFi. Best for temporary lending scenarios.

📚 **[Full Documentation →](README-DETAILED.md)**

---

## 🚀 Quick Start

### Prerequisites
- macOS 10.15+ with Xcode tools: `xcode-select --install`
- Node.js 14+: [nodejs.org](https://nodejs.org/)
- Admin access

### 1. Install Dependencies

```bash
cd server
npm install
```

### 2. Set Your Password

Edit `macos-agent/UnlockAgent.swift` line 14:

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

**System Settings → Privacy & Security → Accessibility → Add Terminal**

### 5. Start It

**Option A: Double-click (easiest)**

Double-click `Start Unlock.command` in the project folder

**Option B: Terminal**

```bash
./start-unlock.sh
```

You'll see:
```
📱 To unlock this Mac from your phone:
   Go to: http://192.168.1.X:8080
```

### 6. Use It

1. Open that URL on your phone (same WiFi required)
2. Lock your Mac: **Cmd+Ctrl+Q**
3. Click **UNLOCK** button on phone
4. Mac unlocks! 🎉

### 7. Stop It

**Option A: Double-click `Stop Unlock.command`**

**Option B: Terminal**

```bash
./stop-unlock.sh
```

---

## 💡 Use Case: Lending Your Laptop

**Scenario:** You're lending your laptop but don't want to share your password.

**Solution:**
1. Double-click `Start Unlock.command` (or run `./start-unlock.sh`)
2. Show them the URL on their phone
3. They can unlock without knowing your password
4. Double-click `Stop Unlock.command` when they return it (or run `./stop-unlock.sh`)

Only works on same WiFi. You control when it's active.

---

## 🔐 Changing Password

### Quick Method

1. **Edit the password:**
   ```bash
   nano macos-agent/UnlockAgent.swift
   ```
   Change line 14: `let unlockPassword = "YOUR_NEW_PASSWORD"`

2. **Recompile:**
   ```bash
   cd macos-agent
   swiftc -O UnlockAgent.swift -o UnlockAgent
   cp UnlockAgent UnlockAgent.app/Contents/MacOS/UnlockAgent
   ```

3. **Restart:**
   ```bash
   ./stop-unlock.sh && ./start-unlock.sh
   ```

**⚠️ Important:** Don't commit `UnlockAgent.swift` to Git! It's already in `.gitignore`.

---

## 🛠️ Troubleshooting

### "Permission denied" when running scripts

```bash
chmod +x start-unlock.sh stop-unlock.sh Start\ Unlock.command Stop\ Unlock.command
```

### Password doesn't type

**Grant Terminal accessibility:**
1. **System Settings → Privacy & Security → Accessibility**
2. Click 🔒 to unlock
3. Click **+** and add **Terminal.app**
4. Restart: `./stop-unlock.sh && ./start-unlock.sh`

### "Port 8080 already in use"

```bash
lsof -ti :8080 | xargs kill -9
```

### Phone can't connect

- ✅ Both on same WiFi?
- ✅ Mac's firewall allows connections?
- ✅ Try the exact IP from `start-unlock.sh` output

### Button doesn't work

Make sure your Mac is **locked** first (Cmd+Ctrl+Q). If unlocked, keystrokes go to the wrong window.

---

## 📁 What's in Here

```
external_unlock/
├── Start Unlock.command    # 🖱️ Double-click to start
├── Stop Unlock.command     # 🖱️ Double-click to stop
├── start-unlock.sh         # ⭐ One command to start
├── stop-unlock.sh          # ⭐ One command to stop
├── server/
│   ├── server.js           # WebSocket relay
│   ├── index.html          # Web interface
│   └── package.json
├── macos-agent/
│   ├── UnlockAgent.swift   # Source (edit password here)
│   └── UnlockAgent         # Compiled binary
└── README-DETAILED.md      # Full documentation
```

---

## ✅ What Works

- ✅ Lock screen unlock
- ✅ Screen saver unlock
- ✅ Same WiFi access
- ✅ Simple start/stop control

## ❌ What Doesn't Work

- ❌ Login window (macOS security restriction)
- ❌ FileVault boot screen
- ❌ Internet access (localhost only)

---

## 🔒 Security Warnings

- Password stored in **plaintext** in source and binary
- No encryption (`ws://` not `wss://`)
- No authentication
- Anyone on your WiFi can unlock

**Safe for:** Lending laptop temporarily, trusted networks, controlled scenarios

**NOT safe for:** Work machines, public WiFi, permanent installations, sensitive data

---

## 📚 More Info

For detailed documentation, troubleshooting, security deep-dive, and advanced setup:

**[Read Full Documentation →](README-DETAILED.md)**

Topics covered:
- Architecture details
- LaunchDaemon installation
- Security analysis
- Network setup
- Advanced troubleshooting
- Project structure
- Future improvements

---

## 📝 License

MIT License - Use at your own risk.

---

**Need help?** Check [README-DETAILED.md](README-DETAILED.md) for comprehensive documentation.
