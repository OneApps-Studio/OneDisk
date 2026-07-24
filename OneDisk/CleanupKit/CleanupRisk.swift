import Foundation

nonisolated enum CleanupRisk: Int, Codable, CaseIterable, Hashable, Sendable {
    case regenerable
    case reviewRequired
    case protected

    var title: String {
        switch self {
        case .regenerable:
            return String(localized: "Regenerable", comment: "Cleanup risk for data that applications can rebuild.")
        case .reviewRequired:
            return String(localized: "Review Required", comment: "Cleanup risk for data that needs explicit review.")
        case .protected:
            return String(localized: "Protected", comment: "Cleanup risk for data OneDisk will not remove.")
        }
    }

    var systemImageName: String {
        switch self {
        case .regenerable:
            return "checkmark.shield"
        case .reviewRequired:
            return "exclamationmark.triangle"
        case .protected:
            return "lock.shield"
        }
    }
}
