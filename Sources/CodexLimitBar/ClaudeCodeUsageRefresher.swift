import Darwin
import Foundation

/// Asks the official Claude Code executable to refresh its own usage cache.
///
/// `/usage` is a local command: it sends nothing to a model and spends no quota. Claude Code
/// handles authentication itself, so AI Limit Bar never sees credentials.
enum ClaudeCodeUsageRefresher {
    private static let timeout: TimeInterval = 25

    /// Returns true when Claude Code wrote a newer usage sample.
    static func refresh() async -> Bool {
        await withCheckedContinuation { continuation in
            DispatchQueue.global(qos: .utility).async {
                continuation.resume(returning: refreshSynchronously())
            }
        }
    }

    private static func refreshSynchronously() -> Bool {
        let previous = ClaudeUsageReader.claudeCodeConfigFetchedAt() ?? .distantPast
        for executableURL in ClaudeCodeIntegration.executableURLs() {
            guard run(executableURL) else { continue }
            // Every executable shares one cache, so asking another one would not help.
            return (ClaudeUsageReader.claudeCodeConfigFetchedAt() ?? .distantPast) > previous
        }
        return false
    }

    private static func run(_ executableURL: URL) -> Bool {
        let workingDirectory = ClaudeCodeIntegration.applicationSupportURL
        try? FileManager.default.createDirectory(
            at: workingDirectory,
            withIntermediateDirectories: true,
            attributes: [.posixPermissions: 0o700]
        )

        let process = Process()
        process.executableURL = executableURL
        // Versions without these options exit with an error before doing any work.
        process.arguments = [
            "-p", "/usage",
            "--safe-mode",
            "--strict-mcp-config",
            "--tools", "",
            "--no-session-persistence",
        ]
        process.currentDirectoryURL = workingDirectory
        var environment = ProcessInfo.processInfo.environment
        environment["PATH"] = "/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin"
        environment["DISABLE_AUTOUPDATER"] = "1"
        process.environment = environment
        process.standardInput = FileHandle.nullDevice
        process.standardOutput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice

        let finished = DispatchSemaphore(value: 0)
        process.terminationHandler = { _ in finished.signal() }
        do {
            try process.run()
        } catch {
            return false
        }
        if finished.wait(timeout: .now() + timeout) == .timedOut {
            process.terminate()
            if finished.wait(timeout: .now() + 2) == .timedOut {
                kill(process.processIdentifier, SIGKILL)
            }
            return false
        }
        return process.terminationStatus == 0
    }
}
