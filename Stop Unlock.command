#!/bin/bash

# Get the directory where this script is located
SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
cd "$SCRIPT_DIR" || exit 1

echo "🛑 Stopping UnlockRelay from: $SCRIPT_DIR"
echo ""

./stop-unlock.sh

echo ""
echo "Press any key to close this window..."
read -n 1 -s
