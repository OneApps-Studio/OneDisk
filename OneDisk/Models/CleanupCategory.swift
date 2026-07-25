import Foundation

nonisolated enum CleanupCategory: String, CaseIterable, Codable, Identifiable, Sendable {
    case systemJunk
    case applicationCaches
    case browserData
    case developerTools

    var id: Self { self }

    var title: String {
        switch self {
        case .systemJunk:
            return String(localized: "System Junk", comment: "Cleanup category for logs and diagnostics.")
        case .applicationCaches:
            return String(localized: "Application Caches", comment: "Cleanup category for general app caches.")
        case .browserData:
            return String(localized: "Browser Caches", comment: "Cleanup category for browser caches.")
        case .developerTools:
            return String(localized: "Developer Caches", comment: "Cleanup category for developer tool caches.")
        }
    }

    var subtitle: String {
        switch self {
        case .systemJunk:
            return String(localized: "Old diagnostics, reports, and logs.")
        case .applicationCaches:
            return String(localized: "Cache folders created by installed apps.")
        case .browserData:
            return String(localized: "Regenerable browser cache data only.")
        case .developerTools:
            return String(localized: "Build products, indexes, and package downloads.")
        }
    }

    var systemImageName: String {
        switch self {
        case .systemJunk:
            return "macwindow.badge.plus"
        case .applicationCaches:
            return "app.dashed"
        case .browserData:
            return "globe"
        case .developerTools:
            return "hammer"
        }
    }
}
