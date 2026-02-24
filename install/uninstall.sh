#!/bin/bash

# ════════════════════════════════════════════════════════════════════════════
# Remote Unlock Agent - Uninstaller
# ════════════════════════════════════════════════════════════════════════════
#
# This script removes the unlock agent completely:
# 1. Unloads the LaunchDaemon
# 2. Removes the plist file
# 3. Removes the binary
# 4. Cleans up log files (optional)
#
# ════════════════════════════════════════════════════════════════════════════

set -e  # Exit on error

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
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
    echo -e "${CYAN}║  🗑️  Remote Unlock Agent - Uninstaller                     ║${NC}"
    echo -e "${CYAN}╚════════════════════════════════════════════════════════════╝${NC}"
    echo
}

print_step() {
    echo -e "${BLUE}▶${NC} $1"
}

print_success() {
    echo -e "${GREEN}✓${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}⚠${NC} $1"
}

print_error() {
    echo -e "${RED}✗${NC} $1"
}

check_root() {
    if [ "$EUID" -ne 0 ]; then
        print_error "This script must be run as root (use sudo)"
        exit 1
    fi
}

confirm_uninstall() {
    echo -e "${YELLOW}This will completely remove the Remote Unlock agent.${NC}"
    echo
    read -p "Are you sure you want to continue? (y/N) " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        echo "Uninstall cancelled."
        exit 0
    fi
    echo
}

# ════════════════════════════════════════════════════════════════════════════
# Uninstallation Steps
# ════════════════════════════════════════════════════════════════════════════

unload_daemon() {
    print_step "Unloading LaunchDaemon..."
    
    if launchctl list | grep -q "com.nabhan.unlocker"; then
        if launchctl unload "${PLIST_PATH}" 2>/dev/null; then
            print_success "Daemon unloaded"
        else
            # Try bootout for newer macOS versions
            if launchctl bootout system "${PLIST_PATH}" 2>/dev/null; then
                print_success "Daemon unloaded (using bootout)"
            else
                print_warning "Could not unload daemon (it may not be running)"
            fi
        fi
        
        # Give it a moment to fully stop
        sleep 2
    else
        print_warning "Daemon not currently loaded"
    fi
}

remove_plist() {
    print_step "Removing LaunchDaemon plist..."
    
    if [ -f "${PLIST_PATH}" ]; then
        rm -f "${PLIST_PATH}"
        print_success "Plist removed: ${PLIST_PATH}"
    else
        print_warning "Plist not found: ${PLIST_PATH}"
    fi
}

remove_binary() {
    print_step "Removing binary..."
    
    if [ -f "${BINARY_PATH}" ]; then
        rm -f "${BINARY_PATH}"
        print_success "Binary removed: ${BINARY_PATH}"
    else
        print_warning "Binary not found: ${BINARY_PATH}"
    fi
}

cleanup_logs() {
    print_step "Cleaning up log files..."
    
    local removed=0
    
    if [ -f "${LOG_FILE}" ]; then
        rm -f "${LOG_FILE}"
        ((removed++))
    fi
    
    if [ -f "${ERR_FILE}" ]; then
        rm -f "${ERR_FILE}"
        ((removed++))
    fi
    
    # Also remove any backup plist files
    rm -f /Library/LaunchDaemons/com.nabhan.unlocker.plist.backup.* 2>/dev/null || true
    
    if [ $removed -gt 0 ]; then
        print_success "Log files cleaned up"
    else
        print_warning "No log files found to clean"
    fi
}

verify_removal() {
    print_step "Verifying removal..."
    
    local issues=0
    
    if [ -f "${BINARY_PATH}" ]; then
        print_error "Binary still exists: ${BINARY_PATH}"
        ((issues++))
    fi
    
    if [ -f "${PLIST_PATH}" ]; then
        print_error "Plist still exists: ${PLIST_PATH}"
        ((issues++))
    fi
    
    if launchctl list | grep -q "com.nabhan.unlocker"; then
        print_error "Daemon still loaded"
        ((issues++))
    fi
    
    if [ $issues -eq 0 ]; then
        print_success "All components removed successfully"
        return 0
    else
        print_warning "Some components could not be removed"
        return 1
    fi
}

print_completion() {
    echo
    echo -e "${GREEN}╔════════════════════════════════════════════════════════════╗${NC}"
    echo -e "${GREEN}║  ✅ Uninstallation Complete!                               ║${NC}"
    echo -e "${GREEN}╚════════════════════════════════════════════════════════════╝${NC}"
    echo
    echo -e "${CYAN}The Remote Unlock agent has been removed from your system.${NC}"
    echo
    echo -e "${YELLOW}Note:${NC} You may want to manually remove Accessibility permissions:"
    echo "  1. Open System Settings"
    echo "  2. Go to: Privacy & Security → Accessibility"
    echo "  3. Find 'UnlockAgent' in the list"
    echo "  4. Click the '-' button to remove it"
    echo
}

# ════════════════════════════════════════════════════════════════════════════
# Main Uninstallation Flow
# ════════════════════════════════════════════════════════════════════════════

main() {
    print_header
    
    check_root
    confirm_uninstall
    
    # Uninstallation steps
    unload_daemon
    remove_plist
    remove_binary
    cleanup_logs
    
    echo
    
    # Verification
    if verify_removal; then
        print_completion
    else
        echo
        print_warning "Uninstallation completed with some issues"
        echo "You may need to manually remove remaining components"
    fi
}

# Run main uninstallation
main
