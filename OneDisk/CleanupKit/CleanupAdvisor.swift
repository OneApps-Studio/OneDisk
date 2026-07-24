import Foundation

nonisolated enum CleanupAdvisor {
    static func suggestions(
        for snapshot: ScanSnapshot,
        homeDirectory: URL = FileManager.default.homeDirectoryForCurrentUser,
        now: Date = .now,
        safetyGuard: CleanupSafetyGuard = CleanupSafetyGuard()
    ) -> [CleanupSuggestion] {
        var nodeByPath: [String: FileNodeRecord] = [:]
        nodeByPath.reserveCapacity(snapshot.treeStore.nodeCount)
        snapshot.treeStore.forEachIndexedNodeID { nodeID in
            guard let node = snapshot.treeStore.node(id: nodeID) else { return }
            nodeByPath[node.url.standardizedFileURL.path] = node
        }

        var suggestions: [CleanupSuggestion] = []
        for rule in CleanupCatalog.rules {
            let path = rule.resolvedPath(homeDirectory: homeDirectory)
            guard let root = nodeByPath[path] else { continue }
            let candidates: [FileNodeRecord]
            switch rule.scope {
            case .exact:
                candidates = [root]
            case .children:
                candidates = snapshot.treeStore.children(of: root.id)
            }

            for node in candidates where node.allocatedSize > 0 {
                guard !node.isSymbolicLink,
                      (try? safetyGuard.validatePath(node.url)) != nil else {
                    continue
                }

                let isOldEnough = isOldEnough(
                    node.lastModified,
                    minimumAgeDays: rule.minimumAgeDays,
                    now: now
                )
                suggestions.append(
                    CleanupSuggestion(
                        nodeID: node.id,
                        path: node.url.standardizedFileURL.path,
                        title: rule.scope == .children ? "\(rule.title) · \(node.name)" : rule.title,
                        allocatedSize: node.allocatedSize,
                        lastModified: node.lastModified,
                        risk: rule.risk,
                        explanation: rule.explanation,
                        blockedProcessNames: rule.blockedProcessNames,
                        isOldEnough: isOldEnough
                    )
                )
            }
        }

        return suggestions.sorted {
            if $0.risk != $1.risk {
                return $0.risk.rawValue < $1.risk.rawValue
            }
            if $0.allocatedSize != $1.allocatedSize {
                return $0.allocatedSize > $1.allocatedSize
            }
            return $0.path.localizedStandardCompare($1.path) == .orderedAscending
        }
    }

    private static func isOldEnough(
        _ lastModified: Date?,
        minimumAgeDays: Int?,
        now: Date
    ) -> Bool {
        guard let minimumAgeDays else { return true }
        guard let lastModified else { return false }
        let threshold = Calendar.current.date(
            byAdding: .day,
            value: -minimumAgeDays,
            to: now
        ) ?? now
        return lastModified < threshold
    }
}
