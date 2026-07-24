import Foundation

nonisolated struct CleanupSuggestion: Identifiable, Hashable, Sendable {
    let nodeID: FileNodeRecord.ID
    let path: String
    let title: String
    let allocatedSize: Int64
    let lastModified: Date?
    let risk: CleanupRisk
    let explanation: String
    let blockedProcessNames: [String]
    let isOldEnough: Bool

    var id: String { "\(nodeID)|\(title)" }
    var canAddToCleanup: Bool { risk != .protected && isOldEnough }
}
