import SwiftUI

struct ConfigurationStepView: View {
    @ObservedObject var viewModel: WizardViewModel
    @State private var showScriptPreview = false

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            VStack(alignment: .leading, spacing: 8) {
                Text("Review Configuration")
                    .font(.title)
                    .fontWeight(.semibold)

                Text("Review your settings before installation. Click Install to set up the mount keeper daemon.")
                    .foregroundColor(.secondary)
            }

            // Configuration summary
            GroupBox("Configuration Summary") {
                VStack(spacing: 16) {
                    ConfigRow(label: "NAS Host", value: viewModel.effectiveHostname)
                    Divider()
                    ConfigRow(label: "Share Name", value: viewModel.selectedShare?.name ?? "-")
                    Divider()
                    ConfigRow(label: "Mount Point", value: viewModel.mountPoint)
                    Divider()
                    ConfigRow(label: "Username", value: viewModel.username)
                    Divider()
                    ConfigRow(label: "Credentials", value: "Stored in Keychain", icon: "lock.shield.fill", iconColor: .green)
                }
                .padding(.vertical, 8)
            }

            // What will be installed
            GroupBox("What Will Be Installed") {
                VStack(alignment: .leading, spacing: 12) {
                    InstallItemRow(
                        icon: "doc.text",
                        title: "Daemon Script",
                        path: viewModel.buildConfig().scriptInstallPath
                    )

                    InstallItemRow(
                        icon: "gearshape",
                        title: "LaunchAgent Configuration",
                        path: viewModel.buildConfig().plistInstallPath
                    )

                    InstallItemRow(
                        icon: "clock.arrow.circlepath",
                        title: "Auto-start on Login",
                        path: "The daemon will start automatically when you log in"
                    )
                }
                .padding(.vertical, 8)
            }

            // Script preview toggle
            DisclosureGroup("Preview Generated Script", isExpanded: $showScriptPreview) {
                ScrollView {
                    Text(ScriptGeneratorService().generateScript(config: viewModel.buildConfig()))
                        .font(.system(.caption, design: .monospaced))
                        .textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(8)
                }
                .frame(height: 150)
                .background(Color(nsColor: .textBackgroundColor))
                .cornerRadius(6)
            }

            Spacer()

            // Warning about startup items
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: "info.circle.fill")
                    .foregroundColor(.orange)

                VStack(alignment: .leading, spacing: 4) {
                    Text("About Startup Items")
                        .fontWeight(.medium)
                    Text("This installer will add a LaunchAgent that runs in the background. The daemon starts automatically when you log in and monitors your network share, reconnecting if the connection drops. You can disable it anytime from System Settings > General > Login Items.")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            .padding()
            .background(Color.orange.opacity(0.1))
            .cornerRadius(8)
        }
    }
}

struct ConfigRow: View {
    let label: String
    let value: String
    var icon: String? = nil
    var iconColor: Color = .accentColor

    var body: some View {
        HStack {
            Text(label)
                .foregroundColor(.secondary)
                .frame(width: 120, alignment: .trailing)

            if let icon = icon {
                Image(systemName: icon)
                    .foregroundColor(iconColor)
            }

            Text(value)
                .fontWeight(.medium)
                .textSelection(.enabled)

            Spacer()
        }
    }
}

struct InstallItemRow: View {
    let icon: String
    let title: String
    let path: String

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .foregroundColor(.accentColor)
                .frame(width: 20)

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .fontWeight(.medium)
                Text(path)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .textSelection(.enabled)
            }
        }
    }
}

#Preview {
    ConfigurationStepView(viewModel: WizardViewModel())
        .frame(width: 600, height: 550)
        .padding()
}
