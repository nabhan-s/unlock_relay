#!/bin/bash

# ════════════════════════════════════════════════════════════════════════════
# Remote Unlock Agent - Status Checker
# ════════════════════════════════════════════════════════════════════════════
#
# This script checks the status of the unlock agent and displays:
# 1. Daemon load status
# 2. Process information
# 3. Recent log entries
# 4. Accessibility permissions status
#
# ════════════════════════════════════════════════════════════════════════════

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
MAGENTA='\033[0;35m'
NC='\033[0m' # No Color

# Configuration
BINARY_NAME="UnlockAgent"
BINARY_PATH="/usr/local/bin/${BINARY_NAME}"
PLIST_NAME="com.nabhan.unlocker.plist"
PLIST_PATH="/Library/LaunchDaemons/${PLIST_NAME}"
LOG_FILE="/tmp/unlocker.log"
ERR_FILE="/tmp/unlocker.err"

# ════════════════════════════════════════════════════════════════════════════
# Helper Functions
# ════════════════════════════════════════════════════════════════════════════

print_header() {
    echo -e "${CYAN}╔════════════════════════════════════════════════════════════╗${NC}"
    echo -e "${CYAN}║  📊 Remote Unlock Agent - Status                           ║${NC}"
    echo -e "${CYAN}╚════════════════════════════════════════════════════════════╝${NC}"
    echo
}

print_section() {
    echo
    echo -e "${MAGENTA}━━━ $1 ━━━${NC}"
    echo
}

print_item() {
    echo -e "${BLUE}▸${NC} $1: ${2}"
}

print_status() {
    local status=$1
    local message=$2
    
    if [ "$status" = "ok" ]; then
        echo -e "${GREEN}✓${NC} ${message}"
    elif [ "$status" = "warn" ]; then
        echo -e "${YELLOW}⚠${NC} ${message}"
    else
        echo -e "${RED}✗${NC} ${message}"
    fi
}

# ════════════════════════════════════════════════════════════════════════════
# Status Checks
# ════════════════════════════════════════════════════════════════════════════

check_binary() {
    print_section "Binary Installation"
    
    if [ -f "${BINARY_PATH}" ]; then
        print_status "ok" "Binary exists: ${BINARY_PATH}"
        
        local size=$(du -h "${BINARY_PATH}" | awk '{print $1}')
        print_item "Size" "${size}"
        
        local perms=$(ls -l "${BINARY_PATH}" | awk '{print $1}')
        print_item "Permissions" "${perms}"
        
        local owner=$(ls -l "${BINARY_PATH}" | awk '{print $3":"$4}')
        print_item "Owner" "${owner}"
    else
        print_status "error" "Binary NOT found: ${BINARY_PATH}"
        return 1
    fi
}

check_plist() {
    print_section "LaunchDaemon Configuration"
    
    if [ -f "${PLIST_PATH}" ]; then
        print_status "ok" "Plist exists: ${PLIST_PATH}"
        
        local perms=$(ls -l "${PLIST_PATH}" | awk '{print $1}')
        print_item "Permissions" "${perms}"
        
        local owner=$(ls -l "${PLIST_PATH}" | awk '{print $3":"$4}')
        print_item "Owner" "${owner}"
    else
        print_status "error" "Plist NOT found: ${PLIST_PATH}"
        return 1
    fi
}

check_daemon_status() {
    print_section "Daemon Status"
    
    if launchctl list | grep -q "com.nabhan.unlocker"; then
        print_status "ok" "Daemon is loaded"
        
        # Get daemon info
        local info=$(launchctl list com.nabhan.unlocker 2>/dev/null)
        
        if echo "$info" | grep -q "PID"; then
            local pid=$(echo "$info" | grep "PID" | awk '{print $3}')
            if [ "$pid" != "-" ] && [ -n "$pid" ]; then
                print_item "PID" "${pid}"
                print_status "ok" "Process is running"
            else
                print_status "warn" "Daemon loaded but not running"
            fi
        fi
        
        if echo "$info" | grep -q "LastExitStatus"; then
            local exit_status=$(echo "$info" | grep "LastExitStatus" | awk '{print $3}')
            if [ "$exit_status" != "0" ] && [ -n "$exit_status" ]; then
                print_status "warn" "Last exit status: ${exit_status}"
            fi
        fi
    else
        print_status "error" "Daemon is NOT loaded"
        echo
        echo "To load the daemon, run:"
        echo "  sudo launchctl load -w ${PLIST_PATH}"
        return 1
    fi
}

check_process() {
    print_section "Process Information"
    
    if pgrep -f "UnlockAgent" > /dev/null; then
        local pid=$(pgrep -f "UnlockAgent")
        print_status "ok" "Process is running (PID: ${pid})"
        
        # Get process info
        if command -v ps &> /dev/null; then
            echo
            ps -p "${pid}" -o pid,ppid,%cpu,%mem,vsz,rss,start,time,command 2>/dev/null || true
        fi
    else
        print_status "warn" "Process is NOT running"
    fi
}

check_accessibility() {
    print_section "Accessibility Permissions"
    
    # Note: Checking accessibility permissions for the binary requires it to be running
    # and attempt to use accessibility features, or manual verification
    
    echo -e "${YELLOW}ℹ${NC}  Accessibility permissions must be verified manually:"
    echo "   System Settings → Privacy & Security → Accessibility"
    echo
    echo "   Look for: ${BINARY_PATH}"
    echo
    
    if [ -f "${LOG_FILE}" ]; then
        if grep -q "Accessibility permissions: GRANTED" "${LOG_FILE}" 2>/dev/null; then
            print_status "ok" "Log indicates accessibility permissions are granted"
        elif grep -q "does NOT have accessibility permissions" "${LOG_FILE}" 2>/dev/null; then
            print_status "error" "Log indicates accessibility permissions are NOT granted"
        else
            print_status "warn" "Unable to determine accessibility status from logs"
        fi
    fi
}

check_logs() {
    print_section "Recent Logs"
    
    if [ -f "${LOG_FILE}" ]; then
        local lines=$(wc -l < "${LOG_FILE}")
        print_item "Log file" "${LOG_FILE} (${lines} lines)"
        
        echo
        echo -e "${CYAN}Last 15 entries:${NC}"
        echo -e "${BLUE}────────────────────────────────────────────────────────────${NC}"
        tail -n 15 "${LOG_FILE}" 2>/dev/null || echo "Unable to read log file"
        echo -e "${BLUE}────────────────────────────────────────────────────────────${NC}"
    else
        print_status "warn" "Log file not found: ${LOG_FILE}"
    fi
    
    echo
    
    if [ -f "${ERR_FILE}" ]; then
        local err_lines=$(wc -l < "${ERR_FILE}")
        
        if [ "$err_lines" -gt 0 ]; then
            print_status "warn" "Error log has ${err_lines} entries"
            echo
            echo -e "${RED}Recent errors:${NC}"
            echo -e "${RED}────────────────────────────────────────────────────────────${NC}"
            tail -n 10 "${ERR_FILE}" 2>/dev/null || echo "Unable to read error log"
            echo -e "${RED}────────────────────────────────────────────────────────────${NC}"
        else
            print_status "ok" "No errors in error log"
        fi
    else
        print_status "ok" "No error log file (no errors)"
    fi
}

check_network() {
    print_section "Network Connectivity"
    
    if [ -f "${LOG_FILE}" ]; then
        echo -e "${CYAN}Checking connection status from logs...${NC}"
        echo
        
        if grep -q "Connected successfully" "${LOG_FILE}" 2>/dev/null | tail -n 1; then
            print_status "ok" "Agent has established WebSocket connection"
            
            # Show last connection message
            local last_connect=$(grep "Connected successfully" "${LOG_FILE}" 2>/dev/null | tail -n 1)
            if [ -n "$last_connect" ]; then
                echo "   ${last_connect}"
            fi
        elif grep -q "Connecting to" "${LOG_FILE}" 2>/dev/null; then
            print_status "warn" "Agent is attempting to connect"
            
            local last_attempt=$(grep "Connecting to" "${LOG_FILE}" 2>/dev/null | tail -n 1)
            if [ -n "$last_attempt" ]; then
                echo "   ${last_attempt}"
            fi
        else
            print_status "warn" "No connection attempts found in logs"
        fi
    fi
}

print_commands() {
    print_section "Useful Commands"
    
    echo -e "${CYAN}View logs:${NC}"
    echo "  tail -f ${LOG_FILE}"
    echo "  tail -f ${ERR_FILE}"
    echo
    echo -e "${CYAN}Control daemon:${NC}"
    echo "  sudo launchctl unload ${PLIST_PATH}"
    echo "  sudo launchctl load -w ${PLIST_PATH}"
    echo "  sudo launchctl kickstart -k system/com.nabhan.unlocker"
    echo
    echo -e "${CYAN}Manual test:${NC}"
    echo "  sudo ${BINARY_PATH}"
    echo
    echo -e "${CYAN}Uninstall:${NC}"
    echo "  sudo $(dirname "$0")/uninstall.sh"
    echo
}

# ════════════════════════════════════════════════════════════════════════════
# Main Status Check
# ════════════════════════════════════════════════════════════════════════════

main() {
    print_header
    
    # Run all checks
    check_binary
    check_plist
    check_daemon_status
    check_process
    check_accessibility
    check_network
    check_logs
    print_commands
    
    echo
}

# Run main status check
main
