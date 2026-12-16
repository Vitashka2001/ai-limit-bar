import Foundation
import CodexLimitCore

enum ClaudeCodeIntegration {
    static let usageUpdatedNotification = Notification.Name("com.vitashka2001.AILimitBar.claudeCodeUsageUpdated")
    static let commandArgument = "--capture-claude-usage"
    /// Claude Code also re-runs the status line on this cadence, so limits keep
    /// arriving during a long response instead of only after it finishes.
    private static let refreshIntervalSeconds = 30

    enum InstallResult {
        case installed
        case conflict
        case failed
    }

    static var isInstalled: Bool {
        guard let root = readSettings(),
              let statusLine = root["statusLine"] as? [String: Any],
              let command = statusLine["command"] as? String else {
            return false
        }
        return command.contains(commandArgument)
    }

    static var isAvailable: Bool {
        !executableURLs().isEmpty
    }

    /// Claude Code executables in order of preference: standalone installs first,
    /// then the newest binary bundled with each editor extension.
    static func executableURLs() -> [URL] {
        let fileManager = FileManager.default
        let home = fileManager.homeDirectoryForCurrentUser
        let standalone = [
            home.appendingPathComponent(".local/bin/claude"),
            URL(fileURLWithPath: "/opt/homebrew/bin/claude"),
            URL(fileURLWithPath: "/usr/local/bin/claude"),
            home.appendingPathComponent(".claude/local/claude"),
        ]
        let bundled = [".vscode", ".vscode-insiders", ".cursor"].compactMap { editor -> URL? in
            let root = home.appendingPathComponent("\(editor)/extensions")
            let entries = (try? fileManager.contentsOfDirectory(atPath: root.path)) ?? []
            return entries
                .filter { $0.lowercased().hasPrefix("anthropic.claude-code-") }
                .sorted { $0.compare($1, options: .numeric) == .orderedDescending }
                .map { root.appendingPathComponent("\($0)/resources/native-binary/claude") }
                .first { fileManager.isExecutableFile(atPath: $0.path) }
        }
        return standalone.filter { fileManager.isExecutableFile(atPath: $0.path) } + bundled
    }

    static func install(executableURL: URL) -> InstallResult {
        var root = readSettings() ?? [:]
        if let statusLine = root["statusLine"] as? [String: Any],
           let command = statusLine["command"] as? String,
           !command.contains(commandArgument) {
            return .conflict
        }

        root["statusLine"] = bridge(for: executableURL)
        return writeSettings(root) ? .installed : .failed
    }

    /// Updates an existing bridge that points at a moved app or predates `refreshInterval`.
    /// Never adds a bridge and never touches a status line that belongs to someone else.
    static func repairIfNeeded(executableURL: URL) {
        guard var root = readSettings(),
              let statusLine = root["statusLine"] as? [String: Any],
              let command = statusLine["command"] as? String,
              command.contains(commandArgument) else { return }
        let expected = bridge(for: executableURL)
        guard !NSDictionary(dictionary: statusLine).isEqual(to: expected) else { return }
        root["statusLine"] = expected
        _ = writeSettings(root)
    }

    private static func bridge(for executableURL: URL) -> [String: Any] {
        [
            "type": "command",
            "command": "\(shellQuote(executableURL.path)) \(commandArgument)",
            "refreshInterval": refreshIntervalSeconds,
        ]
    }

    static func uninstall() -> Bool {
        guard var root = readSettings(),
              let statusLine = root["statusLine"] as? [String: Any],
              let command = statusLine["command"] as? String,
              command.contains(commandArgument) else {
            return true
        }
        root.removeValue(forKey: "statusLine")
        return writeSettings(root)
    }

    static func captureStatusLineInput() -> Bool {
        do {
            let input = FileHandle.standardInput.readDataToEndOfFile()
            let previous = try? Data(contentsOf: cacheURL)
            guard let updated = try ClaudeCodeUsageCache.updatedData(
                from: input,
                previousData: previous
            ) else {
                return true
            }
            try FileManager.default.createDirectory(
                at: applicationSupportURL,
                withIntermediateDirectories: true,
                attributes: [.posixPermissions: 0o700]
            )
            try updated.write(to: cacheURL, options: .atomic)
            try FileManager.default.setAttributes(
                [.posixPermissions: 0o600],
                ofItemAtPath: cacheURL.path
            )
            DistributedNotificationCenter.default().postNotificationName(
                usageUpdatedNotification,
                object: nil
            )
            return true
        } catch {
            return false
        }
    }

    static var cacheURL: URL {
        applicationSupportURL.appendingPathComponent("claude-code-usage.json")
    }

    static var applicationSupportURL: URL {
        FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/Application Support/AI Limit Bar", isDirectory: true)
    }

    private static var settingsURL: URL {
        FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent(".claude/settings.json")
    }

    private static func readSettings() -> [String: Any]? {
        guard let data = try? Data(contentsOf: settingsURL),
              let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            return nil
        }
        return root
    }

    private static func writeSettings(_ root: [String: Any]) -> Bool {
        do {
            try FileManager.default.createDirectory(
                at: settingsURL.deletingLastPathComponent(),
                withIntermediateDirectories: true,
                attributes: [.posixPermissions: 0o700]
            )
            let data = try JSONSerialization.data(
                withJSONObject: root,
                options: [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
            )
            try data.write(to: settingsURL, options: .atomic)
            try FileManager.default.setAttributes(
                [.posixPermissions: 0o600],
                ofItemAtPath: settingsURL.path
            )
            return true
        } catch {
            return false
        }
    }

    private static func shellQuote(_ value: String) -> String {
        "'\(value.replacingOccurrences(of: "'", with: "'\\''"))'"
    }
}
