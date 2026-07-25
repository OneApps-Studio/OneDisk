import Foundation

nonisolated enum MenuBarDisplayStyle: String, CaseIterable, Identifiable, Sendable {
    case compact
    case percentage
    case detailed
    case iconOnly

    static let storageKey = "menuBarDisplayStyle"

    var id: Self { self }

    var title: String {
        switch self {
        case .compact:
            return String(localized: "Compact", comment: "Menu bar disk-space display style.")
        case .percentage:
            return String(localized: "Percentage", comment: "Menu bar disk-space display style.")
        case .detailed:
            return String(localized: "Detailed", comment: "Menu bar disk-space display style.")
        case .iconOnly:
            return String(localized: "Icon Only", comment: "Menu bar disk-space display style.")
        }
    }

    var showsIcon: Bool {
        self == .detailed || self == .iconOnly
    }

    func text(available: Int64?, total: Int64?) -> String? {
        switch self {
        case .compact:
            return available.map { OneDiskFormatters.roundedSize($0, compactUnit: true) } ?? "—"
        case .percentage:
            guard let available, let total else { return "—" }
            return OneDiskFormatters.roundedPercentage(part: available, total: total) ?? "—"
        case .detailed:
            return available.map(OneDiskFormatters.size) ?? "—"
        case .iconOnly:
            return nil
        }
    }
}
