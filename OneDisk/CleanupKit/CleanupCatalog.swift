import Foundation

/*
 The developer-cache rules below adapt the cache-only target taxonomy from:
 https://github.com/iliyami/MacSai/blob/8c66f547bb1ed6abaff15c592f5ab01b86d65d42/Sources/MacCleanKit/Categories/DeveloperCacheCategories.swift

 Copyright (c) 2026, Mac Sai Contributors
 Licensed under the BSD 3-Clause License. See THIRD_PARTY_NOTICES.md.

 OneDisk deliberately excludes MacSai targets that can contain archives,
 simulator devices, application data, or broad user caches.
 */
nonisolated enum CleanupCatalog {
    static let discoveryRuleIDs: Set<String> = [
        "user-application-caches",
        "user-logs",
    ]

    static let rules: [CleanupRule] = [
        CleanupRule(
            id: "user-application-caches",
            title: "Application Cache",
            pathTemplate: "~/Library/Caches",
            category: .applicationCaches,
            risk: .reviewRequired,
            scope: .children,
            minimumAgeDays: nil,
            explanation: "Cache data created by an installed app. Quit the related app and review before cleaning.",
            blockedProcessNames: []
        ),
        CleanupRule(
            id: "user-logs",
            title: "Application Log",
            pathTemplate: "~/Library/Logs",
            category: .systemJunk,
            risk: .reviewRequired,
            scope: .children,
            minimumAgeDays: 14,
            explanation: "A user-level log folder that has not changed for at least fourteen days.",
            blockedProcessNames: []
        ),
        CleanupRule(
            id: "diagnostic-reports",
            title: "Diagnostic Report",
            pathTemplate: "~/Library/Logs/DiagnosticReports",
            category: .systemJunk,
            risk: .regenerable,
            scope: .children,
            minimumAgeDays: 7,
            explanation: "Crash and diagnostic reports older than seven days.",
            blockedProcessNames: []
        ),
        CleanupRule(
            id: "safari-cache",
            title: "Safari Cache",
            pathTemplate: "~/Library/Caches/com.apple.Safari",
            category: .browserData,
            risk: .reviewRequired,
            scope: .exact,
            minimumAgeDays: nil,
            explanation: "Safari cache only. History, cookies, passwords, and website data are excluded.",
            blockedProcessNames: ["Safari"]
        ),
        CleanupRule(
            id: "firefox-cache",
            title: "Firefox Cache",
            pathTemplate: "~/Library/Caches/Firefox",
            category: .browserData,
            risk: .reviewRequired,
            scope: .exact,
            minimumAgeDays: nil,
            explanation: "Firefox cache only. Profiles, history, cookies, and settings are excluded.",
            blockedProcessNames: ["Firefox"]
        ),
        CleanupRule(
            id: "edge-cache",
            title: "Microsoft Edge Cache",
            pathTemplate: "~/Library/Caches/Microsoft Edge",
            category: .browserData,
            risk: .reviewRequired,
            scope: .exact,
            minimumAgeDays: nil,
            explanation: "Microsoft Edge cache only. Profiles and browsing data are excluded.",
            blockedProcessNames: ["Microsoft Edge"]
        ),
        CleanupRule(
            id: "brave-cache",
            title: "Brave Browser Cache",
            pathTemplate: "~/Library/Caches/BraveSoftware/Brave-Browser",
            category: .browserData,
            risk: .reviewRequired,
            scope: .exact,
            minimumAgeDays: nil,
            explanation: "Brave cache only. Profiles and browsing data are excluded.",
            blockedProcessNames: ["Brave Browser"]
        ),
        CleanupRule(
            id: "arc-cache",
            title: "Arc Cache",
            pathTemplate: "~/Library/Caches/company.thebrowser.Browser",
            category: .browserData,
            risk: .reviewRequired,
            scope: .exact,
            minimumAgeDays: nil,
            explanation: "Arc cache only. Spaces, profiles, history, and settings are excluded.",
            blockedProcessNames: ["Arc"]
        ),
        CleanupRule(
            id: "xcode-derived-data",
            title: "Xcode DerivedData",
            pathTemplate: "~/Library/Developer/Xcode/DerivedData",
            category: .developerTools,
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
            category: .systemJunk,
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
            id: "cargo-download-cache",
            title: "Cargo Download Cache",
            pathTemplate: "~/.cargo/registry/cache",
            risk: .regenerable,
            scope: .exact,
            minimumAgeDays: nil,
            explanation: "Downloaded Rust crates that Cargo can fetch again.",
            blockedProcessNames: ["cargo"]
        ),
        CleanupRule(
            id: "pip-download-cache",
            title: "pip Download Cache",
            pathTemplate: "~/Library/Caches/pip",
            risk: .regenerable,
            scope: .exact,
            minimumAgeDays: nil,
            explanation: "Downloaded Python packages that pip can fetch again.",
            blockedProcessNames: ["pip"]
        ),
        CleanupRule(
            id: "gradle-cache",
            title: "Gradle Build Cache",
            pathTemplate: "~/.gradle/caches",
            risk: .regenerable,
            scope: .exact,
            minimumAgeDays: nil,
            explanation: "Gradle dependency and build caches that can be regenerated.",
            blockedProcessNames: ["gradle", "GradleDaemon"]
        ),
        CleanupRule(
            id: "gradle-wrapper-downloads",
            title: "Gradle Wrapper Downloads",
            pathTemplate: "~/.gradle/wrapper/dists",
            risk: .regenerable,
            scope: .exact,
            minimumAgeDays: nil,
            explanation: "Downloaded Gradle distributions that the wrapper can fetch again.",
            blockedProcessNames: ["gradle", "GradleDaemon"]
        ),
        CleanupRule(
            id: "swiftpm-cache",
            title: "Swift Package Manager Cache",
            pathTemplate: "~/Library/Caches/org.swift.swiftpm",
            risk: .regenerable,
            scope: .exact,
            minimumAgeDays: nil,
            explanation: "Downloaded Swift package data that SwiftPM can fetch again.",
            blockedProcessNames: ["swift", "swift-build", "xcodebuild", "Xcode"]
        ),
        CleanupRule(
            id: "cocoapods-cache",
            title: "CocoaPods Cache",
            pathTemplate: "~/Library/Caches/CocoaPods",
            risk: .regenerable,
            scope: .exact,
            minimumAgeDays: nil,
            explanation: "Downloaded pod archives that CocoaPods can fetch again.",
            blockedProcessNames: ["pod"]
        ),
        CleanupRule(
            id: "codex-temp-cache",
            title: "Codex Temporary Cache",
            pathTemplate: "~/.codex/.tmp",
            risk: .regenerable,
            scope: .exact,
            minimumAgeDays: nil,
            explanation: "Temporary Codex files. Sessions, memory, configuration, and history are excluded.",
            blockedProcessNames: ["Codex"]
        ),
        CleanupRule(
            id: "codex-download-cache",
            title: "Codex Download Cache",
            pathTemplate: "~/.codex/cache",
            risk: .regenerable,
            scope: .exact,
            minimumAgeDays: nil,
            explanation: "Regenerable Codex cache data. Sessions, memory, configuration, and history are excluded.",
            blockedProcessNames: ["Codex"]
        ),
        CleanupRule(
            id: "cursor-cache",
            title: "Cursor App Cache",
            pathTemplate: "~/Library/Application Support/Cursor/Cache",
            risk: .regenerable,
            scope: .exact,
            minimumAgeDays: nil,
            explanation: "Cursor application cache. User settings, projects, history, and extensions are excluded.",
            blockedProcessNames: ["Cursor"]
        ),
        CleanupRule(
            id: "cursor-code-cache",
            title: "Cursor Code Cache",
            pathTemplate: "~/Library/Application Support/Cursor/Code Cache",
            risk: .regenerable,
            scope: .exact,
            minimumAgeDays: nil,
            explanation: "Cursor compiled code cache. User settings, projects, history, and extensions are excluded.",
            blockedProcessNames: ["Cursor"]
        ),
        CleanupRule(
            id: "chrome-cache",
            title: "Google Chrome Cache",
            pathTemplate: "~/Library/Caches/Google/Chrome",
            category: .browserData,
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
