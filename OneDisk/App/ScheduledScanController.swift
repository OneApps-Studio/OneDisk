import Foundation

@MainActor
enum ScheduledScanController {
    static let enabledKey = "scheduledScanEnabled"
    static let intervalHoursKey = "scheduledScanIntervalHours"
    static let lastStartedAtKey = "scheduledScanLastStartedAt"

    static func run(
        appModel: AppModel,
        enabled: Bool,
        intervalHours: Int
    ) async {
        guard enabled else { return }
        let safeInterval = max(intervalHours, 1)

        while !Task.isCancelled {
            startIfDue(appModel: appModel, intervalHours: safeInterval)
            try? await Task.sleep(for: .seconds(300))
        }
    }

    static func startIfDue(appModel: AppModel, intervalHours: Int) {
        guard !appModel.scanState.isScanOperationInProgress else { return }
        let defaults = UserDefaults.standard
        let lastStartedAt = defaults.object(forKey: lastStartedAtKey) as? Date
        let interval = TimeInterval(max(intervalHours, 1) * 3_600)
        guard lastStartedAt.map({ Date().timeIntervalSince($0) >= interval }) ?? true else {
            return
        }

        defaults.set(Date(), forKey: lastStartedAtKey)
        if appModel.scanState.snapshot != nil {
            appModel.rescan()
        } else {
            let target = appModel.recentScanTargets.first
                ?? ScanTarget(
                    url: FileManager.default.homeDirectoryForCurrentUser,
                    kind: .folder
                )
            appModel.startScan(target)
        }
    }
}
