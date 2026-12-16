import Foundation

/// Reads the plan usage that Claude Code itself caches in `~/.claude.json`.
/// Only `cachedUsageUtilization` is decoded; every other key in the file is ignored.
public enum ClaudeCodeConfigUsage {
    private struct Config: Decodable {
        let cachedUsageUtilization: CachedUsage?
    }

    private struct CachedUsage: Decodable {
        let fetchedAtMs: Double
        let utilization: Utilization?
    }

    private struct Utilization: Decodable {
        let fiveHour: Window?
        let sevenDay: Window?
        let sevenDayOpus: Window?
        let sevenDaySonnet: Window?
        let sevenDayOAuthApps: Window?
        let sevenDayCowork: Window?

        enum CodingKeys: String, CodingKey {
            case fiveHour = "five_hour"
            case sevenDay = "seven_day"
            case sevenDayOpus = "seven_day_opus"
            case sevenDaySonnet = "seven_day_sonnet"
            case sevenDayOAuthApps = "seven_day_oauth_apps"
            case sevenDayCowork = "seven_day_cowork"
        }
    }

    private struct Window: Decodable {
        let utilization: Double?
        let resetsAt: String?

        enum CodingKeys: String, CodingKey {
            case utilization
            case resetsAt = "resets_at"
        }
    }

    public static func decode(_ data: Data) throws -> RateLimitSnapshot? {
        guard let cached = try JSONDecoder().decode(Config.self, from: data).cachedUsageUtilization,
              let usage = cached.utilization else { return nil }

        let candidates: [(identifier: String, minutes: Int, window: Window?)] = [
            ("five_hour", 300, usage.fiveHour),
            ("seven_day", 10_080, usage.sevenDay),
            ("seven_day_opus", 10_080, usage.sevenDayOpus),
            ("seven_day_sonnet", 10_080, usage.sevenDaySonnet),
            ("seven_day_oauth_apps", 10_080, usage.sevenDayOAuthApps),
            ("seven_day_cowork", 10_080, usage.sevenDayCowork),
        ]
        let windows = candidates.compactMap { candidate -> RateLimitWindow? in
            guard let used = candidate.window?.utilization else { return nil }
            return RateLimitWindow(
                identifier: candidate.identifier,
                usedPercent: used,
                windowDurationMinutes: candidate.minutes,
                resetsAt: candidate.window?.resetsAt.flatMap(parseDate)
            )
        }
        guard !windows.isEmpty else { return nil }
        return RateLimitSnapshot(
            planType: nil,
            windows: windows,
            fetchedAt: Date(timeIntervalSince1970: cached.fetchedAtMs / 1_000)
        )
    }

    private static func parseDate(_ value: String) -> Date? {
        // Claude reports microseconds, which ISO8601DateFormatter does not reliably accept.
        let wholeSeconds = value.replacingOccurrences(
            of: #"\.\d+"#,
            with: "",
            options: .regularExpression
        )
        return ISO8601DateFormatter().date(from: wholeSeconds)
    }
}
