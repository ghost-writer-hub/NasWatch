import SwiftUI

struct ShareSelectionStepView: View {
    @ObservedObject var viewModel: WizardViewModel
    @State private var hasLoadedShares = false

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            VStack(alignment: .leading, spacing: 8) {
                Text("Select a Share")
                    .font(.title)
                    .fontWeight(.semibold)

                Text("Choose which network share you want to keep mounted on **\(viewModel.effectiveHostname)**")
                    .foregroundColor(.secondary)
            }

            // Shares list
            GroupBox {
                if viewModel.shareService.isLoading {
                    VStack(spacing: 12) {
                        ProgressView()
                            .scaleEffect(0.8)
                        Text("Loading available shares...")
                            .foregroundColor(.secondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.vertical, 40)
                } else if viewModel.shareService.shares.isEmpty {
                    VStack(spacing: 12) {
                        Image(systemName: "folder.badge.questionmark")
                            .font(.largeTitle)
                            .foregroundColor(.secondary)

                        if let error = viewModel.shareService.error {
                            Text("Failed to list shares")
                                .foregroundColor(.secondary)
                            Text(error)
                                .font(.caption)
                                .foregroundColor(.red)
                                .multilineTextAlignment(.center)
                        } else {
                            Text("No shares found")
                                .foregroundColor(.secondary)
                        }

                        Button("Retry") {
                            loadShares()
                        }
                        .buttonStyle(.bordered)
                    }
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.vertical, 40)
                } else {
                    ScrollView {
                        VStack(spacing: 4) {
                            ForEach(viewModel.shareService.shares) { share in
                                ShareRow(
                                    share: share,
                                    isSelected: viewModel.selectedShare?.id == share.id
                                )
                                .onTapGesture {
                                    viewModel.selectedShare = share
                                    viewModel.mountPoint = share.suggestedMountPoint
                                }
                            }
                        }
                        .padding(4)
                    }
                    .frame(height: 150)
                }
            }

            // Mount point configuration
            if viewModel.selectedShare != nil {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Mount Point")
                        .font(.headline)

                    HStack {
                        TextField("Mount location", text: $viewModel.mountPoint)
                            .textFieldStyle(.roundedBorder)

                        Button("Browse...") {
                            selectMountPoint()
                        }
                        .buttonStyle(.bordered)
                    }

                    Text("The share will be accessible at this location on your Mac")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }

            Spacer()

            // Selection summary
            if let share = viewModel.selectedShare {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundColor(.green)
                        Text("Configuration")
                            .fontWeight(.medium)
                    }

                    HStack {
                        Text("Share:")
                            .foregroundColor(.secondary)
                        Text("//\(viewModel.effectiveHostname)/\(share.name)")
                            .fontWeight(.medium)
                    }
                    .font(.callout)

                    HStack {
                        Text("Mount at:")
                            .foregroundColor(.secondary)
                        Text(viewModel.mountPoint)
                            .fontWeight(.medium)
                    }
                    .font(.callout)
                }
                .padding()
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.green.opacity(0.1))
                .cornerRadius(8)
            }
        }
        .onAppear {
            if !hasLoadedShares {
                loadShares()
                hasLoadedShares = true
            }
        }
    }

    private func loadShares() {
        Task {
            _ = await viewModel.shareService.listShares(host: viewModel.effectiveHostname)
        }
    }

    private func selectMountPoint() {
        let panel = NSOpenPanel()
        panel.title = "Select Mount Point Location"
        panel.message = "Choose a folder or enter a new folder name"
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.canCreateDirectories = true
        panel.directoryURL = URL(fileURLWithPath: "/Volumes")

        if panel.runModal() == .OK, let url = panel.url {
            viewModel.mountPoint = url.path
        }
    }
}

#Preview {
    ShareSelectionStepView(viewModel: WizardViewModel())
        .frame(width: 600, height: 450)
        .padding()
}
