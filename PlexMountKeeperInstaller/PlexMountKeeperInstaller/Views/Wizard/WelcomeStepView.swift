import SwiftUI

struct WelcomeStepView: View {
    @ObservedObject var viewModel: WizardViewModel

    var body: some View {
        VStack(spacing: 30) {
            Spacer()

            // App icon placeholder
            Image(systemName: "externaldrive.badge.checkmark")
                .font(.system(size: 80))
                .foregroundColor(.accentColor)

            VStack(spacing: 12) {
                Text("SMB Mount Keeper")
                    .font(.largeTitle)
                    .fontWeight(.bold)

                Text("Keep your network shares always mounted")
                    .font(.title3)
                    .foregroundColor(.secondary)
            }

            VStack(alignment: .leading, spacing: 16) {
                FeatureRow(
                    icon: "network",
                    title: "Auto-Discovery",
                    description: "Find NAS devices on your network automatically"
                )

                FeatureRow(
                    icon: "arrow.triangle.2.circlepath",
                    title: "Auto-Reconnect",
                    description: "Automatically remounts shares if connection drops"
                )

                FeatureRow(
                    icon: "bell.badge",
                    title: "Smart Notifications",
                    description: "Get notified only when there are persistent issues"
                )

                FeatureRow(
                    icon: "lock.shield",
                    title: "Secure Credentials",
                    description: "Credentials stored safely in macOS Keychain"
                )
            }
            .padding(.horizontal, 40)

            Spacer()

            // System requirements
            HStack(spacing: 4) {
                Image(systemName: systemRequirementsMet ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                    .foregroundColor(systemRequirementsMet ? .green : .orange)
                Text(systemRequirementsMet ? "System requirements met" : "Requires macOS 12.0 or later")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .padding()
    }

    private var systemRequirementsMet: Bool {
        if #available(macOS 12.0, *) {
            return true
        }
        return false
    }
}

struct FeatureRow: View {
    let icon: String
    let title: String
    let description: String

    var body: some View {
        HStack(alignment: .top, spacing: 16) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundColor(.accentColor)
                .frame(width: 30)

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .fontWeight(.medium)
                Text(description)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
    }
}

#Preview {
    WelcomeStepView(viewModel: WizardViewModel())
        .frame(width: 600, height: 450)
}
