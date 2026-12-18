import Foundation
import Testing
@testable import CodexLimitCore

@Test func parsesFiveHourAndWeeklyWindows() throws {
    let json = #"""
    {"id":7,"result":{"rateLimits":{"primary":{"usedPercent":25,"windowDurationMins":300,"resetsAt":1730947200},"secondary":{"usedPercent":10,"windowDurationMins":10080,"resetsAt":1731000000},"planType":"plus"}}}
    """#

    let decoded = try RateLimitSnapshot.decodeAppServerMessage(Data(json.utf8))
    let snapshot = try #require(decoded)
    #expect(snapshot.planType == "plus")
    #expect(snapshot.fiveHour?.remainingPercent == 75)
    #expect(snapshot.weekly?.remainingPercent == 90)
    #expect(snapshot.displayWindow == snapshot.fiveHour)
}

@Test func fallsBackToWeeklyWindow() throws {
    let json = #"""
    {"id":7,"result":{"rateLimits":{"primary":{"usedPercent":11,"windowDurationMins":10080,"resetsAt":1784986225},"secondary":null,"planType":"plus"}}}
    """#

    let decoded = try RateLimitSnapshot.decodeAppServerMessage(Data(json.utf8))
    let snapshot = try #require(decoded)
    #expect(snapshot.fiveHour == nil)
    #expect(snapshot.displayWindow == snapshot.weekly)
}

@Test func clampsRemainingPercent() {
    #expect(RateLimitWindow(usedPercent: -20, windowDurationMinutes: 300, resetsAt: nil).remainingPercent == 100)
    #expect(RateLimitWindow(usedPercent: 120, windowDurationMinutes: 300, resetsAt: nil).remainingPercent == 0)
}

@Test func selectsIndicatorColorsAtExactThresholds() {
    #expect(RateLimitIndicatorLevel(remainingPercent: 100) == .green)
    #expect(RateLimitIndicatorLevel(remainingPercent: 50) == .green)
    #expect(RateLimitIndicatorLevel(remainingPercent: 49.99) == .yellow)
    #expect(RateLimitIndicatorLevel(remainingPercent: 20) == .yellow)
    #expect(RateLimitIndicatorLevel(remainingPercent: 19.99) == .red)
    #expect(RateLimitIndicatorLevel(remainingPercent: 0) == .red)
}

@Test func selectsTheMostConstrainedWindow() {
    let snapshot = RateLimitSnapshot(planType: nil, windows: [
        RateLimitWindow(usedPercent: 20, windowDurationMinutes: 300, resetsAt: nil),
        RateLimitWindow(usedPercent: 85, windowDurationMinutes: 10_080, resetsAt: nil),
    ])
    #expect(snapshot.mostConstrainedWindow?.remainingPercent == 15)
}

@Test func prefersTheFiveHourWindowInTheMenuBar() {
    func snapshot(five: Double, week: Double) -> RateLimitSnapshot {
        RateLimitSnapshot(planType: nil, windows: [
            RateLimitWindow(identifier: "five_hour", usedPercent: 100 - five, windowDurationMinutes: 300, resetsAt: nil),
            RateLimitWindow(identifier: "seven_day", usedPercent: 100 - week, windowDurationMinutes: 10_080, resetsAt: nil),
        ])
    }
    // The weekly limit is lower but not yet blocking, so the five-hour limit stays.
    #expect(snapshot(five: 70, week: 40).menuBarWindow?.windowDurationMinutes == 300)
    #expect(snapshot(five: 70, week: 20).menuBarWindow?.windowDurationMinutes == 300)
    // Nearly used up and lower than the five-hour limit: the weekly limit takes over.
    #expect(snapshot(five: 70, week: 19).menuBarWindow?.windowDurationMinutes == 10_080)
    #expect(snapshot(five: 100, week: 0).menuBarWindow?.windowDurationMinutes == 10_080)
    // When the five-hour limit is even lower, it is still the one that matters.
    #expect(snapshot(five: 5, week: 15).menuBarWindow?.windowDurationMinutes == 300)

    let weeklyOnly = RateLimitSnapshot(planType: nil, windows: [
        RateLimitWindow(usedPercent: 50, windowDurationMinutes: 10_080, resetsAt: nil),
    ])
    #expect(weeklyOnly.menuBarWindow?.windowDurationMinutes == 10_080)
}

@Test func parsesClaudeDesktopUsageHistory() throws {
    let json = #"""
    {"version":2,"samples":[
      {"t":1785620000000,"org":"org-1","u":{"fh":10,"sd":4}},
      {"t":1785620300000,"org":"org-1","u":{"fh":14,"sd":5}}
    ]}
    """#

    let decoded = try ClaudeUsageCache.decode(Data(json.utf8))
    let snapshot = try #require(decoded)
    #expect(snapshot.limits.fiveHour?.remainingPercent == 86)
    #expect(snapshot.limits.weekly?.remainingPercent == 95)
    #expect(snapshot.organizationID == "org-1")
    #expect(snapshot.lastUsageChangeAt == Date(timeIntervalSince1970: 1_785_620_300))
}

@Test func capturesClaudeCodeStatusLineLimitsWithoutSessionData() throws {
    let json = #"""
    {
      "session_id":"private-session",
      "workspace":{"current_dir":"/private/project"},
      "rate_limits":{
        "five_hour":{"used_percentage":23.5,"resets_at":1785630000},
        "seven_day":{"used_percentage":41.2,"resets_at":1786000000}
      }
    }
    """#
    let capturedAt = Date(timeIntervalSince1970: 1_785_620_500)
    let storedData = try ClaudeCodeUsageCache.updatedData(
        from: Data(json.utf8),
        previousData: nil,
        capturedAt: capturedAt
    )
    let stored = try #require(storedData)
    let decoded = try ClaudeCodeUsageCache.decode(stored)
    let snapshot = try #require(decoded)

    #expect(snapshot.limits.fiveHour?.remainingPercent == 76.5)
    #expect(snapshot.limits.weekly?.remainingPercent == 58.8)
    #expect(snapshot.limits.fiveHour?.resetsAt == Date(timeIntervalSince1970: 1_785_630_000))
    #expect(snapshot.lastUsageChangeAt == capturedAt)
    #expect(!String(decoding: stored, as: UTF8.self).contains("private-session"))
    #expect(!String(decoding: stored, as: UTF8.self).contains("private/project"))
}

@Test func preservesClaudeCodeActivityTimeWhenLimitsDoNotChange() throws {
    let json = #"""
    {"rate_limits":{"five_hour":{"used_percentage":23.5,"resets_at":1785630000}}}
    """#
    let firstDate = Date(timeIntervalSince1970: 1_785_620_500)
    let firstData = try ClaudeCodeUsageCache.updatedData(
        from: Data(json.utf8),
        previousData: nil,
        capturedAt: firstDate
    )
    let first = try #require(firstData)
    let secondData = try ClaudeCodeUsageCache.updatedData(
        from: Data(json.utf8),
        previousData: first,
        capturedAt: firstDate.addingTimeInterval(60)
    )
    let second = try #require(secondData)
    let decoded = try ClaudeCodeUsageCache.decode(second)
    let snapshot = try #require(decoded)

    #expect(snapshot.limits.fetchedAt == firstDate.addingTimeInterval(60))
    #expect(snapshot.lastUsageChangeAt == firstDate)
}

@Test func parsesUsageCachedByClaudeCode() throws {
    let json = #"""
    {
      "oauthAccount":{"emailAddress":"user@example.com"},
      "cachedUsageUtilization":{
        "fetchedAtMs":1785620500000,
        "accountUuid":"account",
        "utilization":{
          "five_hour":{"utilization":22,"resets_at":"2026-08-02T00:20:00.164175+00:00"},
          "seven_day":{"utilization":2,"resets_at":null},
          "seven_day_opus":null,
          "some_future_limit":{"unexpected":true}
        }
      }
    }
    """#
    let decoded = try ClaudeCodeConfigUsage.decode(Data(json.utf8))
    let snapshot = try #require(decoded)

    #expect(snapshot.windows.count == 2)
    #expect(snapshot.fiveHour?.remainingPercent == 78)
    #expect(snapshot.fiveHour?.resetsAt == Date(timeIntervalSince1970: 1_785_630_000))
    #expect(snapshot.weekly?.remainingPercent == 98)
    #expect(snapshot.weekly?.resetsAt == nil)
    #expect(snapshot.fetchedAt == Date(timeIntervalSince1970: 1_785_620_500))
}

@Test func ignoresClaudeCodeConfigWithoutUsage() throws {
    #expect(try ClaudeCodeConfigUsage.decode(Data(#"{"numStartups":3}"#.utf8)) == nil)
}

@Test func treatsWindowAsFullAfterItsResetTime() {
    let fetchedAt = Date(timeIntervalSince1970: 1_785_620_500)
    let snapshot = RateLimitSnapshot(planType: nil, windows: [
        RateLimitWindow(usedPercent: 90, windowDurationMinutes: 300, resetsAt: fetchedAt.addingTimeInterval(600)),
        RateLimitWindow(usedPercent: 40, windowDurationMinutes: 10_080, resetsAt: fetchedAt.addingTimeInterval(90_000)),
    ], fetchedAt: fetchedAt)

    #expect(snapshot.adjusted(to: fetchedAt.addingTimeInterval(599)) == snapshot)
    let later = snapshot.adjusted(to: fetchedAt.addingTimeInterval(600))
    #expect(later.fiveHour?.remainingPercent == 100)
    #expect(later.weekly?.remainingPercent == 60)
}

@Test func dropsWindowsWithoutResetTimeWhenCacheOutlivesThem() {
    let fetchedAt = Date(timeIntervalSince1970: 1_785_620_500)
    let snapshot = RateLimitSnapshot(planType: nil, windows: [
        RateLimitWindow(usedPercent: 0, windowDurationMinutes: 300, resetsAt: nil),
        RateLimitWindow(usedPercent: 34, windowDurationMinutes: 10_080, resetsAt: nil),
    ], fetchedAt: fetchedAt)

    let later = snapshot.adjusted(to: fetchedAt.addingTimeInterval(20 * 3_600))
    #expect(later.fiveHour == nil)
    #expect(later.weekly?.remainingPercent == 66)
}

@Test func parsesChatGPTAccountWithoutCredentials() throws {
    let json = #"""
    {"id":8,"result":{"account":{"type":"chatgpt","email":"user@example.com","planType":"plus"},"requiresOpenaiAuth":true}}
    """#

    let decoded = try CodexAccount.decodeAppServerMessage(Data(json.utf8))
    let account = try #require(decoded)
    #expect(account.kind == .chatgpt)
    #expect(account.email == "user@example.com")
    #expect(account.planType == "plus")
}

@Test func returnsNoAccountWhenSignedOut() throws {
    let json = #"""
    {"id":8,"result":{"account":null,"requiresOpenaiAuth":true}}
    """#

    let account = try CodexAccount.decodeAppServerMessage(Data(json.utf8))
    #expect(account == nil)
}

/// `#expect` cannot wrap a mutating call, so the observation happens out here.
private func observe(_ tracker: inout UsageActivityTracker, _ windows: [RateLimitWindow], at date: Date) -> Bool {
    tracker.observe(windows, at: date)
}

@Test func countsOnlyUsageGrowthAsActivity() {
    let start = Date(timeIntervalSince1970: 1_793_000_000)
    func windows(_ five: Double, _ week: Double) -> [RateLimitWindow] {
        [
            RateLimitWindow(identifier: "five_hour", usedPercent: five, windowDurationMinutes: 300, resetsAt: nil),
            RateLimitWindow(identifier: "seven_day", usedPercent: week, windowDurationMinutes: 10_080, resetsAt: nil),
        ]
    }
    var tracker = UsageActivityTracker()

    // The first reading has nothing to compare against.
    #expect(!observe(&tracker, windows(30, 10), at: start))
    #expect(tracker.lastActivityAt == nil)

    #expect(!observe(&tracker, windows(30, 10), at: start.addingTimeInterval(60)))
    #expect(observe(&tracker, windows(31, 10), at: start.addingTimeInterval(120)))
    #expect(tracker.lastActivityAt == start.addingTimeInterval(120))

    // A reset emptying the window is time passing, not use.
    #expect(!observe(&tracker, windows(0, 10), at: start.addingTimeInterval(180)))
    #expect(tracker.lastActivityAt == start.addingTimeInterval(120))

    // Growth from the new, lower baseline counts again.
    #expect(observe(&tracker, windows(2, 10), at: start.addingTimeInterval(240)))
    #expect(tracker.lastActivityAt == start.addingTimeInterval(240))
}

@Test func resumesActivityTrackingFromAStoredBaseline() {
    let now = Date(timeIntervalSince1970: 1_793_000_000)
    var tracker = UsageActivityTracker(signature: ["five_hour": 20], lastActivityAt: nil)
    let windows = [RateLimitWindow(identifier: "five_hour", usedPercent: 25, windowDurationMinutes: 300, resetsAt: nil)]
    // Usage grew while the app was closed, so the first reading after launch counts.
    #expect(observe(&tracker, windows, at: now))
    #expect(tracker.lastActivityAt == now)
}
