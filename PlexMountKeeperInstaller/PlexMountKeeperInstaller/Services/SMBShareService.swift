import Foundation
import Combine

class SMBShareService: ObservableObject {
    @Published var shares: [SMBShare] = []
    @Published var isLoading = false
    @Published var error: String?

    private let processRunner: ProcessRunner

    init(processRunner: ProcessRunner = ProcessRunner()) {
        self.processRunner = processRunner
    }

    /// Lists available shares on the specified host
    /// Uses: smbutil view //hostname
    @MainActor
    func listShares(host: String) async -> [SMBShare] {
        isLoading = true
        error = nil
        defer { isLoading = false }

        let urlString = "//\(host)"

        do {
            // smbutil view may prompt for password via GUI if credentials not in keychain
            let result = try await processRunner.run(
                executable: "/usr/bin/smbutil",
                arguments: ["view", urlString],
                timeout: 30
            )

            if result.exitCode != 0 {
                let errorMessage = result.stderr.isEmpty ? "Failed to list shares (exit code \(result.exitCode))" : result.stderr.trimmingCharacters(in: .whitespacesAndNewlines)
                self.error = errorMessage
                return []
            }

            let parsedShares = parseSharesOutput(result.stdout)
            self.shares = parsedShares
            return parsedShares

        } catch {
            self.error = error.localizedDescription
            return []
        }
    }

    /// Parses smbutil view output to extract share names
    /// Output format typically:
    /// Share        Type      Comment
    /// ------
    /// Plex         Disk
    /// homes        Disk      Home directories
    private func parseSharesOutput(_ output: String) -> [SMBShare] {
        var shares: [SMBShare] = []
        let lines = output.components(separatedBy: .newlines)

        var pastHeader = false
        for line in lines {
            let trimmedLine = line.trimmingCharacters(in: .whitespaces)

            // Skip empty lines
            if trimmedLine.isEmpty {
                continue
            }

            // Skip until we find the separator line (dashes)
            if trimmedLine.hasPrefix("---") || trimmedLine.hasPrefix("===") || trimmedLine.contains("----") {
                pastHeader = true
                continue
            }

            // Skip header line
            if trimmedLine.lowercased().hasPrefix("share") && trimmedLine.lowercased().contains("type") {
                continue
            }

            guard pastHeader else { continue }

            // Parse share line
            // The format is typically: "ShareName    Disk    Optional Comment"
            // We need to handle variable whitespace
            let components = line.split(whereSeparator: { $0.isWhitespace })
                .map { String($0) }

            guard components.count >= 2 else { continue }

            let shareName = components[0]
            let shareType = components[1]

            // Skip hidden shares (ending with $) and non-disk shares
            guard shareType.lowercased() == "disk",
                  !shareName.hasSuffix("$"),
                  shareName.lowercased() != "ipc" else {
                continue
            }

            let comment = components.count > 2 ? components[2...].joined(separator: " ") : nil

            shares.append(SMBShare(
                name: shareName,
                type: shareType,
                comment: comment
            ))
        }

        return shares
    }
}
