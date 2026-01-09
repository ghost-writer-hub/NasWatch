#!/bin/bash
set -euo pipefail

CURRENT_USER="$(id -un)"
INSTALL_BIN="$HOME/.local/bin/plex-mount-keeper.sh"
INSTALL_PLIST="$HOME/Library/LaunchAgents/com.sisyphus.plex-mount-keeper.plist"

echo "Uninstalling Plex SMB Mount Keeper for user: $CURRENT_USER..."

launchctl unload -w "$INSTALL_PLIST" 2>/dev/null || true

rm -f "$INSTALL_BIN"
rm -f "$INSTALL_PLIST"

echo ""
echo "Uninstallation complete!"
echo "Log files preserved in ~/Library/Logs/"