import Foundation

nonisolated enum CleanupCatalog {
    static let rules: [CleanupRule] = [
        CleanupRule(
            id: "xcode-derived-data",
            title: "Xcode DerivedData",
            pathTemplate: "~/Library/Developer/Xcode/DerivedData",
            risk: .regenerable,
            scope: .children,
            minimumAgeDays: 7,
            explanation: "Build products and indexes that Xcode recreates on demand.",
            blockedProcessNames: ["Xcode"]
        ),
        CleanupRule(
            id: "core-simulator-logs",
            title: "CoreSimulator Logs",
            pathTemplate: "~/Library/Logs/CoreSimulator",
            risk: .regenerable,
            scope: .children,
            minimumAgeDays: 7,
            explanation: "Simulator logs older than seven days. Simulator device data is not included.",
            blockedProcessNames: []
        ),
        CleanupRule(
            id: "npm-download-cache",
            title: "npm Download Cache",
            pathTemplate: "~/.npm/_cacache",
            risk: .regenerable,
            scope: .exact,
            minimumAgeDays: nil,
            explanation: "Downloaded npm packages that can be fetched again.",
            blockedProcessNames: []
        ),
        CleanupRule(
            id: "pnpm-store",
            title: "pnpm Store",
            pathTemplate: "~/Library/pnpm/store",
            risk: .reviewRequired,
            scope: .exact,
            minimumAgeDays: nil,
            explanation: "Shared package content. Cleaning may require large downloads on the next install.",
            blockedProcessNames: []
        ),
        CleanupRule(
            id: "homebrew-cache",
            title: "Homebrew Downloads",
            pathTemplate: "~/Library/Caches/Homebrew",
            risk: .regenerable,
            scope: .exact,
            minimumAgeDays: nil,
            explanation: "Downloaded bottles and source archives that Homebrew can fetch again.",
            blockedProcessNames: []
        ),
        CleanupRule(
            id: "yarn-cache",
            title: "Yarn Download Cache",
            pathTemplate: "~/Library/Caches/Yarn",
            risk: .regenerable,
            scope: .exact,
            minimumAgeDays: nil,
            explanation: "Downloaded package data that Yarn can fetch again.",
            blockedProcessNames: []
        ),
        CleanupRule(
            id: "chrome-cache",
            title: "Google Chrome Cache",
            pathTemplate: "~/Library/Caches/Google/Chrome",
            risk: .reviewRequired,
            scope: .exact,
            minimumAgeDays: nil,
            explanation: "Browser cache only. Chrome profiles, history, cookies, and settings are not included.",
            blockedProcessNames: ["Google Chrome", "com.google.Chrome"]
        ),
        CleanupRule(
            id: "playwright-browsers",
            title: "Playwright Browser Downloads",
            pathTemplate: "~/Library/Caches/ms-playwright",
            risk: .reviewRequired,
            scope: .exact,
            minimumAgeDays: nil,
            explanation: "Browser runtimes used by tests. Confirm no Playwright or test browser process is running.",
            blockedProcessNames: [
                "playwright",
                "headless_shell",
                "Chrome for Testing",
            ]
        ),
        CleanupRule(
            id: "xcode-archives-protected",
            title: "Xcode Archives",
            pathTemplate: "~/Library/Developer/Xcode/Archives",
            risk: .protected,
            scope: .exact,
            minimumAgeDays: nil,
            explanation: "Archives can contain irreplaceable dSYMs and release builds. OneDisk never removes them.",
            blockedProcessNames: []
        ),
        CleanupRule(
            id: "simulator-devices-protected",
            title: "CoreSimulator Devices",
            pathTemplate: "~/Library/Developer/CoreSimulator/Devices",
            risk: .protected,
            scope: .exact,
            minimumAgeDays: nil,
            explanation: "Simulator devices must be managed with simctl and runtime-state checks, never raw file deletion.",
            blockedProcessNames: []
        ),
        CleanupRule(
            id: "codex-sessions-protected",
            title: "Codex Sessions",
            pathTemplate: "~/.codex/sessions",
            risk: .protected,
            scope: .exact,
            minimumAgeDays: nil,
            explanation: "Conversation history may be in use or may not be recoverable. OneDisk only reports it.",
            blockedProcessNames: []
        ),
        CleanupRule(
            id: "downloads-protected",
            title: "Downloads",
            pathTemplate: "~/Downloads",
            risk: .protected,
            scope: .exact,
            minimumAgeDays: nil,
            explanation: "Downloads can contain personal files. OneDisk only reports it.",
            blockedProcessNames: []
        ),
        CleanupRule(
            id: "movies-protected",
            title: "Movies",
            pathTemplate: "~/Movies",
            risk: .protected,
            scope: .exact,
            minimumAgeDays: nil,
            explanation: "Movies and exported videos are personal data. OneDisk only reports them.",
            blockedProcessNames: []
        ),
        CleanupRule(
            id: "pictures-protected",
            title: "Pictures",
            pathTemplate: "~/Pictures",
            risk: .protected,
            scope: .exact,
            minimumAgeDays: nil,
            explanation: "Pictures and photo libraries are personal data. OneDisk only reports them.",
            blockedProcessNames: []
        ),
        CleanupRule(
            id: "containers-protected",
            title: "Application Containers",
            pathTemplate: "~/Library/Containers",
            risk: .protected,
            scope: .exact,
            minimumAgeDays: nil,
            explanation: "Application containers can hold user documents and databases. OneDisk never bulk-removes them.",
            blockedProcessNames: []
        ),
        CleanupRule(
            id: "mail-protected",
            title: "Mail Data",
            pathTemplate: "~/Library/Mail",
            risk: .protected,
            scope: .exact,
            minimumAgeDays: nil,
            explanation: "Mail messages and attachments are protected personal data.",
            blockedProcessNames: []
        ),
        CleanupRule(
            id: "messages-protected",
            title: "Messages Data",
            pathTemplate: "~/Library/Messages",
            risk: .protected,
            scope: .exact,
            minimumAgeDays: nil,
            explanation: "Messages and attachments are protected personal data.",
            blockedProcessNames: []
        ),
        CleanupRule(
            id: "chrome-profile-protected",
            title: "Google Chrome Profile",
            pathTemplate: "~/Library/Application Support/Google/Chrome",
            risk: .protected,
            scope: .exact,
            minimumAgeDays: nil,
            explanation: "Chrome profiles contain history, cookies, sessions, and settings. OneDisk never removes them.",
            blockedProcessNames: []
        ),
        CleanupRule(
            id: "codex-protected",
            title: "Codex Data",
            pathTemplate: "~/.codex",
            risk: .protected,
            scope: .exact,
            minimumAgeDays: nil,
            explanation: "Codex data may contain active sessions, history, configuration, and memory. OneDisk only reports it.",
            blockedProcessNames: []
        ),
        CleanupRule(
            id: "superpowers-protected",
            title: "Agent Worktrees",
            pathTemplate: "~/.config/superpowers",
            risk: .protected,
            scope: .exact,
            minimumAgeDays: nil,
            explanation: "Agent worktrees may contain unique commits or unmerged changes. OneDisk never removes them.",
            blockedProcessNames: []
        ),
        CleanupRule(
            id: "source-code-protected",
            title: "Source Code",
            pathTemplate: "~/code",
            risk: .protected,
            scope: .exact,
            minimumAgeDays: nil,
            explanation: "Project source and Git worktrees require repository-aware checks. OneDisk only reports them.",
            blockedProcessNames: []
        ),
        CleanupRule(
            id: "trash-protected",
            title: "Trash",
            pathTemplate: "~/.Trash",
            risk: .protected,
            scope: .exact,
            minimumAgeDays: nil,
            explanation: "OneDisk does not empty the Trash automatically.",
            blockedProcessNames: []
        ),
    ]
}
