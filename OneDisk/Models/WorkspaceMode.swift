import Foundation

enum WorkspaceMode: String, CaseIterable, Identifiable, Sendable {
    case storage
    case growth
    case cleanup

    var id: Self { self }

    var title: String {
        switch self {
        case .storage:
            return String(localized: "Storage", comment: "Workspace mode for current disk usage.")
        case .growth:
            return String(localized: "Growth", comment: "Workspace mode for storage changes over time.")
        case .cleanup:
            return String(localized: "Cleanup", comment: "Workspace mode for reviewed cleanup candidates.")
        }
    }

    var systemImageName: String {
        switch self {
        case .storage:
            return "square.grid.2x2"
        case .growth:
            return "chart.line.uptrend.xyaxis"
        case .cleanup:
            return "sparkles"
        }
    }
}
