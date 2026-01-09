#!/bin/bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CURRENT_USER="$(id -un)"
INSTALL_BIN="$HOME/.local/bin/plex-mount-keeper.sh"
INSTALL_PLIST="$HOME/Library/LaunchAgents/com.sisyphus.plex-mount-keeper.plist"
LOG_DIR="$HOME/Library/Logs"

echo "Installing Plex SMB Mount Keeper for user: $CURRENT_USER..."

mkdir -p "$HOME/.local/bin"
mkdir -p "$HOME/Library/LaunchAgents"
mkdir -p "$LOG_DIR"

cp "$SCRIPT_DIR/plex-mount-keeper.sh" "$INSTALL_BIN"
chmod +x "$INSTALL_BIN"

cp "$SCRIPT_DIR/com.sisyphus.plex-mount-keeper.plist" "$INSTALL_PLIST"

launchctl unload "$INSTALL_PLIST" 2>/dev/null || true

launchctl load -w "$INSTALL_PLIST"

echo ""
echo "Installation complete!"
echo ""
echo "View logs:     tail -f $LOG_DIR/plex-mount-keeper.log"
echo "Check status:  launchctl list | grep plex-mount-keeper"
echo "Uninstall:     $SCRIPT_DIR/uninstall.sh"