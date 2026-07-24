import Foundation

enum GrowthDirection: String, CaseIterable, Identifiable {
    case increase
    case decrease

    var id: Self { self }

    var title: String {
        switch self {
        case .increase:
            return String(localized: "Increase", comment: "Growth view showing paths that increased.")
        case .decrease:
            return String(localized: "Decrease", comment: "Growth view showing paths that decreased.")
        }
    }
}
