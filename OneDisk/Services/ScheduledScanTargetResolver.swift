import Foundation

nonisolated enum ScheduledScanTargetResolver {
    static func resolve(
        preferredPath: String,
        availableTargets: [ScanTarget]
    ) -> ScanTarget? {
        let volumes = availableTargets.filter { $0.kind == .volume }
        let normalized = URL(filePath: preferredPath).standardizedFileURL.path
        return volumes.first {
            $0.url.standardizedFileURL.path == normalized
        } ?? volumes.first {
            $0.url.standardizedFileURL.path == "/"
        } ?? volumes.first
    }
}
