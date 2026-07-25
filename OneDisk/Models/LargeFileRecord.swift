import Foundation

nonisolated enum LargeFileCategory: String, CaseIterable, Identifiable, Sendable {
    case video
    case archives
    case applications
    case developerArtifacts
    case other

    var id: Self { self }

    var title: String {
        switch self {
        case .video:
            return String(localized: "Videos", comment: "Large-file category.")
        case .archives:
            return String(localized: "Archives & Installers", comment: "Large-file category.")
        case .applications:
            return String(localized: "Apps & Packages", comment: "Large-file category.")
        case .developerArtifacts:
            return String(localized: "Developer Artifacts", comment: "Large-file category.")
        case .other:
            return String(localized: "Other Files", comment: "Large-file category.")
        }
    }

    var systemImageName: String {
        switch self {
        case .video:
            return "film"
        case .archives:
            return "archivebox"
        case .applications:
            return "shippingbox"
        case .developerArtifacts:
            return "hammer"
        case .other:
            return "doc"
        }
    }
}

nonisolated enum LargeFileMinimumSize: Int64, CaseIterable, Identifiable, Sendable {
    case oneHundredMB = 100_000_000
    case fiveHundredMB = 500_000_000
    case oneGB = 1_000_000_000
    case fiveGB = 5_000_000_000

    var id: Self { self }

    var title: String {
        switch self {
        case .oneHundredMB:
            return String(localized: "100 MB and larger")
        case .fiveHundredMB:
            return String(localized: "500 MB and larger")
        case .oneGB:
            return String(localized: "1 GB and larger")
        case .fiveGB:
            return String(localized: "5 GB and larger")
        }
    }
}

nonisolated struct LargeFileRecord: Identifiable, Sendable {
    let node: FileNodeRecord
    let category: LargeFileCategory

    var id: String { node.id }
}
