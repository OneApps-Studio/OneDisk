import Combine
import Foundation

@MainActor
final class CleanupCoordinator: ObservableObject {
    enum Phase: Equatable {
        case idle
        case scanning
        case ready
        case cleaning
        case completed
    }

    @Published private(set) var phase: Phase = .idle
    @Published private(set) var report: CleanupScanReport?
    @Published private(set) var receipt: CleanupExecutionReceipt?
    @Published private(set) var errorMessage: String?
    @Published private(set) var blockedCandidateIDs = Set<CleanupCandidate.ID>()
    @Published private(set) var scanProgress: CleanupScanProgress?
    @Published var selectedCandidateIDs = Set<CleanupCandidate.ID>()

    private let scanner: CleanupScanner
    private let executor: CleanupExecutor
    private let systemActions: AppSystemActions
    private var operationTask: Task<Void, Never>?

    init(
        scanner: CleanupScanner = CleanupScanner(),
        executor: CleanupExecutor = CleanupExecutor(),
        systemActions: AppSystemActions
    ) {
        self.scanner = scanner
        self.executor = executor
        self.systemActions = systemActions
    }

    var selectedCandidates: [CleanupCandidate] {
        guard let report else { return [] }
        return report.candidates.filter { selectedCandidateIDs.contains($0.id) }
    }

    var selectedEstimatedSize: Int64 {
        selectedCandidates.reduce(into: Int64(0)) { result, candidate in
            result += candidate.allocatedSize
        }
    }

    func currentMarkdownReport(redactHomePath: Bool = false) -> String? {
        guard let report else { return nil }
        return CleanupReportService.markdown(
            report: report,
            selectedCandidateIDs: selectedCandidateIDs,
            blockedCandidateIDs: blockedCandidateIDs,
            receipt: receipt,
            redactHomePath: redactHomePath
        )
    }

    func startIfNeeded() {
        guard phase == .idle else { return }
        scan()
    }

    func scan() {
        operationTask?.cancel()
        phase = .scanning
        scanProgress = nil
        errorMessage = nil
        operationTask = Task { [weak self] in
            guard let self else { return }
            do {
                let report = try await scanner.scan { [weak self] progress in
                    await self?.publishScanProgress(progress)
                }
                guard !Task.isCancelled else { return }
                self.report = report
                self.applyDefaultSelection(for: report)
                self.phase = .ready
                self.scanProgress = nil
                self.operationTask = nil
            } catch is CancellationError {
                self.phase = self.report == nil ? .idle : .ready
                self.scanProgress = nil
                self.operationTask = nil
            } catch {
                self.errorMessage = error.localizedDescription
                self.phase = self.report == nil ? .idle : .ready
                self.scanProgress = nil
                self.operationTask = nil
            }
        }
    }

    func cleanSelected() {
        let candidates = selectedCandidates
        guard !candidates.isEmpty else { return }

        operationTask?.cancel()
        phase = .cleaning
        errorMessage = nil
        receipt = nil
        operationTask = Task { [weak self] in
            guard let self else { return }
            let startedAt = Date.now
            let before = await self.availableCapacity()
            let items = await executor.execute(candidates: candidates)
            guard !Task.isCancelled else { return }
            let after = await self.availableCapacity()
            let receipt = CleanupExecutionReceipt(
                startedAt: startedAt,
                finishedAt: .now,
                items: items,
                availableCapacityBefore: before,
                availableCapacityAfter: after
            )

            do {
                let refreshedReport = try await scanner.scan()
                guard !Task.isCancelled else { return }
                self.report = refreshedReport
                self.applyDefaultSelection(for: refreshedReport)
            } catch {
                self.errorMessage = String(
                    localized: "Cleanup finished, but the verification scan failed: \(error.localizedDescription)"
                )
            }
            self.receipt = receipt
            self.phase = .completed
            self.operationTask = nil
        }
    }

    func cancel() {
        operationTask?.cancel()
        operationTask = nil
        phase = report == nil ? .idle : .ready
        scanProgress = nil
    }

    func setSelected(_ isSelected: Bool, candidateID: CleanupCandidate.ID) {
        guard !blockedCandidateIDs.contains(candidateID) else { return }
        if isSelected {
            selectedCandidateIDs.insert(candidateID)
        } else {
            selectedCandidateIDs.remove(candidateID)
        }
    }

    func reveal(_ candidate: CleanupCandidate) {
        systemActions.reveal(candidate.url)
    }

    func copyPath(_ candidate: CleanupCandidate) {
        do {
            try systemActions.copyPath(candidate.url)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func openTrash() {
        do {
            try systemActions.open(
                FileManager.default.homeDirectoryForCurrentUser.appending(path: ".Trash")
            )
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func dismissError() {
        errorMessage = nil
    }

    func shutdown() {
        operationTask?.cancel()
        operationTask = nil
    }

    private func availableCapacity() async -> Int64? {
        let homeDirectory = FileManager.default.homeDirectoryForCurrentUser
        if let provider = systemActions.asyncVolumeAvailableCapacityForImportantUsage {
            return await provider(homeDirectory)
        }
        return systemActions.volumeAvailableCapacityForImportantUsage(homeDirectory)
    }

    private func applyDefaultSelection(for report: CleanupScanReport) {
        blockedCandidateIDs = Set(
            report.candidates
                .filter {
                    !$0.blockedProcessNames.isEmpty
                        && systemActions.isAnyProcessRunning($0.blockedProcessNames)
                }
                .map(\.id)
        )
        selectedCandidateIDs = Set(
            report.candidates
                .filter {
                    $0.isSelectedByDefault
                        && !blockedCandidateIDs.contains($0.id)
                }
                .map(\.id)
        )
    }

    private func publishScanProgress(_ progress: CleanupScanProgress) {
        guard phase == .scanning else { return }
        scanProgress = progress
    }
}
