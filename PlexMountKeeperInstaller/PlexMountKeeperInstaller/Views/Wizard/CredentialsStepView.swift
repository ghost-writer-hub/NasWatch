import SwiftUI

struct CredentialsStepView: View {
    @ObservedObject var viewModel: WizardViewModel
    @State private var testStatus: TestStatus = .notTested
    @State private var errorMessage: String?
    @State private var hasExistingCredentials = false

    enum TestStatus {
        case notTested, testing, success, failed
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            VStack(alignment: .leading, spacing: 8) {
                Text("Enter Credentials")
                    .font(.title)
                    .fontWeight(.semibold)

                Text("Enter your SMB credentials for **\(viewModel.effectiveHostname)**. These will be stored securely in your macOS Keychain.")
                    .foregroundColor(.secondary)
            }

            // Check for existing credentials
            if hasExistingCredentials {
                HStack(spacing: 12) {
                    Image(systemName: "key.fill")
                        .foregroundColor(.green)
                        .font(.title2)

                    VStack(alignment: .leading, spacing: 2) {
                        Text("Existing credentials found")
                            .fontWeight(.medium)
                        Text("Credentials for this server are already in your Keychain")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }

                    Spacer()

                    Button("Use Existing") {
                        useExistingCredentials()
                    }
                    .buttonStyle(.borderedProminent)
                }
                .padding()
                .background(Color.green.opacity(0.1))
                .cornerRadius(8)
            }

            // Credential form
            GroupBox {
                VStack(spacing: 16) {
                    HStack {
                        Text("Username")
                            .frame(width: 80, alignment: .trailing)
                        TextField("Enter username", text: $viewModel.username)
                            .textFieldStyle(.roundedBorder)
                            .textContentType(.username)
                    }

                    HStack {
                        Text("Password")
                            .frame(width: 80, alignment: .trailing)
                        SecureField("Enter password", text: $viewModel.password)
                            .textFieldStyle(.roundedBorder)
                            .textContentType(.password)
                    }

                    HStack {
                        Text("Domain")
                            .frame(width: 80, alignment: .trailing)
                        TextField("Optional (e.g., WORKGROUP)", text: $viewModel.domain)
                            .textFieldStyle(.roundedBorder)
                    }
                }
                .padding(.vertical, 8)
            }

            // Test mount section
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Button(action: testMount) {
                        HStack(spacing: 8) {
                            if testStatus == .testing {
                                ProgressView()
                                    .scaleEffect(0.7)
                            } else {
                                Image(systemName: "play.circle")
                            }
                            Text("Test Connection")
                        }
                        .frame(width: 150)
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(viewModel.username.isEmpty || viewModel.password.isEmpty || testStatus == .testing)

                    Spacer()

                    // Status indicator
                    switch testStatus {
                    case .notTested:
                        Text("Test your credentials before continuing")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    case .testing:
                        Text("Testing connection...")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    case .success:
                        Label("Connection successful!", systemImage: "checkmark.circle.fill")
                            .foregroundColor(.green)
                    case .failed:
                        Label(errorMessage ?? "Connection failed", systemImage: "xmark.circle.fill")
                            .foregroundColor(.red)
                            .font(.callout)
                    }
                }

                if testStatus == .success {
                    HStack(spacing: 6) {
                        Image(systemName: "lock.shield.fill")
                            .foregroundColor(.green)
                        Text("Credentials will be securely stored in your macOS Keychain")
                    }
                    .font(.caption)
                    .foregroundColor(.secondary)
                }
            }

            Spacer()

            // Info box
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: "info.circle.fill")
                    .foregroundColor(.accentColor)

                VStack(alignment: .leading, spacing: 4) {
                    Text("About Keychain Storage")
                        .fontWeight(.medium)
                    Text("Your credentials are stored in macOS Keychain, the same secure storage used by Safari and other apps. The password is encrypted and protected by your login password.")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            .padding()
            .background(Color.accentColor.opacity(0.1))
            .cornerRadius(8)
        }
        .onAppear {
            checkExistingCredentials()
        }
    }

    private func checkExistingCredentials() {
        hasExistingCredentials = viewModel.keychainService.hasCredentials(server: viewModel.effectiveHostname)
    }

    private func useExistingCredentials() {
        do {
            if let creds = try viewModel.keychainService.retrieveCredentials(
                server: viewModel.effectiveHostname,
                share: viewModel.selectedShare?.name
            ) {
                // Parse domain from username if present (DOMAIN\user format)
                if creds.username.contains("\\") {
                    let parts = creds.username.split(separator: "\\", maxSplits: 1)
                    viewModel.domain = String(parts[0])
                    viewModel.username = String(parts[1])
                } else {
                    viewModel.username = creds.username
                }
                viewModel.password = creds.password

                // Auto-test with existing credentials
                testMount()
            }
        } catch {
            errorMessage = "Failed to retrieve credentials: \(error.localizedDescription)"
        }
    }

    private func testMount() {
        guard !viewModel.username.isEmpty && !viewModel.password.isEmpty else { return }

        testStatus = .testing
        errorMessage = nil
        viewModel.credentialsVerified = false

        Task {
            let result = await viewModel.mountService.testMount(
                host: viewModel.effectiveHostname,
                share: viewModel.selectedShare?.name ?? "",
                mountPoint: viewModel.mountPoint,
                username: viewModel.username,
                password: viewModel.password,
                domain: viewModel.domain.isEmpty ? nil : viewModel.domain
            )

            await MainActor.run {
                if result.success {
                    testStatus = .success
                    viewModel.credentialsVerified = true

                    // Unmount the test mount
                    Task {
                        _ = await viewModel.mountService.unmount(mountPoint: viewModel.mountPoint)
                    }
                } else {
                    testStatus = .failed
                    errorMessage = result.message
                    viewModel.credentialsVerified = false
                }
            }
        }
    }
}

#Preview {
    CredentialsStepView(viewModel: WizardViewModel())
        .frame(width: 600, height: 500)
        .padding()
}
