import Foundation
import CodexLimitCore

struct ClaudeUsageSnapshot: Equatable, Sendable {
    enum Source: Equatable, Sendable {
        case claudeCode
        case desktop
    }

    let limits: RateLimitSnapshot
    let organizationID: String?
    let lastUsageChangeAt: Date?
    let source: Source

    func isFresh(at date: Date = Date()) -> Bool {
        date.timeIntervalSince(limits.fetchedAt) <= ClaudeUsageReader.freshnessInterval(for: source)
    }
}

enum ClaudeUsageReadResult: Equatable, Sendable {
    case available(ClaudeUsageSnapshot)
    case notInstalled
    case noData
    case failed
}

enum ClaudeUsageReader {
    static func freshnessInterval(for source: ClaudeUsageSnapshot.Source) -> TimeInterval {
        switch source {
        case .claudeCode: return 10 * 60
        // Claude Desktop records a sample only about every 15 minutes.
        case .desktop: return 20 * 60
        }
    }

    static func claudeCodeConfigFetchedAt() -> Date? {
        guard let data = try? Data(contentsOf: claudeCodeConfigURL) else { return nil }
        return (try? ClaudeCodeConfigUsage.decode(data))?.fetchedAt
    }

    private static var claudeCodeConfigURL: URL {
        FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".claude.json")
    }

    static func read(fileManager: FileManager = .default) -> ClaudeUsageReadResult {
        var snapshots: [ClaudeUsageSnapshot] = []
        var readFailed = false

        if fileManager.fileExists(atPath: claudeCodeConfigURL.path) {
            do {
                if let limits = try ClaudeCodeConfigUsage.decode(Data(contentsOf: claudeCodeConfigURL)) {
                    snapshots.append(ClaudeUsageSnapshot(
                        limits: limits,
                        organizationID: nil,
                        lastUsageChangeAt: nil,
                        source: .claudeCode
                    ))
                }
            } catch {
                readFailed = true
            }
        }

        if fileManager.fileExists(atPath: ClaudeCodeIntegration.cacheURL.path) {
            do {
                if let cached = try ClaudeCodeUsageCache.decode(Data(contentsOf: ClaudeCodeIntegration.cacheURL)) {
                    snapshots.append(ClaudeUsageSnapshot(
                        limits: cached.limits,
                        organizationID: nil,
                        lastUsageChangeAt: cached.lastUsageChangeAt,
                        source: .claudeCode
                    ))
                }
            } catch {
                readFailed = true
            }
        }

        let historyURL = fileManager.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/Application Support/Claude/plan-usage-history.json")
        if fileManager.fileExists(atPath: historyURL.path) {
            do {
                if let cached = try ClaudeUsageCache.decode(Data(contentsOf: historyURL)) {
                    snapshots.append(ClaudeUsageSnapshot(
                        limits: cached.limits,
                        organizationID: cached.organizationID,
                        lastUsageChangeAt: cached.lastUsageChangeAt,
                        source: .desktop
                    ))
                }
            } catch {
                readFailed = true
            }
        }

        // Claude Code supplies reset times, so prefer it over Desktop while it is fresh.
        let preferred = snapshots.filter { $0.source == .claudeCode && $0.isFresh() }
        let candidates = preferred.isEmpty ? snapshots : preferred
        if let latest = candidates.max(by: { $0.limits.fetchedAt < $1.limits.fetchedAt }) {
            return .available(latest)
        }
        if readFailed { return .failed }
        return desktopIsInstalled(fileManager: fileManager) ? .noData : .notInstalled
    }

    static func desktopIsInstalled(fileManager: FileManager = .default) -> Bool {
        desktopApplicationURL(fileManager: fileManager) != nil
    }

    static func desktopApplicationURL(fileManager: FileManager = .default) -> URL? {
        let candidates = [
            URL(fileURLWithPath: "/Applications/Claude.app"),
            fileManager.homeDirectoryForCurrentUser.appendingPathComponent("Applications/Claude.app"),
        ]
        return candidates.first { fileManager.fileExists(atPath: $0.path) }
    }
}
