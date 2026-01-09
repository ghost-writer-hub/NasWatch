import SwiftUI

struct NASDiscoveryStepView: View {
    @ObservedObject var viewModel: WizardViewModel
    @State private var showManualEntry = false
    @State private var isTestingConnection = false
    @State private var connectionTestResult: Bool?

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            VStack(alignment: .leading, spacing: 8) {
                Text("Find Your NAS")
                    .font(.title)
                    .fontWeight(.semibold)

                Text("Select your NAS device from the list below, or enter the hostname manually.")
                    .foregroundColor(.secondary)
            }

            // Discovery list
            GroupBox {
                if viewModel.discoveryService.isSearching && viewModel.discoveryService.discoveredDevices.isEmpty {
                    VStack(spacing: 12) {
                        ProgressView()
                            .scaleEffect(0.8)
                        Text("Searching for NAS devices on your network...")
                            .foregroundColor(.secondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.vertical, 40)
                } else if viewModel.discoveryService.discoveredDevices.isEmpty {
                    VStack(spacing: 12) {
                        Image(systemName: "network.slash")
                            .font(.largeTitle)
                            .foregroundColor(.secondary)
                        Text("No NAS devices found")
                            .foregroundColor(.secondary)
                        Button("Refresh") {
                            viewModel.discoveryService.startDiscovery()
                        }
                        .buttonStyle(.bordered)
                    }
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.vertical, 40)
                } else {
                    ScrollView {
                        VStack(spacing: 4) {
                            ForEach(viewModel.discoveryService.discoveredDevices) { device in
                                NASDeviceRow(
                                    device: device,
                                    isSelected: viewModel.selectedNAS?.id == device.id
                                )
                                .onTapGesture {
                                    viewModel.selectedNAS = device
                                    viewModel.manualHostname = ""
                                    showManualEntry = false
                                    connectionTestResult = nil
                                }
                            }
                        }
                        .padding(4)
                    }
                    .frame(height: 150)
                }
            }
            .overlay(alignment: .topTrailing) {
                if viewModel.discoveryService.isSearching {
                    ProgressView()
                        .scaleEffect(0.6)
                        .padding(8)
                }
            }

            // Manual entry toggle
            Toggle("Enter hostname manually", isOn: $showManualEntry)
                .onChange(of: showManualEntry) { _, newValue in
                    if newValue {
                        viewModel.selectedNAS = nil
                    }
                    connectionTestResult = nil
                }

            if showManualEntry {
                HStack {
                    TextField("Hostname (e.g., mynas.local or 192.168.1.100)", text: $viewModel.manualHostname)
                        .textFieldStyle(.roundedBorder)
                        .onChange(of: viewModel.manualHostname) { _, _ in
                            connectionTestResult = nil
                        }

                    Button(action: testConnection) {
                        if isTestingConnection {
                            ProgressView()
                                .scaleEffect(0.7)
                                .frame(width: 60)
                        } else {
                            Text("Test")
                                .frame(width: 60)
                        }
                    }
                    .buttonStyle(.bordered)
                    .disabled(viewModel.manualHostname.isEmpty || isTestingConnection)
                }

                if let result = connectionTestResult {
                    HStack(spacing: 6) {
                        Image(systemName: result ? "checkmark.circle.fill" : "xmark.circle.fill")
                        Text(result ? "Connection successful" : "Cannot connect to host")
                    }
                    .foregroundColor(result ? .green : .red)
                    .font(.caption)
                }
            }

            if let error = viewModel.discoveryService.error {
                HStack(spacing: 6) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundColor(.orange)
                    Text(error)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }

            Spacer()

            // Selection summary
            if let selected = viewModel.selectedNAS {
                HStack {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(.green)
                    Text("Selected: **\(selected.displayName)**")
                }
                .padding()
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.green.opacity(0.1))
                .cornerRadius(8)
            } else if !viewModel.manualHostname.isEmpty {
                HStack {
                    Image(systemName: "keyboard")
                        .foregroundColor(.accentColor)
                    Text("Manual entry: **\(viewModel.manualHostname)**")
                }
                .padding()
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.accentColor.opacity(0.1))
                .cornerRadius(8)
            }
        }
        .onAppear {
            viewModel.discoveryService.startDiscovery()
        }
        .onDisappear {
            viewModel.discoveryService.stopDiscovery()
        }
    }

    private func testConnection() {
        guard !viewModel.manualHostname.isEmpty else { return }

        isTestingConnection = true
        connectionTestResult = nil

        Task {
            let result = await viewModel.discoveryService.testConnectivity(host: viewModel.manualHostname)
            await MainActor.run {
                isTestingConnection = false
                connectionTestResult = result
            }
        }
    }
}

#Preview {
    NASDiscoveryStepView(viewModel: WizardViewModel())
        .frame(width: 600, height: 450)
        .padding()
}
