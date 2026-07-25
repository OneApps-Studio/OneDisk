import Combine
import Foundation

struct DiskStatusSnapshot: Sendable {
    let available: Int64?
    let total: Int64?

    static let unknown = DiskStatusSnapshot(available: nil, total: nil)
}

@MainActor
final class DiskStatusModel: ObservableObject {
    @Published private(set) var snapshot = DiskStatusSnapshot.unknown
    private var refreshTask: Task<Void, Never>?

    func menuBarText(style: MenuBarDisplayStyle) -> String? {
        style.text(available: snapshot.available, total: snapshot.total)
    }

    var detail: String {
        guard let available = snapshot.available, let total = snapshot.total else {
            return String(localized: "Disk space unavailable")
        }
        return String(
            localized: "\(OneDiskFormatters.size(available)) free of \(OneDiskFormatters.size(total))",
            comment: "Menu bar disk capacity summary."
        )
    }

    func start() {
        guard refreshTask == nil else { return }
        refreshTask = Task { [weak self] in
            while !Task.isCancelled {
                await self?.refresh()
                try? await Task.sleep(for: .seconds(60))
            }
        }
    }

    func stop() {
        refreshTask?.cancel()
        refreshTask = nil
    }

    func refresh() async {
        snapshot = await Task.detached(priority: .utility) {
            let root = URL(filePath: "/", directoryHint: .isDirectory)
            let values = try? root.resourceValues(forKeys: [
                .volumeAvailableCapacityForImportantUsageKey,
                .volumeAvailableCapacityKey,
                .volumeTotalCapacityKey,
            ])
            return DiskStatusSnapshot(
                available: values?.volumeAvailableCapacityForImportantUsage
                    ?? values?.volumeAvailableCapacity.map(Int64.init),
                total: values?.volumeTotalCapacity.map(Int64.init)
            )
        }.value
    }
}
