import Foundation
import Combine

enum InstallationStep: String, CaseIterable {
    case notStarted = "Not Started"
    case creatingDirectories = "Creating directories..."
    case writingScript = "Writing daemon script..."
    case writingPlist = "Writing LaunchAgent configuration..."
    case unloadingExisting = "Unloading existing agent..."
    case loadingAgent = "Loading LaunchAgent..."
    case verifying = "Verifying installation..."
    case complete = "Installation complete!"
    case failed = "Installation failed"
}

enum InstallationError: LocalizedError {
    case dataConversion
    case launchctlFailed(String)
    case verificationFailed(String)
    case fileWriteFailed(String)
    case directoryCreationFailed(String)

    var errorDescription: String? {
        switch self {
        case .dataConversion:
            return "Failed to convert data"
        case .launchctlFailed(let msg):
            return "launchctl failed: \(msg)"
        case .verificationFailed(let msg):
            return "Verification failed: \(msg)"
        case .fileWriteFailed(let msg):
            return "Failed to write file: \(msg)"
        case .directoryCreationFailed(let msg):
            return "Failed to create directory: \(msg)"
        }
    }
}

class InstallationService: ObservableObject {
    @Published var currentStep: InstallationStep = .notStarted
    @Published var progress: Double = 0
    @Published var error: String?
    @Published var isComplete = false

    private let scriptGenerator = ScriptGeneratorService()
    private let processRunner = ProcessRunner()

    @MainActor
    func install(config: InstallationConfig) async -> Bool {
        do {
            // Step 1: Create directories
            updateStep(.creatingDirectories, progress: 0.1)
            try createDirectories(config: config)

            // Step 2: Generate and write script
            updateStep(.writingScript, progress: 0.25)
            let scriptContent = scriptGenerator.generateScript(config: config)
            try writeFile(content: scriptContent, to: config.scriptInstallPath, executable: true)

            // Step 3: Generate and write plist
            updateStep(.writingPlist, progress: 0.45)
            let plistContent = scriptGenerator.generatePlist(config: config)
            try writeFile(content: plistContent, to: config.plistInstallPath, executable: false)

            // Step 4: Unload existing agent (ignore errors)
            updateStep(.unloadingExisting, progress: 0.60)
            _ = try? await processRunner.run(
                executable: "/bin/launchctl",
                arguments: ["unload", config.plistInstallPath]
            )

            // Small delay to ensure clean unload
            try await Task.sleep(nanoseconds: 500_000_000)

            // Step 5: Load new agent
            updateStep(.loadingAgent, progress: 0.75)
            let loadResult = try await processRunner.run(
                executable: "/bin/launchctl",
                arguments: ["load", "-w", config.plistInstallPath]
            )

            if loadResult.exitCode != 0 {
                throw InstallationError.launchctlFailed(loadResult.stderr.isEmpty ? "Unknown error" : loadResult.stderr)
            }

            // Step 6: Verify installation
            updateStep(.verifying, progress: 0.90)
            try await verifyInstallation(config: config)

            // Complete
            updateStep(.complete, progress: 1.0)
            isComplete = true
            return true

        } catch {
            currentStep = .failed
            self.error = error.localizedDescription
            return false
        }
    }

    @MainActor
    func uninstall(config: InstallationConfig) async -> Bool {
        do {
            // Unload agent
            _ = try? await processRunner.run(
                executable: "/bin/launchctl",
                arguments: ["unload", "-w", config.plistInstallPath]
            )

            // Remove files
            let fileManager = FileManager.default
            try? fileManager.removeItem(atPath: config.scriptInstallPath)
            try? fileManager.removeItem(atPath: config.plistInstallPath)

            return true
        } catch {
            self.error = error.localizedDescription
            return false
        }
    }

    /// Check if a mount keeper is already installed for this share
    func isAlreadyInstalled(config: InstallationConfig) -> Bool {
        let fileManager = FileManager.default
        return fileManager.fileExists(atPath: config.plistInstallPath)
    }

    private func createDirectories(config: InstallationConfig) throws {
        let fileManager = FileManager.default
        let homeDir = fileManager.homeDirectoryForCurrentUser.path

        let directories = [
            "\(homeDir)/.local/bin",
            "\(homeDir)/Library/LaunchAgents",
            config.logDirectoryPath
        ]

        for dir in directories {
            if !fileManager.fileExists(atPath: dir) {
                do {
                    try fileManager.createDirectory(atPath: dir, withIntermediateDirectories: true)
                } catch {
                    throw InstallationError.directoryCreationFailed("\(dir): \(error.localizedDescription)")
                }
            }
        }
    }

    private func writeFile(content: String, to path: String, executable: Bool) throws {
        guard let data = content.data(using: .utf8) else {
            throw InstallationError.dataConversion
        }

        let url = URL(fileURLWithPath: path)

        do {
            try data.write(to: url)
        } catch {
            throw InstallationError.fileWriteFailed("\(path): \(error.localizedDescription)")
        }

        if executable {
            let fileManager = FileManager.default
            do {
                var attributes = try fileManager.attributesOfItem(atPath: path)
                var permissions = (attributes[.posixPermissions] as? NSNumber)?.uint16Value ?? 0o644
                permissions |= 0o111 // Add executable bits
                try fileManager.setAttributes([.posixPermissions: NSNumber(value: permissions)], ofItemAtPath: path)
            } catch {
                throw InstallationError.fileWriteFailed("Failed to set permissions: \(error.localizedDescription)")
            }
        }
    }

    private func verifyInstallation(config: InstallationConfig) async throws {
        // Check if agent is loaded
        let result = try await processRunner.run(
            executable: "/bin/launchctl",
            arguments: ["list"]
        )

        if !result.stdout.contains(config.launchAgentLabel) {
            throw InstallationError.verificationFailed("LaunchAgent not found in loaded agents")
        }

        // Verify files exist
        let fileManager = FileManager.default
        if !fileManager.fileExists(atPath: config.scriptInstallPath) {
            throw InstallationError.verificationFailed("Script file not found")
        }
        if !fileManager.fileExists(atPath: config.plistInstallPath) {
            throw InstallationError.verificationFailed("Plist file not found")
        }
    }

    @MainActor
    private func updateStep(_ step: InstallationStep, progress: Double) {
        self.currentStep = step
        self.progress = progress
    }
}
