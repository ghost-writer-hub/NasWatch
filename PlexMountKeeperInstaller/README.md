# SMB Mount Keeper Installer

A native macOS SwiftUI wizard that helps you set up the SMB Mount Keeper daemon.

## Features

- **NAS Discovery**: Automatically discovers NAS devices on your local network using Bonjour/mDNS
- **Share Browser**: Lists available SMB shares on your selected NAS
- **Credential Management**: Securely stores credentials in macOS Keychain
- **One-Click Installation**: Installs and configures the mount keeper daemon
- **LaunchAgent Setup**: Automatically starts on login

## Requirements

- macOS 12.0 (Monterey) or later
- Xcode 14.0 or later (for building)

## Building

### Option 1: Using Xcode

1. Open Xcode
2. Create a new macOS App project:
   - Choose **App** template
   - Product Name: `PlexMountKeeperInstaller`
   - Interface: **SwiftUI**
   - Language: **Swift**
   - Uncheck "Use Core Data" and "Include Tests"
3. Delete the auto-generated files (ContentView.swift, etc.)
4. Drag all files from `PlexMountKeeperInstaller/` into the project
5. Configure the project:
   - Set Deployment Target to **macOS 12.0**
   - Disable App Sandbox in Signing & Capabilities
   - Add the entitlements file
   - Update Info.plist with the Bonjour keys
6. Build and run (Cmd+R)

### Option 2: Using Swift Package Manager

```bash
cd PlexMountKeeperInstaller
swift build -c release
```

The built executable will be at `.build/release/PlexMountKeeperInstaller`

### Option 3: Quick Xcode Project Generation

You can use `xcodegen` to generate an Xcode project:

1. Install xcodegen: `brew install xcodegen`
2. Create a `project.yml` file (see below)
3. Run `xcodegen generate`

Example `project.yml`:
```yaml
name: PlexMountKeeperInstaller
options:
  bundleIdPrefix: com.yourname
  deploymentTarget:
    macOS: "12.0"
targets:
  PlexMountKeeperInstaller:
    type: application
    platform: macOS
    sources:
      - PlexMountKeeperInstaller
    settings:
      base:
        INFOPLIST_FILE: PlexMountKeeperInstaller/Info.plist
        CODE_SIGN_ENTITLEMENTS: PlexMountKeeperInstaller/PlexMountKeeperInstaller.entitlements
        ENABLE_APP_SANDBOX: NO
```

## Project Structure

```
PlexMountKeeperInstaller/
├── App/
│   └── PlexMountKeeperInstallerApp.swift   # Main entry point
├── Models/
│   ├── NASDevice.swift                      # Discovered NAS device
│   ├── SMBShare.swift                       # SMB share info
│   ├── InstallationConfig.swift             # Installation configuration
│   └── WizardStep.swift                     # Wizard step enum
├── Services/
│   ├── BonjourDiscoveryService.swift        # Network discovery
│   ├── SMBShareService.swift                # Share listing
│   ├── MountService.swift                   # Mount/unmount operations
│   ├── KeychainService.swift                # Keychain storage
│   ├── ScriptGeneratorService.swift         # Script generation
│   ├── InstallationService.swift            # Installation logic
│   └── ProcessRunner.swift                  # Shell command runner
├── Views/
│   ├── Wizard/
│   │   ├── WizardContainerView.swift        # Main wizard container
│   │   ├── WelcomeStepView.swift            # Step 1: Welcome
│   │   ├── NASDiscoveryStepView.swift       # Step 2: Find NAS
│   │   ├── ShareSelectionStepView.swift     # Step 3: Select share
│   │   ├── CredentialsStepView.swift        # Step 4: Enter credentials
│   │   ├── ConfigurationStepView.swift      # Step 5: Review config
│   │   ├── InstallationStepView.swift       # Step 6: Install
│   │   └── CompletionStepView.swift         # Step 7: Done
│   └── Components/
│       ├── StepIndicatorView.swift          # Progress indicator
│       ├── NASDeviceRow.swift               # Device list row
│       └── ShareRow.swift                   # Share list row
└── Resources/
    └── Assets.xcassets                      # App icons
```

## How It Works

1. **Welcome**: Introduction and system requirements check
2. **NAS Discovery**: Scans for SMB devices using Bonjour (`_smb._tcp`)
3. **Share Selection**: Uses `smbutil view` to list available shares
4. **Credentials**: Tests mount with user credentials, stores in Keychain
5. **Review**: Shows summary of configuration
6. **Install**: Creates daemon script and LaunchAgent plist
7. **Complete**: Shows success and quick actions

## What Gets Installed

- `~/.local/bin/<share>-mount-keeper.sh` - The daemon script
- `~/Library/LaunchAgents/com.user.<share>-mount-keeper.plist` - LaunchAgent config
- Credentials stored in macOS Keychain

## Uninstalling

To remove the mount keeper:

```bash
# Unload the agent
launchctl unload ~/Library/LaunchAgents/com.user.<share>-mount-keeper.plist

# Remove files
rm ~/.local/bin/<share>-mount-keeper.sh
rm ~/Library/LaunchAgents/com.user.<share>-mount-keeper.plist

# Optionally remove credentials
security delete-internet-password -s <nas-hostname>
```

## Notes

- The app is **not sandboxed** because it needs to:
  - Execute `/sbin/mount` and `/usr/sbin/diskutil`
  - Write files to `~/.local/bin/` and `~/Library/LaunchAgents/`
  - Run `launchctl` commands
  - Access `/Volumes/` for mount points

- For distribution outside the Mac App Store, use Hardened Runtime with notarization.

## License

MIT License
