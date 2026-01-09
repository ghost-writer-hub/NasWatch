import Foundation

struct ProcessResult {
    let stdout: String
    let stderr: String
    let exitCode: Int32
}

class ProcessRunner {

    enum ProcessError: LocalizedError {
        case executionFailed(String)
        case timeout

        var errorDescription: String? {
            switch self {
            case .executionFailed(let msg): return "Process execution failed: \(msg)"
            case .timeout: return "Process timed out"
            }
        }
    }

    func run(
        executable: String,
        arguments: [String] = [],
        environment: [String: String]? = nil,
        timeout: TimeInterval = 30
    ) async throws -> ProcessResult {
        try await withCheckedThrowingContinuation { continuation in
            let process = Process()
            let stdoutPipe = Pipe()
            let stderrPipe = Pipe()

            process.executableURL = URL(fileURLWithPath: executable)
            process.arguments = arguments
            process.standardOutput = stdoutPipe
            process.standardError = stderrPipe

            if let environment = environment {
                var env = ProcessInfo.processInfo.environment
                env.merge(environment) { _, new in new }
                process.environment = env
            }

            // Timeout handling
            let timeoutWorkItem = DispatchWorkItem {
                if process.isRunning {
                    process.terminate()
                }
            }
            DispatchQueue.global().asyncAfter(deadline: .now() + timeout, execute: timeoutWorkItem)

            process.terminationHandler = { _ in
                timeoutWorkItem.cancel()

                let stdoutData = stdoutPipe.fileHandleForReading.readDataToEndOfFile()
                let stderrData = stderrPipe.fileHandleForReading.readDataToEndOfFile()

                let stdout = String(data: stdoutData, encoding: .utf8) ?? ""
                let stderr = String(data: stderrData, encoding: .utf8) ?? ""

                let result = ProcessResult(
                    stdout: stdout,
                    stderr: stderr,
                    exitCode: process.terminationStatus
                )

                continuation.resume(returning: result)
            }

            do {
                try process.run()
            } catch {
                timeoutWorkItem.cancel()
                continuation.resume(throwing: ProcessError.executionFailed(error.localizedDescription))
            }
        }
    }

    /// Convenience method for running shell commands
    func runShell(_ command: String, timeout: TimeInterval = 30) async throws -> ProcessResult {
        try await run(
            executable: "/bin/bash",
            arguments: ["-c", command],
            timeout: timeout
        )
    }
}
