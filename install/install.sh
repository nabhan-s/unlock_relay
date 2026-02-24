#!/bin/bash

# ════════════════════════════════════════════════════════════════════════════
# Remote Unlock Agent - Installation Script
# ════════════════════════════════════════════════════════════════════════════
#
# This script:
# 1. Compiles the Swift agent
# 2. Installs it to /usr/local/bin/
# 3. Installs the LaunchDaemon plist
# 4. Loads the daemon
#
# IMPORTANT: You MUST manually grant Accessibility permissions after running!
#
# ════════════════════════════════════════════════════════════════════════════

set -e  # Exit on error

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
MAGENTA='\033[0;35m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color

# Configuration
BINARY_NAME="UnlockAgent"
BINARY_PATH="/usr/local/bin/${BINARY_NAME}"
PLIST_NAME="com.nabhan.unlocker.plist"
PLIST_PATH="/Library/LaunchDaemons/${PLIST_NAME}"
SOURCE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
AGENT_SOURCE="${SOURCE_DIR}/macos-agent/UnlockAgent.swift"
PLIST_SOURCE="${SOURCE_DIR}/install/${PLIST_NAME}"

# ════════════════════════════════════════════════════════════════════════════
# Helper Functions
# ════════════════════════════════════════════════════════════════════════════

print_header() {
    echo -e "${CYAN}╔════════════════════════════════════════════════════════════╗${NC}"
    echo -e "${CYAN}║  🔓 Remote Unlock Agent - Installer                        ║${NC}"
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

check_swift() {
    if ! command -v swiftc &> /dev/null; then
        print_error "Swift compiler not found!"
        echo "Please install Xcode or Command Line Tools:"
        echo "  xcode-select --install"
        exit 1
    fi
    print_success "Swift compiler found: $(swiftc --version | head -n1)"
}

check_password_configured() {
    if grep -q "YOUR_PASSWORD_HERE" "${AGENT_SOURCE}"; then
        print_warning "Password not configured in UnlockAgent.swift!"
        echo
        echo "You MUST edit the following line in ${AGENT_SOURCE}:"
        echo -e "${YELLOW}  let unlockPassword = \"YOUR_PASSWORD_HERE\"${NC}"
        echo
        read -p "Have you already configured your password? (y/N) " -n 1 -r
        echo
        if [[ ! $REPLY =~ ^[Yy]$ ]]; then
            print_error "Please configure your password before continuing"
            exit 1
        fi
    fi
}

# ════════════════════════════════════════════════════════════════════════════
# Installation Steps
# ════════════════════════════════════════════════════════════════════════════

compile_agent() {
    print_step "Compiling Swift agent..."
    
    cd "${SOURCE_DIR}/macos-agent"
    
    # Compile with optimizations
    if swiftc -O -o "${BINARY_NAME}" UnlockAgent.swift; then
        print_success "Compilation successful"
    else
        print_error "Compilation failed"
        exit 1
    fi
}

install_binary() {
    print_step "Installing binary to ${BINARY_PATH}..."
    
    # Create /usr/local/bin if it doesn't exist
    if [ ! -d "/usr/local/bin" ]; then
        mkdir -p /usr/local/bin
        print_success "Created /usr/local/bin"
    fi
    
    # Copy binary
    cp "${SOURCE_DIR}/macos-agent/${BINARY_NAME}" "${BINARY_PATH}"
    
    # Set ownership and permissions
    chown root:wheel "${BINARY_PATH}"
    chmod 755 "${BINARY_PATH}"
    
    print_success "Binary installed and permissions set"
}

install_plist() {
    print_step "Installing LaunchDaemon plist..."
    
    # Check if plist already exists
    if [ -f "${PLIST_PATH}" ]; then
        print_warning "Plist already exists, creating backup..."
        cp "${PLIST_PATH}" "${PLIST_PATH}.backup.$(date +%Y%m%d_%H%M%S)"
    fi
    
    # Copy plist
    cp "${PLIST_SOURCE}" "${PLIST_PATH}"
    
    # Set ownership and permissions
    chown root:wheel "${PLIST_PATH}"
    chmod 644 "${PLIST_PATH}"
    
    print_success "Plist installed and permissions set"
}

unload_existing_daemon() {
    print_step "Checking for existing daemon..."
    
    if launchctl list | grep -q "com.nabhan.unlocker"; then
        print_warning "Daemon is currently running, unloading..."
        launchctl unload "${PLIST_PATH}" 2>/dev/null || true
        sleep 1
        print_success "Existing daemon unloaded"
    else
        print_success "No existing daemon found"
    fi
}

load_daemon() {
    print_step "Loading LaunchDaemon..."
    
    if launchctl load -w "${PLIST_PATH}"; then
        print_success "Daemon loaded successfully"
    else
        print_error "Failed to load daemon"
        echo "Check logs at: /tmp/unlocker.err"
        exit 1
    fi
    
    # Give it a moment to start
    sleep 2
}

verify_installation() {
    print_step "Verifying installation..."
    
    # Check if binary exists and is executable
    if [ -x "${BINARY_PATH}" ]; then
        print_success "Binary is installed and executable"
    else
        print_error "Binary not found or not executable"
        return 1
    fi
    
    # Check if plist exists
    if [ -f "${PLIST_PATH}" ]; then
        print_success "Plist is installed"
    else
        print_error "Plist not found"
        return 1
    fi
    
    # Check if daemon is loaded
    if launchctl list | grep -q "com.nabhan.unlocker"; then
        print_success "Daemon is loaded and running"
    else
        print_warning "Daemon is not running"
        return 1
    fi
}

print_next_steps() {
    echo
    echo -e "${MAGENTA}╔════════════════════════════════════════════════════════════╗${NC}"
    echo -e "${MAGENTA}║  🎉 Installation Complete!                                 ║${NC}"
    echo -e "${MAGENTA}╚════════════════════════════════════════════════════════════╝${NC}"
    echo
    echo -e "${YELLOW}⚠️  CRITICAL: You MUST grant Accessibility permissions!${NC}"
    echo
    echo "1. Open System Settings"
    echo "2. Go to: Privacy & Security → Accessibility"
    echo "3. Click the lock icon and authenticate"
    echo "4. Click the '+' button"
    echo "5. Navigate to and select: ${BINARY_PATH}"
    echo "6. Ensure the checkbox next to UnlockAgent is CHECKED"
    echo
    echo -e "${CYAN}Alternative using Terminal:${NC}"
    echo "  You can try adding it via tccutil (may require SIP modifications):"
    echo "  sudo tccutil add Accessibility com.nabhan.unlocker"
    echo
    echo -e "${CYAN}To check daemon status:${NC}"
    echo "  sudo launchctl list | grep unlocker"
    echo "  tail -f /tmp/unlocker.log"
    echo
    echo -e "${CYAN}To view logs:${NC}"
    echo "  cat /tmp/unlocker.log       # Main log"
    echo "  cat /tmp/unlocker.err       # Error log"
    echo
    echo -e "${CYAN}To uninstall:${NC}"
    echo "  sudo ${SOURCE_DIR}/install/uninstall.sh"
    echo
    echo -e "${RED}⚠️  SECURITY REMINDER:${NC}"
    echo "  - Your password is stored in PLAINTEXT in the binary"
    echo "  - WebSocket connection is UNENCRYPTED (ws://, not wss://)"
    echo "  - This is a PoC only - NOT for production use!"
    echo
}

# ════════════════════════════════════════════════════════════════════════════
# Main Installation Flow
# ════════════════════════════════════════════════════════════════════════════

main() {
    print_header
    
    # Pre-flight checks
    check_root
    check_swift
    check_password_configured
    
    echo
    
    # Installation steps
    compile_agent
    install_binary
    unload_existing_daemon
    install_plist
    load_daemon
    
    echo
    
    # Verification
    if verify_installation; then
        print_next_steps
    else
        print_error "Installation verification failed"
        echo "Check logs at: /tmp/unlocker.err"
        exit 1
    fi
}

# Run main installation
main
