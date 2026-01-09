import Foundation

struct MountResult {
    let success: Bool
    let message: String
}

class MountService: ObservableObject {
    @Published var isMounting = false
    @Published var lastMountResult: MountResult?

    private let processRunner: ProcessRunner

    init(processRunner: ProcessRunner = ProcessRunner()) {
        self.processRunner = processRunner
    }

    /// Tests mounting a share with provided credentials
    /// If successful, returns true and credentials should be stored in Keychain
    @MainActor
    func testMount(
        host: String,
        share: String,
        mountPoint: String,
        username: String,
        password: String,
        domain: String? = nil
    ) async -> MountResult {
        isMounting = true
        defer { isMounting = false }

        // Ensure mount point directory exists
        let createDirResult = createMountPointIfNeeded(mountPoint)
        guard createDirResult.success else {
            lastMountResult = createDirResult
            return createDirResult
        }

        // URL-encode username and password for special characters
        let encodedUsername = username.addingPercentEncoding(withAllowedCharacters: .urlUserAllowed) ?? username
        let encodedPassword = password.addingPercentEncoding(withAllowedCharacters: .urlPasswordAllowed) ?? password

        // Build SMB URL with credentials
        // Format: //[domain;]user:password@host/share
        var smbURL = "//"
        if let domain = domain, !domain.isEmpty {
            let encodedDomain = domain.addingPercentEncoding(withAllowedCharacters: .urlUserAllowed) ?? domain
            smbURL += "\(encodedDomain);"
        }
        smbURL += "\(encodedUsername):\(encodedPassword)@\(host)/\(share)"

        // Execute mount command
        // mount -t smbfs -o soft "//user:pass@host/share" "/Volumes/share"
        do {
            let result = try await processRunner.run(
                executable: "/sbin/mount",
                arguments: ["-t", "smbfs", "-o", "soft", smbURL, mountPoint],
                timeout: 30
            )

            if result.exitCode == 0 {
                // Verify mount is actually usable
                let verifyResult = try await processRunner.run(
                    executable: "/bin/ls",
                    arguments: [mountPoint],
                    timeout: 10
                )

                if verifyResult.exitCode == 0 {
                    let mountResult = MountResult(success: true, message: "Mount successful! Share is accessible.")
                    lastMountResult = mountResult
                    return mountResult
                } else {
                    // Mount appeared to succeed but isn't accessible
                    _ = await unmount(mountPoint: mountPoint)
                    let mountResult = MountResult(success: false, message: "Mount created but share is not accessible")
                    lastMountResult = mountResult
                    return mountResult
                }
            } else {
                var errorMsg = "Mount command failed"
                if !result.stderr.isEmpty {
                    errorMsg = result.stderr.trimmingCharacters(in: .whitespacesAndNewlines)
                }
                // Common error translations
                if errorMsg.contains("Authentication error") || errorMsg.contains("auth") {
                    errorMsg = "Authentication failed. Please check your username and password."
                } else if errorMsg.contains("No route to host") || errorMsg.contains("could not connect") {
                    errorMsg = "Cannot connect to server. Please check the hostname and network connection."
                } else if errorMsg.contains("No such file or directory") {
                    errorMsg = "Share not found on server."
                }
                let mountResult = MountResult(success: false, message: errorMsg)
                lastMountResult = mountResult
                return mountResult
            }
        } catch {
            let mountResult = MountResult(success: false, message: error.localizedDescription)
            lastMountResult = mountResult
            return mountResult
        }
    }

    /// Unmounts a share
    func unmount(mountPoint: String) async -> MountResult {
        do {
            // Try gentle unmount first with diskutil
            let result = try await processRunner.run(
                executable: "/usr/sbin/diskutil",
                arguments: ["unmount", mountPoint],
                timeout: 15
            )

            if result.exitCode == 0 {
                return MountResult(success: true, message: "Unmounted successfully")
            }

            // Try force unmount
            let forceResult = try await processRunner.run(
                executable: "/usr/sbin/diskutil",
                arguments: ["unmount", "force", mountPoint],
                timeout: 15
            )

            if forceResult.exitCode == 0 {
                return MountResult(success: true, message: "Force unmounted successfully")
            }

            return MountResult(success: false, message: "Failed to unmount: \(forceResult.stderr)")
        } catch {
            return MountResult(success: false, message: error.localizedDescription)
        }
    }

    /// Check if a path is currently mounted
    func isMounted(path: String) async -> Bool {
        do {
            let result = try await processRunner.run(
                executable: "/sbin/mount",
                arguments: [],
                timeout: 5
            )
            return result.stdout.contains(" \(path) ")
        } catch {
            return false
        }
    }

    private func createMountPointIfNeeded(_ path: String) -> MountResult {
        let fileManager = FileManager.default

        if fileManager.fileExists(atPath: path) {
            return MountResult(success: true, message: "Mount point exists")
        }

        do {
            try fileManager.createDirectory(atPath: path, withIntermediateDirectories: true)
            return MountResult(success: true, message: "Created mount point")
        } catch {
            return MountResult(success: false, message: "Failed to create mount point: \(error.localizedDescription)")
        }
    }
}
