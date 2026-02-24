#!/usr/bin/env swift

import Foundation
import CoreGraphics
import ApplicationServices

// ════════════════════════════════════════════════════════════════════════════
// MARK: - Configuration
// ════════════════════════════════════════════════════════════════════════════

/// ⚠️ SECURITY WARNING: This is a PoC only!
/// Your password is stored in PLAINTEXT in this binary and in memory.
/// DO NOT use this in production without proper security measures.
let unlockPassword = "YOUR_PASSWORD_HERE"  // ← CHANGE THIS TO YOUR ACTUAL PASSWORD

/// WebSocket server URL (can be overridden via command-line argument)
var serverURL = "ws://localhost:8080"

// ════════════════════════════════════════════════════════════════════════════
// MARK: - Global State
// ════════════════════════════════════════════════════════════════════════════

var webSocketTask: URLSessionWebSocketTask?
var reconnectDelay: TimeInterval = 1.0
let maxReconnectDelay: TimeInterval = 60.0
let minReconnectDelay: TimeInterval = 1.0
var isConnecting = false

// ════════════════════════════════════════════════════════════════════════════
// MARK: - Logging
// ════════════════════════════════════════════════════════════════════════════

func log(_ message: String, level: String = "INFO") {
    let timestamp = ISO8601DateFormatter().string(from: Date())
    print("[\(timestamp)] [\(level)] \(message)")
    fflush(stdout)
}

// ════════════════════════════════════════════════════════════════════════════
// MARK: - Accessibility Permissions Check
// ════════════════════════════════════════════════════════════════════════════

func checkAccessibilityPermissions() -> Bool {
    let trusted = AXIsProcessTrusted()
    if !trusted {
        log("⚠️  WARNING: This process does NOT have accessibility permissions!", level: "WARN")
        log("You must grant accessibility access in:", level: "WARN")
        log("  System Settings → Privacy & Security → Accessibility", level: "WARN")
        log("  Then add: /usr/local/bin/UnlockAgent", level: "WARN")
        log("Keystroke simulation will NOT work until permissions are granted.", level: "WARN")
    } else {
        log("✅ Accessibility permissions: GRANTED", level: "INFO")
    }
    return trusted
}

// ════════════════════════════════════════════════════════════════════════════
// MARK: - Keystroke Simulation
// ════════════════════════════════════════════════════════════════════════════

/// Map characters to their virtual key codes and shift requirements
func virtualKeyCode(for character: Character) -> (keyCode: CGKeyCode, needsShift: Bool)? {
    let char = String(character).lowercased().first ?? character
    
    // Letter keys
    let letterMap: [Character: CGKeyCode] = [
        "a": 0, "b": 11, "c": 8, "d": 2, "e": 14, "f": 3, "g": 5, "h": 4,
        "i": 34, "j": 38, "k": 40, "l": 37, "m": 46, "n": 45, "o": 31,
        "p": 35, "q": 12, "r": 15, "s": 1, "t": 17, "u": 32, "v": 9,
        "w": 13, "x": 7, "y": 16, "z": 6
    ]
    
    // Number keys (top row)
    let numberMap: [Character: CGKeyCode] = [
        "1": 18, "2": 19, "3": 20, "4": 21, "5": 23,
        "6": 22, "7": 26, "8": 28, "9": 25, "0": 29
    ]
    
    // Special characters that DON'T need shift
    let specialMap: [Character: CGKeyCode] = [
        " ": 49,  // Space
        "`": 50, "-": 27, "=": 24, "[": 33, "]": 30,
        "\\": 42, ";": 41, "'": 39, ",": 43, ".": 47, "/": 44
    ]
    
    // Shifted characters (symbols above numbers and shifted punctuation)
    let shiftedMap: [Character: CGKeyCode] = [
        "!": 18, "@": 19, "#": 20, "$": 21, "%": 23,
        "^": 22, "&": 26, "*": 28, "(": 25, ")": 29,
        "~": 50, "_": 27, "+": 24, "{": 33, "}": 30,
        "|": 42, ":": 41, "\"": 39, "<": 43, ">": 47, "?": 44
    ]
    
    // Check if character is uppercase letter
    if character.isUppercase && character.isLetter {
        if let keyCode = letterMap[char] {
            return (keyCode, true)
        }
    }
    
    // Check shifted characters
    if let keyCode = shiftedMap[character] {
        return (keyCode, true)
    }
    
    // Check letters
    if let keyCode = letterMap[char] {
        return (keyCode, false)
    }
    
    // Check numbers
    if let keyCode = numberMap[char] {
        return (keyCode, false)
    }
    
    // Check special characters
    if let keyCode = specialMap[character] {
        return (keyCode, false)
    }
    
    log("⚠️  Unknown character: '\(character)' - will be skipped", level: "WARN")
    return nil
}

/// Simulate typing a single character
func typeCharacter(_ character: Character) {
    guard let (keyCode, needsShift) = virtualKeyCode(for: character) else {
        return
    }
    
    // Create event source (kCGHIDEventTap simulates hardware input)
    let eventSource = CGEventSource(stateID: .hidSystemState)
    
    // Press Shift if needed
    if needsShift {
        let shiftDown = CGEvent(keyboardEventSource: eventSource, virtualKey: 56, keyDown: true)
        shiftDown?.post(tap: .cghidEventTap)
        usleep(10_000) // 10ms delay
    }
    
    // Key down
    let keyDown = CGEvent(keyboardEventSource: eventSource, virtualKey: keyCode, keyDown: true)
    keyDown?.post(tap: .cghidEventTap)
    
    // Small delay between down and up
    usleep(50_000) // 50ms
    
    // Key up
    let keyUp = CGEvent(keyboardEventSource: eventSource, virtualKey: keyCode, keyDown: false)
    keyUp?.post(tap: .cghidEventTap)
    
    // Release Shift if it was pressed
    if needsShift {
        usleep(10_000) // 10ms delay
        let shiftUp = CGEvent(keyboardEventSource: eventSource, virtualKey: 56, keyDown: false)
        shiftUp?.post(tap: .cghidEventTap)
    }
    
    // Delay before next character
    usleep(50_000) // 50ms between characters
}

/// Type the password and press Return
func typePassword(_ password: String) {
    log("🔓 Typing password...", level: "INFO")
    
    // Check permissions before attempting
    guard checkAccessibilityPermissions() else {
        log("❌ Cannot type password: No accessibility permissions", level: "ERROR")
        return
    }
    
    // Type each character
    for char in password {
        typeCharacter(char)
    }
    
    // Press Return key (key code 36)
    log("⏎ Pressing Return key", level: "INFO")
    let eventSource = CGEventSource(stateID: .hidSystemState)
    
    let returnDown = CGEvent(keyboardEventSource: eventSource, virtualKey: 36, keyDown: true)
    returnDown?.post(tap: .cghidEventTap)
    
    usleep(50_000) // 50ms
    
    let returnUp = CGEvent(keyboardEventSource: eventSource, virtualKey: 36, keyDown: false)
    returnUp?.post(tap: .cghidEventTap)
    
    log("✅ Password entry complete", level: "INFO")
}

// ════════════════════════════════════════════════════════════════════════════
// MARK: - WebSocket Communication
// ════════════════════════════════════════════════════════════════════════════

/// Handle incoming WebSocket messages
func receiveMessage() {
    guard let task = webSocketTask else { return }
    
    task.receive { result in
        switch result {
        case .success(let message):
            switch message {
            case .string(let text):
                handleMessage(text)
            case .data(let data):
                if let text = String(data: data, encoding: .utf8) {
                    handleMessage(text)
                }
            @unknown default:
                log("Unknown message type received", level: "WARN")
            }
            
            // Continue receiving messages
            receiveMessage()
            
        case .failure(let error):
            log("❌ Receive error: \(error.localizedDescription)", level: "ERROR")
            disconnect()
            scheduleReconnect()
        }
    }
}

/// Handle parsed message
func handleMessage(_ text: String) {
    log("📨 Received: \(text)", level: "DEBUG")
    
    guard let data = text.data(using: .utf8),
          let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
        log("⚠️  Failed to parse JSON", level: "WARN")
        return
    }
    
    // Handle UNLOCK command
    if let command = json["command"] as? String, command == "UNLOCK" {
        log("🚨 UNLOCK COMMAND RECEIVED", level: "INFO")
        
        // Perform unlock in background thread
        DispatchQueue.global(qos: .userInitiated).async {
            typePassword(unlockPassword)
        }
    }
    
    // Handle greeting
    if let type = json["type"] as? String, type == "greeting" {
        if let message = json["message"] as? String {
            log("Server: \(message)", level: "INFO")
        }
    }
}

/// Send registration message to identify as Mac client
func registerAsClient() {
    let registration: [String: String] = [
        "type": "register",
        "role": "client"
    ]
    
    guard let jsonData = try? JSONSerialization.data(withJSONObject: registration),
          let jsonString = String(data: jsonData, encoding: .utf8) else {
        log("Failed to create registration message", level: "ERROR")
        return
    }
    
    webSocketTask?.send(.string(jsonString)) { error in
        if let error = error {
            log("Failed to send registration: \(error.localizedDescription)", level: "ERROR")
        } else {
            log("✅ Registered as Mac client", level: "INFO")
        }
    }
}

// ════════════════════════════════════════════════════════════════════════════
// MARK: - Connection Management
// ════════════════════════════════════════════════════════════════════════════

/// Connect to the WebSocket server
func connect() {
    guard !isConnecting else {
        log("Connection attempt already in progress", level: "DEBUG")
        return
    }
    
    isConnecting = true
    log("🔌 Connecting to \(serverURL)...", level: "INFO")
    
    guard let url = URL(string: serverURL) else {
        log("❌ Invalid server URL: \(serverURL)", level: "ERROR")
        isConnecting = false
        scheduleReconnect()
        return
    }
    
    // Create URLSession configuration
    let configuration = URLSessionConfiguration.default
    configuration.timeoutIntervalForRequest = 10
    configuration.timeoutIntervalForResource = 30
    
    let session = URLSession(configuration: configuration)
    webSocketTask = session.webSocketTask(with: url)
    
    webSocketTask?.resume()
    
    // Send registration after a short delay
    DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
        self.registerAsClient()
        self.receiveMessage()
        self.isConnecting = false
        
        // Reset reconnect delay on successful connection
        self.reconnectDelay = self.minReconnectDelay
        log("✅ Connected successfully", level: "INFO")
    }
    
    // Start ping mechanism
    schedulePing()
}

/// Disconnect from server
func disconnect() {
    webSocketTask?.cancel(with: .goingAway, reason: nil)
    webSocketTask = nil
    log("Disconnected from server", level: "INFO")
}

/// Schedule reconnection with exponential backoff
func scheduleReconnect() {
    log("⏱  Reconnecting in \(Int(reconnectDelay)) seconds...", level: "INFO")
    
    DispatchQueue.main.asyncAfter(deadline: .now() + reconnectDelay) {
        self.connect()
    }
    
    // Exponential backoff
    reconnectDelay = min(reconnectDelay * 2, maxReconnectDelay)
}

/// Send periodic ping to keep connection alive
func schedulePing() {
    DispatchQueue.main.asyncAfter(deadline: .now() + 30) {
        guard let task = webSocketTask else { return }
        
        task.sendPing { error in
            if let error = error {
                log("Ping failed: \(error.localizedDescription)", level: "WARN")
                self.disconnect()
                self.scheduleReconnect()
            } else {
                // Schedule next ping
                self.schedulePing()
            }
        }
    }
}

// ════════════════════════════════════════════════════════════════════════════
// MARK: - Network Monitoring
// ════════════════════════════════════════════════════════════════════════════

#if canImport(Network)
import Network

func startNetworkMonitoring() {
    let monitor = NWPathMonitor()
    let queue = DispatchQueue(label: "NetworkMonitor")
    
    monitor.pathUpdateHandler = { path in
        if path.status == .satisfied {
            log("✅ Network is available", level: "INFO")
            
            // Reconnect if not connected
            if webSocketTask == nil && !isConnecting {
                DispatchQueue.main.async {
                    self.connect()
                }
            }
        } else {
            log("❌ Network is unavailable", level: "WARN")
        }
    }
    
    monitor.start(queue: queue)
    log("📡 Network monitoring started", level: "INFO")
}
#endif

// ════════════════════════════════════════════════════════════════════════════
// MARK: - Signal Handling
// ════════════════════════════════════════════════════════════════════════════

func setupSignalHandlers() {
    signal(SIGTERM) { _ in
        log("🛑 SIGTERM received, shutting down...", level: "INFO")
        disconnect()
        exit(0)
    }
    
    signal(SIGINT) { _ in
        log("🛑 SIGINT received, shutting down...", level: "INFO")
        disconnect()
        exit(0)
    }
}

// ════════════════════════════════════════════════════════════════════════════
// MARK: - Main Entry Point
// ════════════════════════════════════════════════════════════════════════════

func main() {
    log("╔════════════════════════════════════════════════════════════╗", level: "INFO")
    log("║  🔓 macOS Remote Unlock Agent                              ║", level: "INFO")
    log("╚════════════════════════════════════════════════════════════╝", level: "INFO")
    log("", level: "INFO")
    
    // Check for command-line argument (server URL)
    if CommandLine.arguments.count > 1 {
        serverURL = CommandLine.arguments[1]
        log("Using server URL from argument: \(serverURL)", level: "INFO")
    } else {
        log("Using default server URL: \(serverURL)", level: "INFO")
        log("To use a different server: UnlockAgent ws://your-server:8080", level: "INFO")
    }
    
    log("", level: "INFO")
    
    // Security warnings
    log("⚠️  SECURITY WARNING: This is a PROOF OF CONCEPT only!", level: "WARN")
    log("⚠️  Your password is stored in PLAINTEXT in this binary.", level: "WARN")
    log("⚠️  WebSocket connection is UNENCRYPTED (ws://, not wss://)", level: "WARN")
    log("⚠️  DO NOT use this in production without proper security!", level: "WARN")
    log("", level: "INFO")
    
    // Check accessibility permissions
    checkAccessibilityPermissions()
    log("", level: "INFO")
    
    // Setup signal handlers for graceful shutdown
    setupSignalHandlers()
    
    // Start network monitoring
    #if canImport(Network)
    startNetworkMonitoring()
    #endif
    
    // Initial connection
    connect()
    
    // Run main loop (keeps process alive)
    log("🚀 Agent started, entering main loop...", level: "INFO")
    log("Press Ctrl+C to stop", level: "INFO")
    log("", level: "INFO")
    
    RunLoop.main.run()
}

// Start the agent
main()
