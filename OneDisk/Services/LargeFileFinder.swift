import Foundation

nonisolated enum LargeFileFinder {
    private static let videoExtensions: Set<String> = [
        "avi", "m4v", "mkv", "mov", "mp4", "mpeg", "mpg", "webm",
    ]
    private static let archiveExtensions: Set<String> = [
        "7z", "bz2", "dmg", "gz", "iso", "pkg", "rar", "tar", "tgz", "xip", "zip",
    ]
    private static let applicationExtensions: Set<String> = [
        "app", "bundle", "framework", "photoslibrary",
    ]
    private static let developerPathComponents: Set<String> = [
        ".build", ".gradle", ".next", ".nuxt", ".swiftpm", "build", "DerivedData",
        "dist", "node_modules", "Pods", "target",
    ]

    static func records(
        in snapshot: ScanSnapshot,
        minimumAllocatedSize: Int64,
        limit: Int = 500
    ) -> [LargeFileRecord] {
        guard minimumAllocatedSize >= 0, limit > 0 else { return [] }

        var records: [LargeFileRecord] = []
        records.reserveCapacity(min(limit, 500))
        snapshot.treeStore.forEachIndexedNodeID { nodeID in
            guard let node = snapshot.treeStore.node(id: nodeID),
                  !node.isSynthetic,
                  !node.isSymbolicLink,
                  !node.isAutoSummarized,
                  (!node.isDirectory || node.isPackage),
                  node.allocatedSize >= minimumAllocatedSize else {
                return
            }
            records.append(
                LargeFileRecord(
                    node: node,
                    category: category(for: node)
                )
            )
        }

        records.sort {
            if $0.node.allocatedSize != $1.node.allocatedSize {
                return $0.node.allocatedSize > $1.node.allocatedSize
            }
            return $0.node.url.path.localizedStandardCompare($1.node.url.path) == .orderedAscending
        }
        return Array(records.prefix(limit))
    }

    static func category(for node: FileNodeRecord) -> LargeFileCategory {
        let pathComponents = Set(node.url.standardizedFileURL.pathComponents)
        if !developerPathComponents.isDisjoint(with: pathComponents) {
            return .developerArtifacts
        }

        let pathExtension = node.url.pathExtension.lowercased()
        if videoExtensions.contains(pathExtension) {
            return .video
        }
        if archiveExtensions.contains(pathExtension) {
            return .archives
        }
        if node.isPackage || applicationExtensions.contains(pathExtension) {
            return .applications
        }
        return .other
    }
}
