import Foundation

nonisolated enum GrowthAnalyzer {
    static func analyze(
        snapshot: ScanSnapshot,
        comparedWith baseline: GrowthSnapshotRecord
    ) -> GrowthAnalysis {
        let baselineByPath = baseline.nodeByPath
        var currentByPath: [String: GrowthNodeRecord] = [:]
        currentByPath.reserveCapacity(snapshot.treeStore.nodeCount)
        var allCurrentByPath: [String: GrowthNodeRecord] = [:]
        allCurrentByPath.reserveCapacity(snapshot.treeStore.nodeCount)
        var positiveSizeByNodeID: [String: Int64] = [:]
        positiveSizeByNodeID.reserveCapacity(snapshot.treeStore.nodeCount)

        snapshot.treeStore.forEachIndexedNodeID { nodeID in
            guard let node = snapshot.treeStore.node(id: nodeID) else { return }
            let current = GrowthNodeRecord(node: node)
            allCurrentByPath[current.path] = current
            guard node.id == snapshot.root.id
                    || node.isDirectory
                    || node.allocatedSize >= GrowthNodeRecord.minimumTrackedFileSize else {
                positiveSizeByNodeID[nodeID] = 0
                return
            }
            currentByPath[current.path] = current
            let previous = baselineByPath[current.path]?.allocatedSize ?? 0
            positiveSizeByNodeID[nodeID] = max(current.allocatedSize - previous, 0)
        }

        var changes: [GrowthChange] = []
        changes.reserveCapacity(currentByPath.count)
        for (path, current) in currentByPath {
            let previousRecord = baselineByPath[path]
            let previous = previousRecord?.allocatedSize ?? 0
            guard previous != current.allocatedSize else { continue }
            let evidence: GrowthChangeEvidence
            if previousRecord != nil {
                evidence = .exact
            } else if baseline.isSparse {
                evidence = .sparseBaseline
            } else if current.isDirectory {
                evidence = .newDirectory
            } else {
                evidence = .newlyTrackedFile
            }
            changes.append(
                GrowthChange(
                    path: path,
                    previousSize: previous,
                    currentSize: current.allocatedSize,
                    lastModified: current.lastModified,
                    evidence: evidence
                )
            )
        }
        for (path, previous) in baselineByPath where currentByPath[path] == nil {
            let current = allCurrentByPath[path]
            changes.append(
                GrowthChange(
                    path: path,
                    previousSize: previous.allocatedSize,
                    currentSize: current?.allocatedSize ?? 0,
                    lastModified: current?.lastModified ?? previous.lastModified,
                    evidence: .exact
                )
            )
        }
        changes.sort {
            let lhsMagnitude = $0.delta.magnitude
            let rhsMagnitude = $1.delta.magnitude
            if lhsMagnitude == rhsMagnitude {
                return $0.path.localizedStandardCompare($1.path) == .orderedAscending
            }
            return lhsMagnitude > rhsMagnitude
        }

        let growthStore = (try? snapshot.treeStore.projectingAllocatedSizes(
            positiveSizeByNodeID,
            cancellationCheck: {}
        )) ?? snapshot.treeStore

        return GrowthAnalysis(
            baseline: baseline,
            currentDate: snapshot.finishedAt ?? snapshot.startedAt,
            netChange: snapshot.root.allocatedSize - baseline.rootAllocatedSize,
            changes: changes,
            deltaByPath: Dictionary(uniqueKeysWithValues: changes.map { ($0.path, $0.delta) }),
            growthTreeStore: growthStore
        )
    }
}
