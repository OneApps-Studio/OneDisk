import Foundation

@MainActor
enum ScheduledScanController {
    static let enabledKey = "scheduledScanEnabled"
    static let intervalHoursKey = "scheduledScanIntervalHours"
    static let targetPathKey = "scheduledScanTargetPath"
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
        let storedLastStartedAt = defaults.object(forKey: lastStartedAtKey)
        let lastStartedAt = (storedLastStartedAt as? Date) ?? {
            guard let timestamp = storedLastStartedAt as? Double, timestamp > 0 else {
                return nil
            }
            return Date(timeIntervalSince1970: timestamp)
        }()
        let interval = TimeInterval(max(intervalHours, 1) * 3_600)
        guard lastStartedAt.map({ Date().timeIntervalSince($0) >= interval }) ?? true else {
            return
        }

        let preferredPath = defaults.string(forKey: targetPathKey) ?? "/"
        guard let target = ScheduledScanTargetResolver.resolve(
            preferredPath: preferredPath,
            availableTargets: appModel.availableTargets
        ) else {
            return
        }

        defaults.set(Date().timeIntervalSince1970, forKey: lastStartedAtKey)
        if appModel.scanState.snapshot?.target.id == target.id {
            appModel.rescanEntireScan()
        } else {
            appModel.startScan(target)
        }
    }
}
