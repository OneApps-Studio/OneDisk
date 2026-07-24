import Foundation

enum StorageLayoutMode: String, CaseIterable, Identifiable {
    case focused
    case classic

    var id: Self { self }

    var title: String {
        switch self {
        case .focused:
            String(localized: "Focused View")
        case .classic:
            String(localized: "Classic Radix View")
        }
    }

    var systemImageName: String {
        switch self {
        case .focused:
            "rectangle.split.2x1"
        case .classic:
            "rectangle.split.1x2"
        }
    }
}
