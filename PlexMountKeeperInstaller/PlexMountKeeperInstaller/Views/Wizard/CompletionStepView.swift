import SwiftUI

struct CompletionStepView: View {
    @ObservedObject var viewModel: WizardViewModel

    var body: some View {
        VStack(spacing: 30) {
            Spacer()

            // Success icon
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 80))
                .foregroundColor(.green)

            VStack(spacing: 12) {
                Text("Installation Complete!")
                    .font(.largeTitle)
                    .fontWeight(.bold)

                Text("Your SMB share will now stay mounted automatically")
                    .font(.title3)
                    .foregroundColor(.secondary)
            }

            // Quick summary
            GroupBox {
                VStack(spacing: 12) {
                    SummaryRow(icon: "externaldrive.connected.to.line.below", label: "Share", value: "//\(viewModel.effectiveHostname)/\(viewModel.selectedShare?.name ?? "")")
                    Divider()
                    SummaryRow(icon: "folder", label: "Mount Point", value: viewModel.mountPoint)
                    Divider()
                    SummaryRow(icon: "clock.arrow.circlepath", label: "Check Interval", value: "Every 60 seconds")
                }
                .padding(.vertical, 8)
            }
            .frame(maxWidth: 400)

            // Quick actions
            HStack(spacing: 16) {
                Button(action: openMountPoint) {
                    Label("Open Mount", systemImage: "folder")
                }
                .buttonStyle(.bordered)

                Button(action: viewLogs) {
                    Label("View Logs", systemImage: "doc.text")
                }
                .buttonStyle(.bordered)

                Button(action: checkStatus) {
                    Label("Check Status", systemImage: "checkmark.shield")
                }
                .buttonStyle(.bordered)
            }

            Spacer()

            // Uninstall info
            VStack(spacing: 8) {
                Text("To uninstall, run in Terminal:")
                    .font(.caption)
                    .foregroundColor(.secondary)

                Text("launchctl unload ~/Library/LaunchAgents/\(viewModel.buildConfig().launchAgentLabel).plist")
                    .font(.system(.caption, design: .monospaced))
                    .textSelection(.enabled)
                    .padding(8)
                    .background(Color(nsColor: .textBackgroundColor))
                    .cornerRadius(4)
            }
        }
        .padding()
    }

    private func openMountPoint() {
        NSWorkspace.shared.selectFile(nil, inFileViewerRootedAtPath: viewModel.mountPoint)
    }

    private func viewLogs() {
        let logPath = viewModel.buildConfig().logDirectoryPath + "/\(viewModel.buildConfig().logFileName).log"
        NSWorkspace.shared.selectFile(logPath, inFileViewerRootedAtPath: viewModel.buildConfig().logDirectoryPath)
    }

    private func checkStatus() {
        // Open Terminal with launchctl list command
        let script = """
        tell application "Terminal"
            activate
            do script "launchctl list | grep \(viewModel.buildConfig().launchAgentLabel)"
        end tell
        """

        if let appleScript = NSAppleScript(source: script) {
            var error: NSDictionary?
            appleScript.executeAndReturnError(&error)
        }
    }
}

struct SummaryRow: View {
    let icon: String
    let label: String
    let value: String

    var body: some View {
        HStack {
            Image(systemName: icon)
                .foregroundColor(.accentColor)
                .frame(width: 24)

            Text(label)
                .foregroundColor(.secondary)

            Spacer()

            Text(value)
                .fontWeight(.medium)
                .textSelection(.enabled)
        }
    }
}

#Preview {
    CompletionStepView(viewModel: WizardViewModel())
        .frame(width: 600, height: 500)
}
