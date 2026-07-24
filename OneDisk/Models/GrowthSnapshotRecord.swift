import Foundation

nonisolated struct GrowthSnapshotRecord: Codable, Identifiable, Hashable, Sendable {
    static let maximumTrackedNodeCount = 10_000

    let id: UUID
    let targetPath: String
    let targetName: String
    let scannedAt: Date
    let rootAllocatedSize: Int64
    let volumeTotalCapacity: Int64?
    let volumeAvailableCapacity: Int64?
    let warningCount: Int
    let sourceNodeCount: Int
    let nodes: [GrowthNodeRecord]

    init(snapshot: ScanSnapshot) {
        id = UUID()
        targetPath = snapshot.target.url.standardizedFileURL.path
        targetName = snapshot.target.displayName
        scannedAt = snapshot.finishedAt ?? snapshot.startedAt
        rootAllocatedSize = snapshot.root.allocatedSize
        volumeTotalCapacity = snapshot.volumeCapacity?.totalCapacity
        volumeAvailableCapacity = snapshot.volumeCapacity?.availableCapacity
        warningCount = snapshot.scanWarnings.count
        sourceNodeCount = snapshot.treeStore.nodeCount

        var tracked: [GrowthNodeRecord] = []
        tracked.reserveCapacity(min(snapshot.treeStore.nodeCount, Self.maximumTrackedNodeCount))
        snapshot.treeStore.forEachIndexedNodeID { nodeID in
            guard let node = snapshot.treeStore.node(id: nodeID) else { return }
            guard node.id == snapshot.root.id
                    || node.isDirectory
                    || node.allocatedSize >= GrowthNodeRecord.minimumTrackedFileSize else {
                return
            }
            tracked.append(GrowthNodeRecord(node: node))
        }
        if tracked.count > Self.maximumTrackedNodeCount {
            tracked.sort {
                if $0.allocatedSize == $1.allocatedSize {
                    return $0.path.localizedStandardCompare($1.path) == .orderedAscending
                }
                return $0.allocatedSize > $1.allocatedSize
            }
            tracked.removeSubrange(Self.maximumTrackedNodeCount...)
        }
        nodes = tracked
    }

    var nodeByPath: [String: GrowthNodeRecord] {
        Dictionary(uniqueKeysWithValues: nodes.map { ($0.path, $0) })
    }

    var isSparse: Bool {
        sourceNodeCount > nodes.count
    }
}
