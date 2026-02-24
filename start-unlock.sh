#!/bin/bash

# Remote Mac Unlock - Quick Start Script
# This script starts both the relay server and the agent, then displays
# the URL that others can visit on their phone (same WiFi required)

set -e

# Colors for output
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
BOLD='\033[1m'
NC='\033[0m' # No Color

echo -e "${BOLD}🔓 Starting Remote Mac Unlock System${NC}"
echo ""

# Get the directory where this script is located
SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
SERVER_DIR="$SCRIPT_DIR/server"
AGENT_DIR="$SCRIPT_DIR/macos-agent"

# Get local IP address
LOCAL_IP=$(ifconfig | grep "inet " | grep -v 127.0.0.1 | awk '{print $2}' | head -1)

if [ -z "$LOCAL_IP" ]; then
    echo -e "${RED}❌ Could not detect local IP address${NC}"
    echo "Make sure you're connected to WiFi"
    exit 1
fi

echo -e "${BLUE}📡 Detected local IP: ${BOLD}$LOCAL_IP${NC}"
echo ""

# Check if port 8080 is already in use
if lsof -Pi :8080 -sTCP:LISTEN -t >/dev/null 2>&1; then
    echo -e "${YELLOW}⚠️  Relay server already running (port 8080 in use)${NC}"
else
    echo -e "${GREEN}🚀 Starting relay server...${NC}"
    cd "$SERVER_DIR"
    nohup node server.js > /tmp/unlock-relay.log 2>&1 &
    RELAY_PID=$!
    echo "   PID: $RELAY_PID"
    sleep 2
fi

# Check if agent is already running
if pgrep -f "UnlockAgent.*/Contents/MacOS/UnlockAgent" > /dev/null 2>&1; then
    echo -e "${YELLOW}⚠️  Agent already running${NC}"
else
    echo -e "${GREEN}🚀 Starting unlock agent...${NC}"
    nohup "$AGENT_DIR/UnlockAgent.app/Contents/MacOS/UnlockAgent" "ws://$LOCAL_IP:8080" > /tmp/unlock-agent.log 2>&1 &
    AGENT_PID=$!
    echo "   PID: $AGENT_PID"
    sleep 2
fi

echo ""
echo -e "${BOLD}═══════════════════════════════════════════════════════════${NC}"
echo -e "${GREEN}✅ Remote Unlock is now active!${NC}"
echo -e "${BOLD}═══════════════════════════════════════════════════════════${NC}"
echo ""
echo -e "${BOLD}📱 To unlock this Mac from your phone:${NC}"
echo ""
echo -e "   1. Make sure your phone is on the ${BOLD}same WiFi${NC}"
echo -e "   2. Open a browser on your phone"
echo -e "   3. Go to: ${BLUE}${BOLD}http://$LOCAL_IP:8080${NC}"
echo ""
echo -e "${BOLD}🔒 To test:${NC}"
echo -e "   1. Lock this Mac (Cmd+Ctrl+Q)"
echo -e "   2. On your phone, click the ${GREEN}UNLOCK${NC} button"
echo -e "   3. Mac should unlock automatically!"
echo ""
echo -e "${YELLOW}⚠️  Note: This only works on your local WiFi network${NC}"
echo -e "${YELLOW}    For remote (internet) access, you need a cloud server${NC}"
echo ""
echo -e "${BOLD}═══════════════════════════════════════════════════════════${NC}"
echo ""
echo -e "Logs:"
echo -e "  Relay: ${BLUE}tail -f /tmp/unlock-relay.log${NC}"
echo -e "  Agent: ${BLUE}tail -f /tmp/unlock-agent.log${NC}"
echo ""
echo -e "To stop: ${RED}./stop-unlock.sh${NC}"
echo ""
