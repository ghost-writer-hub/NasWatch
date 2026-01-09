import SwiftUI

struct InstallationStepView: View {
    @ObservedObject var viewModel: WizardViewModel

    var body: some View {
        VStack(spacing: 30) {
            Spacer()

            if viewModel.installationService.currentStep == .failed {
                // Error state
                Image(systemName: "xmark.circle.fill")
                    .font(.system(size: 60))
                    .foregroundColor(.red)

                Text("Installation Failed")
                    .font(.title)
                    .fontWeight(.semibold)

                if let error = viewModel.installationService.error {
                    Text(error)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 40)
                }

                Button("Retry Installation") {
                    viewModel.startInstallation()
                }
                .buttonStyle(.borderedProminent)
                .padding(.top)
            } else {
                // Progress state
                VStack(spacing: 20) {
                    ProgressView(value: viewModel.installationService.progress)
                        .progressViewStyle(.linear)
                        .frame(width: 300)

                    Text(viewModel.installationService.currentStep.rawValue)
                        .font(.headline)
                        .foregroundColor(.secondary)
                }

                // Installation steps visualization
                VStack(alignment: .leading, spacing: 12) {
                    InstallationStepRow(
                        step: .creatingDirectories,
                        currentStep: viewModel.installationService.currentStep,
                        title: "Creating directories"
                    )
                    InstallationStepRow(
                        step: .writingScript,
                        currentStep: viewModel.installationService.currentStep,
                        title: "Writing daemon script"
                    )
                    InstallationStepRow(
                        step: .writingPlist,
                        currentStep: viewModel.installationService.currentStep,
                        title: "Writing LaunchAgent configuration"
                    )
                    InstallationStepRow(
                        step: .loadingAgent,
                        currentStep: viewModel.installationService.currentStep,
                        title: "Loading LaunchAgent"
                    )
                    InstallationStepRow(
                        step: .verifying,
                        currentStep: viewModel.installationService.currentStep,
                        title: "Verifying installation"
                    )
                }
                .padding()
                .background(Color(nsColor: .textBackgroundColor))
                .cornerRadius(12)
            }

            Spacer()

            // Info text
            if viewModel.installationService.currentStep != .failed {
                Text("Please wait while the mount keeper is being installed...")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .padding()
    }
}

struct InstallationStepRow: View {
    let step: InstallationStep
    let currentStep: InstallationStep
    let title: String

    private var status: StepStatus {
        let stepOrder: [InstallationStep] = [
            .creatingDirectories,
            .writingScript,
            .writingPlist,
            .unloadingExisting,
            .loadingAgent,
            .verifying,
            .complete
        ]

        guard let stepIndex = stepOrder.firstIndex(of: step),
              let currentIndex = stepOrder.firstIndex(of: currentStep) else {
            return .pending
        }

        if currentIndex > stepIndex || currentStep == .complete {
            return .completed
        } else if currentIndex == stepIndex {
            return .inProgress
        } else {
            return .pending
        }
    }

    enum StepStatus {
        case pending, inProgress, completed
    }

    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(circleColor)
                    .frame(width: 24, height: 24)

                switch status {
                case .completed:
                    Image(systemName: "checkmark")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(.white)
                case .inProgress:
                    ProgressView()
                        .scaleEffect(0.5)
                case .pending:
                    Circle()
                        .fill(Color.secondary.opacity(0.3))
                        .frame(width: 8, height: 8)
                }
            }

            Text(title)
                .foregroundColor(status == .pending ? .secondary : .primary)

            Spacer()
        }
    }

    private var circleColor: Color {
        switch status {
        case .completed: return .green
        case .inProgress: return .accentColor
        case .pending: return Color.secondary.opacity(0.2)
        }
    }
}

#Preview {
    InstallationStepView(viewModel: WizardViewModel())
        .frame(width: 600, height: 450)
}
