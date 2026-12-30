# Changelog

## 2.6.2 - 2026-12-30

- Keeps refreshing limits when the menu has not been opened for a while. macOS could put the app to sleep (App Nap) and hold its refresh timer back for many minutes; the Mac itself can still sleep.
- Keeps the refresh timer running while the menu is open.
- Starts a new refresh if a previous one never reported back, and records refresh attempts in the system log.

## 2.6.1 - 2026-12-18

- Keeps the five-hour limit in the menu bar. A weekly limit takes its place only when less than 20% of it is left and it is lower than the five-hour limit.
- Draws the menu bar's "5h" and "7d" labels in the same color as the percentage, so they are easier to read.

## 2.6.0 - 2026-12-16

- Refreshes Claude limits about every two minutes while Claude is in use and every five minutes otherwise.
- Refreshes limits shortly after the Mac wakes from sleep.
- Retries a failed refresh after one minute, backing off to 30 minutes.
- Counts only growing usage as activity for both services, so a limit reset no longer looks like use.
- Launches Claude Desktop only when Claude Code is not installed, no longer when a refresh fails, for example offline.
- Keeps an existing status-line bridge working after the app is moved, and updates it every 30 seconds during a session.

## 2.5.1 - 2026-12-16

- Keeps the menu open after **Refresh** and shows progress, the update time with seconds, or a failure.
- When Claude Code's data is under a minute old, shows when newer data will be available and fetches it then.
- No longer treats a refresh within that minute as a failure, which delayed the next automatic update.

## 2.5.0 - 2026-12-16

- Fixes the menu bar showing `--` for Claude most of the time.
- Reads Claude limits and reset times from Claude Code's own usage cache and refreshes it with the official `/usage` command, including for people who only use the VS Code extension.
- Shows the last known Claude value dimmed instead of a dash, and accounts for windows that have reset since.
- Matches Desktop freshness to its 15-minute sampling and launches Desktop only when Claude Code is unavailable or does not answer.
- Allows automatic Claude updates when another Claude Code status line is configured.

## 2.4.8 - 2026-08-09

- Gives percentages the same vertical spacing above progress bars in compact and reset-detail rows.
- Derives expanded row geometry from the compact layout to keep future alignment consistent.

## 2.4.7 - 2026-08-09

- Aligns percentages with reset details directly above each progress bar.
- Prevents long localized reset dates from overlapping percentage values.

## 2.4.6 - 2026-08-09

- Restores reset dates and times beneath limit windows when the provider supplies them.
- Keeps windows without reset metadata compact instead of showing repetitive unavailable labels.

## 2.4.5 - 2026-08-09

- Adds persistent Codex and Claude visibility controls while always keeping at least one service visible.
- Stops polling and hides related controls for a hidden service, including Claude Desktop fallback launches.
- Shows the automatic Claude setup recommendation at most once, on the first unconfigured launch.

## 2.4.4 - 2026-08-09

- Adds a guided Claude setup prompt when no live limit source is available.
- Links directly to the official Claude Code setup guide or Claude Desktop download.
- Keeps Claude account setup accessible even when Desktop is not installed.

## 2.4.3 - 2026-08-09

- Launches the Claude Desktop fallback without activation and immediately hides it if Electron requests focus.
- Restores the previously active application if Claude Desktop still takes focus during startup.
- Never opens another Claude window when Desktop is already running and safely skips fallback when it is not installed.

## 2.4.2 - 2026-08-09

- Made the manual refresh command bypass the background Claude Desktop cooldown.
- Updated the Claude dashboard immediately when a fallback refresh starts and finishes.

## 2.4.1 - 2026-08-08

- Corrected vertical orientation of the Codex terminal glyph in flipped AppKit views.
- Shortened Claude source and freshness text so it fits without middle truncation.
- Renamed the Claude control to describe automatic limit updates clearly.
- Prefers fresh Claude Code status-line data and keeps Desktop closed while it is current.
- Restored Claude Desktop only as a PID-tracked fallback with a 30-second timeout and forced cleanup.

## 2.4.0 - 2026-08-08

- Replaced the cloud-shaped Codex mark with a clean `>_` glyph derived from the official LobeHub geometry.
- Optically aligned the divider in the dual-provider menu-bar indicator.
- Removed all automatic Claude Desktop launching and process management.
- Added live Claude Code limits through the official local `statusLine` fields.
- Kept Claude Desktop's local usage history as a passive fallback source.
- Stored only normalized limit percentages and timestamps from Claude Code status input.

## 2.3.1 - 2026-08-08

- Switched the Codex provider mark to official `Codex` Mono from `@lobehub/icons` 5.15.0.
- Centered the separator in the dual-provider menu-bar indicator precisely.
- Increased Claude background refresh cadence to approximately every 5-6 minutes.

## 2.3.0 - 2026-08-08

- Replaced the removed custom Codex artwork with official `Codex.Color` from `@lobehub/icons` 5.15.0.
- Added a dual-provider menu-bar mode for concurrent Codex and Claude activity.
- Split the menu-bar progress track into two independently colored segments.
- Preserved Codex activity across app restarts and added a 30-minute shared-session window.

## 2.2.0 - 2026-08-08

- Restored the complete supplied Codex artwork instead of extracting its cloud silhouette.
- Added optional automatic Claude refresh through a brief hidden Claude Desktop launch.
- Kept Claude credentials private by letting the official app perform its own authenticated request.
- Automatically closes only the hidden Claude instance started by AI Limit Bar.

## 2.1.2 - 2026-08-08

- Rebuilt the Codex provider mark from the supplied SVG and WebP artwork.
- Removed unavailable Claude account and plan labels from the dashboard.
- Restored the compact single-line Claude freshness header.

## 2.1.1 - 2026-08-08

- Corrected the Codex mark using the official `@lobehub/icons` geometry.
- Added provider marks to both account-switching actions and refined icon alignment.
- Added safe Claude organization identification while keeping cache freshness visible.

## 2.1.0 - 2026-08-08

- Removed the duplicated active-limit header from the dashboard.
- Moved the active provider to the top and added a restrained highlight.
- Restored the 5-hour or 7-day window label in the menu bar.
- Replaced generic provider symbols with LobeHub Codex and Claude logos.
- Added a safe shortcut to Claude Desktop profile settings for switching accounts.

## 2.0.0 - 2026-08-08

- Renamed the app to AI Limit Bar.
- Added safe local Claude Desktop usage tracking without reading credentials.
- Added automatic provider selection based on critical limits, recent activity, and the frontmost AI app.
- Replaced the single-provider menu with a combined Codex and Claude dashboard.
- Added provider marks, freshness states, and stale-data protection.
- Preserved preferences and launch-at-login settings from Codex Limit Bar.

## 1.1.1 - 2026-07-19

- Made the limit gauge and information rows follow the full menu width on every language.

## 1.1.0 - 2026-07-19

- Added English, Ukrainian, and Russian interface languages.
- Added an in-app language selector with automatic restart.
- Added full README and privacy documentation in all three languages.
- Documented and tested the green, yellow, and red indicator thresholds.

## 1.0.0 - 2026-07-19

- Added the remaining-limit indicator to the macOS menu bar.
- Added detailed 5-hour and weekly limits with reset times.
- Added active Codex account display and account switching.
- Added manual refresh, monitoring pause, and launch at login.
- Added native light and dark appearance support.
- Added a Universal build for Apple Silicon and Intel.
