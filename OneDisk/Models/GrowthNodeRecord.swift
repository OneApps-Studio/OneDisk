import Foundation

nonisolated struct GrowthNodeRecord: Codable, Hashable, Sendable {
    static let minimumTrackedFileSize: Int64 = 1_048_576

    let path: String
    let allocatedSize: Int64
    let logicalSize: Int64
    let isDirectory: Bool
    let lastModified: Date?

    init(node: FileNodeRecord) {
        path = node.url.standardizedFileURL.path
        allocatedSize = node.allocatedSize
        logicalSize = node.logicalSize
        isDirectory = node.isDirectory
        lastModified = node.lastModified
    }
}
