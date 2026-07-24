import Foundation

nonisolated struct WorkspaceBreadcrumbSegment: Identifiable, Equatable, Sendable {
    let title: String
    let url: URL
    let nodeID: FileNodeRecord.ID?
    let isVolumeRoot: Bool

    var id: String {
        url.standardizedFileURL.path
    }
}

nonisolated enum WorkspaceBreadcrumbBuilder {
    typealias VolumeResolver = @Sendable (URL) -> URL?
    typealias DisplayNameResolver = @Sendable (URL) -> String

    static func segments(
        target: ScanTarget,
        nodes: [FileNodeRecord],
        volumeResolver: VolumeResolver = defaultVolumeURL,
        displayNameResolver: DisplayNameResolver = defaultDisplayName
    ) -> [WorkspaceBreadcrumbSegment] {
        let targetURL = target.url.standardizedFileURL
        let volumeURL = (
            target.kind == .volume
                ? targetURL
                : volumeResolver(targetURL)?.standardizedFileURL
        ) ?? URL(filePath: "/", directoryHint: .isDirectory)

        var segments = physicalSegments(
            from: volumeURL,
            through: targetURL,
            displayNameResolver: displayNameResolver
        )

        for node in nodes {
            let nodeURL = node.url.standardizedFileURL
            let segment = WorkspaceBreadcrumbSegment(
                title: nodeURL.path == volumeURL.path
                    ? displayNameResolver(volumeURL)
                    : node.name,
                url: nodeURL,
                nodeID: node.id,
                isVolumeRoot: nodeURL.path == volumeURL.path
            )

            if let existingIndex = segments.firstIndex(where: { $0.id == segment.id }) {
                segments[existingIndex] = segment
            } else {
                segments.append(segment)
            }
        }

        return segments
    }

    private static func physicalSegments(
        from volumeURL: URL,
        through targetURL: URL,
        displayNameResolver: DisplayNameResolver
    ) -> [WorkspaceBreadcrumbSegment] {
        var result = [
            WorkspaceBreadcrumbSegment(
                title: displayNameResolver(volumeURL),
                url: volumeURL,
                nodeID: nil,
                isVolumeRoot: true
            )
        ]

        guard targetURL.path != volumeURL.path else { return result }

        let volumeComponents = volumeURL.pathComponents
        let targetComponents = targetURL.pathComponents
        guard targetComponents.starts(with: volumeComponents) else {
            result.append(
                WorkspaceBreadcrumbSegment(
                    title: displayNameResolver(targetURL),
                    url: targetURL,
                    nodeID: nil,
                    isVolumeRoot: false
                )
            )
            return result
        }

        var currentURL = volumeURL
        for component in targetComponents.dropFirst(volumeComponents.count) {
            currentURL.append(path: component, directoryHint: .isDirectory)
            result.append(
                WorkspaceBreadcrumbSegment(
                    title: component,
                    url: currentURL,
                    nodeID: nil,
                    isVolumeRoot: false
                )
            )
        }
        return result
    }

    private static func defaultVolumeURL(for url: URL) -> URL? {
        try? url.resourceValues(forKeys: [.volumeURLKey]).volume
    }

    private static func defaultDisplayName(for url: URL) -> String {
        if let volumeName = try? url.resourceValues(forKeys: [.volumeNameKey]).volumeName,
           !volumeName.isEmpty {
            return volumeName
        }
        if url.path == "/" {
            return String(localized: "Macintosh HD", comment: "Fallback display name for the startup disk.")
        }
        return FileManager.default.displayName(atPath: url.path)
    }
}
