import SwiftUI

struct StepIndicatorView: View {
    let steps: [WizardStep]
    let currentStep: WizardStep

    var body: some View {
        HStack(spacing: 0) {
            ForEach(steps) { step in
                HStack(spacing: 0) {
                    stepCircle(for: step)

                    if step != steps.last {
                        stepConnector(after: step)
                    }
                }
            }
        }
        .padding(.horizontal)
    }

    @ViewBuilder
    private func stepCircle(for step: WizardStep) -> some View {
        let isCompleted = step.rawValue < currentStep.rawValue
        let isCurrent = step == currentStep

        VStack(spacing: 4) {
            ZStack {
                Circle()
                    .fill(circleColor(isCompleted: isCompleted, isCurrent: isCurrent))
                    .frame(width: 32, height: 32)

                if isCompleted {
                    Image(systemName: "checkmark")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(.white)
                } else {
                    Image(systemName: step.systemImage)
                        .font(.system(size: 14))
                        .foregroundColor(isCurrent ? .white : .secondary)
                }
            }

            Text(step.title)
                .font(.caption2)
                .foregroundColor(isCurrent ? .primary : .secondary)
                .lineLimit(1)
        }
        .frame(width: 60)
    }

    @ViewBuilder
    private func stepConnector(after step: WizardStep) -> some View {
        let isCompleted = step.rawValue < currentStep.rawValue

        Rectangle()
            .fill(isCompleted ? Color.accentColor : Color.secondary.opacity(0.3))
            .frame(height: 2)
            .frame(maxWidth: .infinity)
    }

    private func circleColor(isCompleted: Bool, isCurrent: Bool) -> Color {
        if isCompleted {
            return .green
        } else if isCurrent {
            return .accentColor
        } else {
            return Color.secondary.opacity(0.3)
        }
    }
}

#Preview {
    VStack(spacing: 40) {
        StepIndicatorView(steps: WizardStep.allCases, currentStep: .welcome)
        StepIndicatorView(steps: WizardStep.allCases, currentStep: .nasDiscovery)
        StepIndicatorView(steps: WizardStep.allCases, currentStep: .credentials)
        StepIndicatorView(steps: WizardStep.allCases, currentStep: .completion)
    }
    .padding()
    .frame(width: 700)
}
