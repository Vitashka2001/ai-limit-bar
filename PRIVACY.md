# Privacy

[English](PRIVACY.md) · [Українська](PRIVACY.uk.md) · [Русский](PRIVACY.ru.md)

AI Limit Bar runs entirely on the user's Mac.

The app:

- does not collect analytics or telemetry;
- does not use its own server;
- does not read or store passwords, cookies, session storage, access tokens, refresh tokens, or API keys;
- does not request keyboard input, screen recording, microphone, camera, or broad file access;
- receives Codex account and limit information from the locally installed `codex app-server`;
- receives Claude Code rate-limit percentages and reset timestamps through its official local `statusLine` interface;
- reads the cached usage percentages, reset times, and sample time from `~/.claude.json`; other contents of that file are ignored and never stored or logged;
- runs the official `claude -p /usage` command so that Claude Code refreshes that cache using its own sign-in;
- can passively read Claude Desktop's local `plan-usage-history.json` usage cache for percentages, timestamps, and its non-secret organization identifier.

When **Automatic Claude updates** is switched on from the menu, AI Limit Bar adds a command to `~/.claude/settings.json`. Claude Code can send its normal status-line JSON to that command after responses. AI Limit Bar stores only the two rate-limit percentages, reset timestamps, capture time, and last-change time. It does not store session identifiers, workspace paths, prompts, responses, or model context.

Claude Desktop's cache does not contain email, plan type, or reset times. Stale data (older than 10 minutes from Claude Code or 20 minutes from Desktop) is shown dimmed and only when no fresh limit is available. If Claude Code is not installed or does not answer, automatic updates may launch Claude Desktop without activation, hide it, and restore the previously active application if necessary. AI Limit Bar tracks the exact process it started and terminates it after fresh data arrives or after a 30-second timeout. It does not launch or terminate another instance when Desktop is already running, and skips this fallback when Desktop is not installed.

When the user switches Codex accounts, Codex opens its official browser authentication flow. The new account becomes active for other local Codex tools on the same Mac.

The user can stop all polling through **Limit monitoring** or close the app through **Quit completely**.
