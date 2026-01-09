import SwiftUI

struct WizardContainerView: View {
    @StateObject private var viewModel = WizardViewModel()

    var body: some View {
        VStack(spacing: 0) {
            // Step indicator
            StepIndicatorView(
                steps: WizardStep.allCases,
                currentStep: viewModel.currentStep
            )
            .padding()

            Divider()

            // Content area
            Group {
                switch viewModel.currentStep {
                case .welcome:
                    WelcomeStepView(viewModel: viewModel)
                case .nasDiscovery:
                    NASDiscoveryStepView(viewModel: viewModel)
                case .shareSelection:
                    ShareSelectionStepView(viewModel: viewModel)
                case .credentials:
                    CredentialsStepView(viewModel: viewModel)
                case .configuration:
                    ConfigurationStepView(viewModel: viewModel)
                case .installation:
                    InstallationStepView(viewModel: viewModel)
                case .completion:
                    CompletionStepView(viewModel: viewModel)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .padding()

            Divider()

            // Navigation buttons
            HStack {
                if viewModel.canGoBack {
                    Button("Back") {
                        viewModel.goBack()
                    }
                    .keyboardShortcut(.cancelAction)
                }

                Spacer()

                if viewModel.currentStep == .completion {
                    Button("Done") {
                        NSApplication.shared.terminate(nil)
                    }
                    .keyboardShortcut(.defaultAction)
                    .buttonStyle(.borderedProminent)
                } else if viewModel.currentStep != .installation {
                    Button(viewModel.nextButtonTitle) {
                        viewModel.goNext()
                    }
                    .keyboardShortcut(.defaultAction)
                    .buttonStyle(.borderedProminent)
                    .disabled(!viewModel.canProceed)
                }
            }
            .padding()
        }
        .frame(width: 700, height: 550)
    }
}

@MainActor
class WizardViewModel: ObservableObject {
    @Published var currentStep: WizardStep = .welcome
    @Published var selectedNAS: NASDevice?
    @Published var manualHostname: String = ""
    @Published var selectedShare: SMBShare?
    @Published var mountPoint: String = ""
    @Published var username: String = ""
    @Published var password: String = ""
    @Published var domain: String = ""
    @Published var credentialsVerified = false

    // Services
    let discoveryService = BonjourDiscoveryService()
    let shareService = SMBShareService()
    let mountService = MountService()
    let keychainService = KeychainService()
    let installationService = InstallationService()

    var effectiveHostname: String {
        selectedNAS?.hostname ?? manualHostname
    }

    var canGoBack: Bool {
        currentStep.rawValue > 0 && currentStep != .installation && currentStep != .completion
    }

    var canProceed: Bool {
        switch currentStep {
        case .welcome:
            return true
        case .nasDiscovery:
            return selectedNAS != nil || !manualHostname.isEmpty
        case .shareSelection:
            return selectedShare != nil && !mountPoint.isEmpty
        case .credentials:
            return credentialsVerified
        case .configuration:
            return true
        case .installation, .completion:
            return false
        }
    }

    var nextButtonTitle: String {
        switch currentStep {
        case .welcome: return "Get Started"
        case .nasDiscovery: return "Continue"
        case .shareSelection: return "Continue"
        case .credentials: return "Continue"
        case .configuration: return "Install"
        case .installation, .completion: return ""
        }
    }

    func goNext() {
        guard let nextIndex = WizardStep(rawValue: currentStep.rawValue + 1) else { return }
        currentStep = nextIndex

        // Trigger actions on entering certain steps
        if currentStep == .installation {
            startInstallation()
        }
    }

    func goBack() {
        guard let prevIndex = WizardStep(rawValue: currentStep.rawValue - 1) else { return }
        currentStep = prevIndex
    }

    func buildConfig() -> InstallationConfig {
        InstallationConfig(
            nasHost: effectiveHostname,
            shareName: selectedShare?.name ?? "",
            mountPoint: mountPoint,
            username: username,
            domain: domain.isEmpty ? nil : domain
        )
    }

    func startInstallation() {
        Task {
            let config = buildConfig()

            // Store credentials first
            do {
                try keychainService.storeCredentials(
                    server: config.nasHost,
                    share: config.shareName,
                    username: config.username,
                    password: password,
                    domain: config.domain
                )
            } catch {
                installationService.error = "Failed to store credentials: \(error.localizedDescription)"
                return
            }

            // Run installation
            let success = await installationService.install(config: config)

            if success {
                currentStep = .completion
            }
        }
    }
}

#Preview {
    WizardContainerView()
}
