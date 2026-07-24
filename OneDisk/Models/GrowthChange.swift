import Foundation

nonisolated enum GrowthChangeEvidence: Hashable, Sendable {
    case exact
    case newDirectory
    case newlyTrackedFile
    case sparseBaseline

    var reportLabel: String {
        switch self {
        case .exact:
            return "精确路径差值"
        case .newDirectory:
            return "新目录"
        case .newlyTrackedFile:
            return "新文件或上次小于 1 MB"
        case .sparseBaseline:
            return "证据不足：上次基线已截断"
        }
    }
}

nonisolated struct GrowthChange: Identifiable, Hashable, Sendable {
    let path: String
    let previousSize: Int64
    let currentSize: Int64
    let lastModified: Date?
    let evidence: GrowthChangeEvidence

    var id: String { path }
    var name: String { URL(filePath: path).lastPathComponent }
    var delta: Int64 { currentSize - previousSize }
}
