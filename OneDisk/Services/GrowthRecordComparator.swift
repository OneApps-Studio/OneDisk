import Foundation

nonisolated enum GrowthHistoryIndex {
    static func targets(from records: [GrowthSnapshotRecord]) -> [GrowthTargetHistory] {
        let grouped = Dictionary(grouping: records) { record in
            URL(filePath: record.targetPath).standardizedFileURL.path
        }

        return grouped.compactMap { path, targetRecords in
            let sorted = targetRecords.sorted { $0.scannedAt < $1.scannedAt }
            guard let latest = sorted.last else { return nil }
            return GrowthTargetHistory(
                targetPath: path,
                targetName: latest.targetName,
                records: sorted
            )
        }
        .sorted { lhs, rhs in
            if lhs.targetPath == "/" { return true }
            if rhs.targetPath == "/" { return false }
            let lhsDate = lhs.latestRecord?.scannedAt ?? .distantPast
            let rhsDate = rhs.latestRecord?.scannedAt ?? .distantPast
            if lhsDate == rhsDate {
                return lhs.targetPath.localizedStandardCompare(rhs.targetPath) == .orderedAscending
            }
            return lhsDate > rhsDate
        }
    }
}

nonisolated enum GrowthRecordComparator {
    static func compare(
        before: GrowthSnapshotRecord,
        after: GrowthSnapshotRecord,
        homeDirectory: URL = FileManager.default.homeDirectoryForCurrentUser
    ) -> GrowthRecordComparison? {
        let beforePath = URL(filePath: before.targetPath).standardizedFileURL.path
        let afterPath = URL(filePath: after.targetPath).standardizedFileURL.path
        guard beforePath == afterPath, before.scannedAt < after.scannedAt else {
            return nil
        }

        let beforeByPath = before.nodeByPath
        let afterByPath = after.nodeByPath
        let paths = Set(beforeByPath.keys).union(afterByPath.keys)
        var changes: [GrowthChange] = []
        changes.reserveCapacity(paths.count)

        for path in paths {
            let previous = beforeByPath[path]
            let current = afterByPath[path]
            let previousSize = previous?.allocatedSize ?? 0
            let currentSize = current?.allocatedSize ?? 0
            guard previousSize != currentSize else { continue }

            let evidence: GrowthChangeEvidence
            if previous != nil, current != nil {
                evidence = .exact
            } else if before.isSparse || after.isSparse {
                evidence = .sparseBaseline
            } else if current?.isDirectory == true {
                evidence = .newDirectory
            } else if current != nil {
                evidence = .newlyTrackedFile
            } else {
                evidence = .exact
            }

            changes.append(
                GrowthChange(
                    path: path,
                    previousSize: previousSize,
                    currentSize: currentSize,
                    lastModified: current?.lastModified ?? previous?.lastModified,
                    evidence: evidence
                )
            )
        }
        changes.sort {
            if $0.delta.magnitude == $1.delta.magnitude {
                return $0.path.localizedStandardCompare($1.path) == .orderedAscending
            }
            return $0.delta.magnitude > $1.delta.magnitude
        }

        let changeByPath = Dictionary(uniqueKeysWithValues: changes.map { ($0.path, $0) })
        let cleanupInsights = CleanupCatalog.rules.compactMap { rule -> GrowthCleanupInsight? in
            let path = rule.resolvedPath(homeDirectory: homeDirectory)
            guard let change = changeByPath[path], change.delta != 0 else { return nil }
            return GrowthCleanupInsight(
                ruleID: rule.id,
                title: rule.title,
                path: path,
                delta: change.delta,
                currentSize: change.currentSize,
                risk: rule.risk
            )
        }
        .sorted {
            if $0.delta.magnitude == $1.delta.magnitude {
                return $0.path.localizedStandardCompare($1.path) == .orderedAscending
            }
            return $0.delta.magnitude > $1.delta.magnitude
        }

        return GrowthRecordComparison(
            before: before,
            after: after,
            changes: changes,
            changeByPath: changeByPath,
            cleanupInsights: cleanupInsights
        )
    }
}
