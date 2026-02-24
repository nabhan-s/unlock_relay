#!/bin/bash

# Remote Mac Unlock - Shutdown Script
# This script stops the relay server and agent, closing the security opening

# Colors for output
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
BOLD='\033[1m'
NC='\033[0m' # No Color

echo ""
echo -e "${BOLD}🛑 Stopping Remote Mac Unlock System${NC}"
echo ""

# Track if anything was stopped
STOPPED_SOMETHING=false

# Stop relay server (check for port usage instead of process name)
if lsof -Pi :8080 -sTCP:LISTEN -t >/dev/null 2>&1; then
    echo -e "${YELLOW}🔌 Stopping relay server...${NC}"
    PID=$(lsof -ti :8080)
    kill $PID 2>/dev/null
    
    # Wait and verify
    sleep 1
    if lsof -Pi :8080 -sTCP:LISTEN -t >/dev/null 2>&1; then
        echo -e "${RED}   ⚠️  Force killing relay server...${NC}"
        kill -9 $PID 2>/dev/null
    fi
    echo -e "${GREEN}   ✅ Relay server stopped${NC}"
    STOPPED_SOMETHING=true
else
    echo -e "   ℹ️  Relay server not running"
fi

# Stop agent (use more specific pattern to avoid matching other processes)
if pgrep -f "UnlockAgent.*/Contents/MacOS/UnlockAgent" >/dev/null 2>&1; then
    echo -e "${YELLOW}🤖 Stopping unlock agent...${NC}"
    pkill -f "UnlockAgent.*/Contents/MacOS/UnlockAgent"
    
    # Wait and verify
    sleep 1
    if pgrep -f "UnlockAgent.*/Contents/MacOS/UnlockAgent" >/dev/null 2>&1; then
        echo -e "${RED}   ⚠️  Force killing agent...${NC}"
        pkill -9 -f "UnlockAgent.*/Contents/MacOS/UnlockAgent"
    fi
    echo -e "${GREEN}   ✅ Agent stopped${NC}"
    STOPPED_SOMETHING=true
else
    echo -e "   ℹ️  Agent not running"
fi

# Check if port 8080 is still in use
if lsof -Pi :8080 -sTCP:LISTEN -t >/dev/null 2>&1; then
    echo -e "${RED}⚠️  Port 8080 still in use, force closing...${NC}"
    lsof -ti :8080 | xargs kill -9 2>/dev/null || true
    STOPPED_SOMETHING=true
fi

echo ""
if [ "$STOPPED_SOMETHING" = true ]; then
    echo -e "${GREEN}✅ System stopped successfully${NC}"
    echo ""
    echo -e "The unlock system is now ${RED}${BOLD}disabled${NC}."
    echo -e "Your Mac can only be unlocked by typing the password manually."
else
    echo -e "${YELLOW}ℹ️  System was not running${NC}"
fi

echo ""
echo -e "To start again: ${GREEN}./start-unlock.sh${NC}"
echo ""
