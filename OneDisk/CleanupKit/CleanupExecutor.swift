import Darwin
import Foundation

nonisolated struct CleanupExecutorDependencies: Sendable {
    var processProbe: @Sendable ([String]) -> Bool
    var identityProvider: @Sendable (URL) -> FileIdentity?
    var modificationDateProvider: @Sendable (URL) -> Date?
    var moveToTrash: @Sendable (URL) throws -> Void

    static let live = CleanupExecutorDependencies(
        processProbe: { SystemIntegration.isAnyProcessRunning(matching: $0) },
        identityProvider: { CleanupExecutor.currentIdentity(for: $0) },
        modificationDateProvider: { CleanupExecutor.currentModificationDate(for: $0) },
        moveToTrash: { url in
            var resultingItemURL: NSURL?
            try FileManager.default.trashItem(at: url, resultingItemURL: &resultingItemURL)
        }
    )
}

/// Executes an immutable cleanup plan using identity revalidation and the
/// native per-volume Trash. It never permanently deletes an item.
actor CleanupExecutor {
    private let dependencies: CleanupExecutorDependencies
    private let safetyGuard: CleanupSafetyGuard

    init(
        dependencies: CleanupExecutorDependencies = .live,
        safetyGuard: CleanupSafetyGuard = CleanupSafetyGuard()
    ) {
        self.dependencies = dependencies
        self.safetyGuard = safetyGuard
    }

    func execute(
        candidates: [CleanupCandidate],
        now: Date = .now
    ) async -> [CleanupExecutionItem] {
        do {
            try safetyGuard.validateCandidates(candidates.map(\.url))
        } catch {
            return candidates.map {
                CleanupExecutionItem(candidate: $0, status: .failed(error.localizedDescription))
            }
        }

        var results: [CleanupExecutionItem] = []
        results.reserveCapacity(candidates.count)
        for candidate in candidates {
            if Task.isCancelled {
                results.append(
                    CleanupExecutionItem(
                        candidate: candidate,
                        status: .skipped(String(localized: "Cleanup was cancelled."))
                    )
                )
                continue
            }

            do {
                try validate(candidate: candidate, now: now)
                try dependencies.moveToTrash(candidate.url)
                results.append(CleanupExecutionItem(candidate: candidate, status: .movedToTrash))
            } catch {
                results.append(
                    CleanupExecutionItem(
                        candidate: candidate,
                        status: .failed(error.localizedDescription)
                    )
                )
            }
        }
        return results
    }

    private func validate(candidate: CleanupCandidate, now: Date) throws {
        guard candidate.risk != .protected else {
            throw CleanupExecutionError.protectedCandidate(candidate.url.path)
        }
        try safetyGuard.validatePath(candidate.url)
        try SystemIntegration.validateCanMoveToTrash(candidate.url)

        let candidatePath = candidate.url.standardizedFileURL.path
        let rootPath = candidate.ruleRootURL.standardizedFileURL.path
        switch candidate.ruleScope {
        case .exact:
            guard candidatePath == rootPath else {
                throw CleanupExecutionError.outsideDeclaredRule(candidatePath)
            }
        case .children:
            guard candidate.url.deletingLastPathComponent().standardizedFileURL.path == rootPath else {
                throw CleanupExecutionError.outsideDeclaredRule(candidatePath)
            }
        }

        guard !dependencies.processProbe(candidate.blockedProcessNames) else {
            throw CleanupExecutionError.relatedProcessRunning(
                candidate.blockedProcessNames.joined(separator: ", ")
            )
        }
        guard dependencies.identityProvider(candidate.url) == candidate.fileIdentity else {
            throw CleanupExecutionError.itemChanged(candidatePath)
        }

        if let minimumAgeDays = candidate.minimumAgeDays {
            guard let modificationDate = dependencies.modificationDateProvider(candidate.url) else {
                throw CleanupExecutionError.itemChanged(candidatePath)
            }
            let threshold = Calendar.current.date(
                byAdding: .day,
                value: -minimumAgeDays,
                to: now
            ) ?? now
            guard modificationDate < threshold else {
                throw CleanupExecutionError.itemChanged(candidatePath)
            }
        }
    }

    fileprivate nonisolated static func currentIdentity(for url: URL) -> FileIdentity? {
        var value = stat()
        let result = url.withUnsafeFileSystemRepresentation { path in
            guard let path else { return -1 }
            return Int(lstat(path, &value))
        }
        guard result == 0 else { return nil }
        return FileIdentity(device: UInt64(value.st_dev), inode: UInt64(value.st_ino))
    }

    fileprivate nonisolated static func currentModificationDate(for url: URL) -> Date? {
        var value = stat()
        let result = url.withUnsafeFileSystemRepresentation { path in
            guard let path else { return -1 }
            return Int(lstat(path, &value))
        }
        guard result == 0 else { return nil }
        let seconds = TimeInterval(value.st_mtimespec.tv_sec)
        let nanoseconds = TimeInterval(value.st_mtimespec.tv_nsec) / 1_000_000_000
        return Date(timeIntervalSince1970: seconds + nanoseconds)
    }
}

nonisolated enum CleanupExecutionError: LocalizedError, Equatable, Sendable {
    case protectedCandidate(String)
    case outsideDeclaredRule(String)
    case relatedProcessRunning(String)
    case itemChanged(String)

    var errorDescription: String? {
        switch self {
        case .protectedCandidate(let path):
            return String(localized: "The protected item at \(path) cannot be cleaned.")
        case .outsideDeclaredRule(let path):
            return String(localized: "The item at \(path) is outside its declared cleanup rule.")
        case .relatedProcessRunning(let names):
            return String(localized: "Close \(names) and scan again before cleaning.")
        case .itemChanged(let path):
            return String(localized: "The item at \(path) changed after the scan. Scan again before cleaning.")
        }
    }
}
