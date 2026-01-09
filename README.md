# Plex SMB Mount Keeper

A macOS LaunchAgent that ensures an SMB share remains continuously mounted.

## Description

Monitors the `syn2.local:/Plex` SMB share and automatically remounts it to `/Volumes/Plex` if it becomes unavailable. Runs as a background daemon under your user account.

## Requirements

- macOS 12.0 or later
- SMB credentials for `syn2.local` stored in macOS Keychain
- Network access to `syn2.local` (port 445)

## Installation

```bash
cd plex-mount-keeper
./install.sh
```

This will:
- Copy the script to `~/.local/bin/`
- Install the LaunchAgent plist
- Start the service automatically

## Usage

The tool runs automatically after installation. It:
- Checks NAS reachability every 60 seconds
- Verifies mount health when NAS is reachable
- Remounts if missing, incorrect, or broken
- Uses exponential backoff on failures

## Logs

View logs:
```bash
# Live logs
tail -f ~/Library/Logs/plex-mount-keeper.log

# Recent activity
tail -50 ~/Library/Logs/plex-mount-keeper.log
```

Check status:
```bash
launchctl list | grep plex-mount-keeper
```

## Troubleshooting

### Service not running
```bash
# Reload service
launchctl unload ~/Library/LaunchAgents/com.sisyphus.plex-mount-keeper.plist
launchctl load -w ~/Library/LaunchAgents/com.sisyphus.plex-mount-keeper.plist
```

### SMB mount fails
- Verify Keychain has credentials: `security find-internet-password -s syn2.local`
- Test manual mount: `mount -t smbfs -o soft "//syn2.local/Plex" /Volumes/Plex`

### NAS unreachable
- Check network: `ping syn2.local`
- Check SMB port: `nc -z syn2.local 445`

## Uninstallation

```bash
cd plex-mount-keeper
./uninstall.sh
```

This stops the service and removes the files (logs preserved).