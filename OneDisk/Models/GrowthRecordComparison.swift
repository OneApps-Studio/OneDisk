import Foundation

nonisolated struct GrowthTargetHistory: Identifiable, Hashable, Sendable {
    let targetPath: String
    let targetName: String
    let records: [GrowthSnapshotRecord]

    var id: String { targetPath }
    var latestRecord: GrowthSnapshotRecord? { records.last }
}

nonisolated struct GrowthCleanupInsight: Identifiable, Hashable, Sendable {
    let ruleID: String
    let title: String
    let path: String
    let delta: Int64
    let currentSize: Int64
    let risk: CleanupRisk

    var id: String { ruleID }
}

nonisolated struct GrowthRecordComparison: Sendable {
    let before: GrowthSnapshotRecord
    let after: GrowthSnapshotRecord
    let changes: [GrowthChange]
    let changeByPath: [String: GrowthChange]
    let cleanupInsights: [GrowthCleanupInsight]

    var scannedSizeChange: Int64 {
        after.rootAllocatedSize - before.rootAllocatedSize
    }

    var volumeUsedAfter: Int64? {
        guard let total = after.volumeTotalCapacity,
              let available = after.volumeAvailableCapacity else {
            return nil
        }
        return max(total - available, 0)
    }

    var volumeUsedChange: Int64? {
        guard let beforeTotal = before.volumeTotalCapacity,
              let beforeAvailable = before.volumeAvailableCapacity,
              let afterTotal = after.volumeTotalCapacity,
              let afterAvailable = after.volumeAvailableCapacity else {
            return nil
        }
        return (afterTotal - afterAvailable) - (beforeTotal - beforeAvailable)
    }

    var developerCacheGrowth: Int64 {
        cleanupInsights
            .filter { $0.delta > 0 && $0.risk != .protected }
            .reduce(into: Int64(0)) { $0 += $1.delta }
    }

    var hasSparseEvidence: Bool {
        before.isSparse || after.isSparse
    }

    func directChanges(
        under parentPath: String,
        direction: GrowthDirectionValue
    ) -> [GrowthChange] {
        changes
            .filter { change in
                change.path != Self.normalized(parentPath)
                    && Self.parentPath(of: change.path) == Self.normalized(parentPath)
                    && direction.includes(change.delta)
            }
            .sorted(by: Self.changeSort)
    }

    func hasChanges(
        below path: String,
        direction: GrowthDirectionValue
    ) -> Bool {
        let normalized = Self.normalized(path)
        let prefix = normalized == "/" ? "/" : normalized + "/"
        return changes.contains {
            $0.path != normalized
                && $0.path.hasPrefix(prefix)
                && direction.includes($0.delta)
        }
    }

    func topContributors(
        direction: GrowthDirectionValue,
        limit: Int = 8
    ) -> [GrowthChange] {
        let candidates = changes.filter { direction.includes($0.delta) }
        let specific = candidates.filter { candidate in
            let candidateMagnitude = candidate.delta.magnitude
            guard candidateMagnitude > 0 else { return false }
            let prefix = candidate.path == "/" ? "/" : candidate.path + "/"
            return !candidates.contains { descendant in
                descendant.path != candidate.path
                    && descendant.path.hasPrefix(prefix)
                    && Double(descendant.delta.magnitude) >= Double(candidateMagnitude) * 0.72
            }
        }

        return Array(specific.sorted(by: Self.changeSort).prefix(max(limit, 0)))
    }

    func cleanupInsight(for path: String) -> GrowthCleanupInsight? {
        let normalized = Self.normalized(path)
        return cleanupInsights.first {
            normalized == $0.path || normalized.hasPrefix($0.path + "/")
        }
    }

    private static func changeSort(_ lhs: GrowthChange, _ rhs: GrowthChange) -> Bool {
        if lhs.delta.magnitude == rhs.delta.magnitude {
            return lhs.path.localizedStandardCompare(rhs.path) == .orderedAscending
        }
        return lhs.delta.magnitude > rhs.delta.magnitude
    }

    private static func parentPath(of path: String) -> String {
        URL(filePath: normalized(path)).deletingLastPathComponent().standardizedFileURL.path
    }

    private static func normalized(_ path: String) -> String {
        URL(filePath: path).standardizedFileURL.path
    }
}

nonisolated enum GrowthDirectionValue: String, CaseIterable, Identifiable, Sendable {
    case increase
    case decrease

    var id: Self { self }

    func includes(_ delta: Int64) -> Bool {
        switch self {
        case .increase:
            return delta > 0
        case .decrease:
            return delta < 0
        }
    }
}
