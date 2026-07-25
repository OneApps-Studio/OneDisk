import Combine
import Foundation
import SwiftUI

struct EmptyWorkspaceState: View {
    let startupDiskTarget: ScanTarget?
    let actions: WorkspaceActions

    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "internaldrive.fill")
                .font(.system(size: 44))
                .foregroundStyle(Color.accentColor)

            VStack(spacing: 8) {
                Text("Choose a Folder or Disk")
                    .font(.title2.weight(.semibold))

                Text("Start from the sidebar, drop a folder into the window, or choose a location manually.")
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: 420)
            }

            HStack(spacing: 12) {
                Button("Choose Folder…") {
                    actions.chooseFolder()
                }
                .buttonStyle(.borderedProminent)

                if let startupDiskTarget {
                    Button("Scan \(startupDiskTarget.sidebarTitle)") {
                        actions.startScan(startupDiskTarget)
                    }
                    .buttonStyle(.bordered)
                }
            }
        }
        .padding(40)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

struct ScanningWorkspaceState: View {
    @ObservedObject var progress: ScanProgressState

    let selectedTarget: ScanTarget?
    let actions: WorkspaceActions

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 14) {
                Image(systemName: "internaldrive.fill")
                    .font(.system(size: 25, weight: .semibold))
                    .foregroundStyle(Color.accentColor)
                    .frame(width: 48, height: 48)
                    .background(
                        Color.accentColor.opacity(0.11),
                        in: RoundedRectangle(cornerRadius: 12, style: .continuous)
                    )
                    .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: 3) {
                    Text("Storage Analysis")
                        .font(.title2.weight(.semibold))
                    Text("Building an accurate map of files and folders.")
                        .foregroundStyle(.secondary)
                }

                Spacer()
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 18)

            Divider()

            ScrollView {
                ScanActivityCard(
                    progress: progress,
                    selectedTarget: selectedTarget,
                    stopScan: actions.stopScan
                )
                .padding(24)
                .frame(maxWidth: 860)
                .frame(maxWidth: .infinity, alignment: .top)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }
}

struct ScanActivityCard: View {
    @ObservedObject var progress: ScanProgressState
    @StateObject private var throttledItemCounts = ThrottledScanItemCounts()
    @State private var isFallbackExplanationPresented = false

    let selectedTarget: ScanTarget?
    let stopScan: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .center, spacing: 12) {
                Image(systemName: "waveform.path.ecg")
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(Color.accentColor)
                    .frame(width: 36, height: 36)
                    .background(
                        Color.accentColor.opacity(0.1),
                        in: RoundedRectangle(cornerRadius: 9, style: .continuous)
                    )
                    .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Text(scanTitle)
                            .font(.headline)

                        if let fallbackCategory {
                            Button {
                                isFallbackExplanationPresented.toggle()
                            } label: {
                                Image(systemName: "info.circle")
                                    .foregroundStyle(.secondary)
                            }
                            .buttonStyle(.plain)
                            .help("Why OneDisk is performing a complete scan")
                            .accessibilityLabel("Why OneDisk is performing a complete scan")
                            .popover(isPresented: $isFallbackExplanationPresented, arrowEdge: .bottom) {
                                VStack(alignment: .leading, spacing: 8) {
                                    Text("Why a complete scan?")
                                        .font(.headline)
                                    Text(fallbackCategory.userFacingCause)
                                    Text("OneDisk is scanning the entire location to ensure accurate results.")
                                        .foregroundStyle(.secondary)
                                }
                                .font(.callout)
                                .padding(16)
                                .frame(width: 310, alignment: .leading)
                            }
                        }
                    }

                    Text(scanStageDescription)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer(minLength: 12)

                if !isPreparingIncremental {
                    let percentage = progress.metrics.progressPercentage
                    Text(
                        Double(percentage) / 100,
                        format: .percent.precision(.fractionLength(0))
                    )
                    .font(.title3.monospacedDigit().weight(.semibold))
                    .contentTransition(.numericText())
                    .accessibilityLabel("Scan progress")
                    .accessibilityValue(
                        Text(
                            Double(percentage) / 100,
                            format: .percent.precision(.fractionLength(0))
                        )
                    )
                }

                Button("Stop Scan", systemImage: "stop.fill") {
                    stopScan()
                }
                .buttonStyle(.bordered)
            }

            if isPreparingIncremental {
                ProgressView()
                    .controlSize(.small)
                    .frame(maxWidth: .infinity)
            } else {
                ProgressView(value: progress.metrics.progressFraction, total: 1)
                    .tint(Color.accentColor)
            }

            if !isPreparingIncremental {
                HStack(alignment: .firstTextBaseline, spacing: 12) {
                    ScanCurrentPathText(
                        path: progress.metrics.currentPath,
                        isFinalizing: progress.metrics.isFinalizing
                    )
                    .frame(maxWidth: .infinity, alignment: .leading)

                    Text(
                        String(
                            localized: "\(throttledItemCounts.counts.filesVisited) files • \(throttledItemCounts.counts.directoriesVisited) folders",
                            comment: "Scan progress detail showing visited file and folder counts."
                        )
                    )
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
                    .fixedSize()
                }
            }
        }
        .padding(16)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(Color.accentColor.opacity(0.18))
        }
        .onAppear {
            throttledItemCounts.bind(to: progress)
        }
        .onDisappear {
            throttledItemCounts.cancel()
        }
        .onChange(of: progress.executionMode) { _, mode in
            if case .some(.fullFallback) = mode {
                throttledItemCounts.bind(to: progress)
            }
        }
    }

    private var scanTitle: String {
        let targetName = selectedTarget?.displayName ?? String(localized: "Location")
        switch progress.executionMode {
        case .some(.preparingIncremental):
            return String(
                localized: "Checking for changes in \(targetName)",
                comment: "Progress title while OneDisk prepares an incremental rescan."
            )
        case .some(.incremental), .some(.incrementalNoChanges):
            return String(
                localized: "Rescanning changes in \(targetName)",
                comment: "Progress title for an incremental rescan of a location."
            )
        case .some(.fullFallback):
            return String(
                localized: "Scanning all of \(targetName)",
                comment: "Progress title when an incremental rescan safely falls back to scanning the entire location."
            )
        case .some(.full), .none:
            return String(
                localized: "Scanning \(targetName)",
                comment: "Progress title showing the current scan target."
            )
        }
    }

    private var scanStageDescription: String {
        if isPreparingIncremental {
            return String(localized: "Preparing an incremental scan…")
        }
        if progress.metrics.isFinalizing {
            return String(localized: "Finishing the scan and assembling results.")
        }
        return String(localized: "You can continue using OneDisk while this scan runs.")
    }

    private var isPreparingIncremental: Bool {
        progress.executionMode == .preparingIncremental
    }

    private var fallbackCategory: ScanFallbackCategory? {
        if case .some(.fullFallback(let reason)) = progress.executionMode {
            return reason.presentationCategory
        }
        return nil
    }
}

struct ScanCompletionNoticeBanner: View {
    let notice: ScanCompletionNotice
    let dismiss: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: iconName)
                .foregroundStyle(iconColor)

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline.weight(.semibold))

                if let detail {
                    Text(detail)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Button(action: dismiss) {
                Label("Dismiss", systemImage: "xmark.circle.fill")
            }
            .labelStyle(.iconOnly)
            .buttonStyle(.borderless)
            .help("Dismiss")
        }
        .topBannerSurface()
    }

    private var title: String {
        switch notice {
        case .incrementalUpdated:
            return String(localized: "Scan updated from recent changes")
        case .noChanges:
            return String(localized: "No changes since the previous scan")
        case .fullFallback:
            return String(localized: "Complete rescan finished")
        case .folderUpdated(let name):
            return String(
                localized: "\(name) updated",
                comment: "Confirmation shown after one folder was refreshed inside an existing scan."
            )
        }
    }

    private var detail: String? {
        guard case .fullFallback(let reason) = notice else { return nil }
        let result = String(
            localized: "OneDisk scanned the entire location.",
            comment: "Result shown after an incremental rescan safely completed as a full scan."
        )
        return "\(reason.presentationCategory.userFacingCause) \(result)"
    }

    private var iconName: String {
        if case .fullFallback = notice {
            return "info.circle.fill"
        }
        return "checkmark.circle.fill"
    }

    private var iconColor: Color {
        if case .fullFallback = notice {
            return .orange
        }
        return .green
    }
}

struct FolderRescanProgressBanner: View {
    let state: FolderRescanState
    @ObservedObject var progress: ScanProgressState
    let cancel: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            ProgressView(value: progress.metrics.progressFraction, total: 1)
                .frame(width: 96)

            VStack(alignment: .leading, spacing: 2) {
                Text(
                    "Rescanning \(state.nodeName)",
                    comment: "Progress banner title while refreshing one folder inside an existing scan."
                )
                .font(.subheadline.weight(.semibold))

                Text(progressDetail)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Button(action: cancel) {
                Label("Cancel", systemImage: "xmark.circle.fill")
            }
            .labelStyle(.iconOnly)
            .buttonStyle(.borderless)
            .help("Cancel")
        }
        .topBannerSurface()
    }

    private var progressDetail: String {
        if let currentName = progress.metrics.currentItemName {
            return currentName
        }
        return String(
            localized: "Preparing folder scan",
            comment: "Progress detail before a focused folder rescan reports its current item."
        )
    }
}

extension ScanFallbackCategory {
    var userFacingCause: String {
        switch self {
        case .settingsChanged:
            return String(localized: "Scan settings changed.")
        case .historyUnavailable:
            return String(localized: "Recent file history isn’t available.")
        case .tooManyChanges:
            return String(localized: "Too much changed for a quick rescan.")
        case .locationChanged:
            return String(localized: "The scan location changed while OneDisk was checking it.")
        case .volumeAccounting:
            return String(localized: "Disk rescans need a complete scan to keep storage totals accurate.")
        case .previousScanUnavailable:
            return String(localized: "The previous scan can’t be safely reused.")
        case .incrementalUpdateFailed:
            return String(localized: "OneDisk couldn’t safely apply the recent changes.")
        }
    }
}

private struct ScanItemCounts: Equatable {
    var filesVisited = 0
    var directoriesVisited = 0

    init() {}

    init(metrics: ScanMetrics) {
        filesVisited = metrics.filesVisited
        directoriesVisited = metrics.directoriesVisited
    }
}

private struct ScanCurrentPathText: View {
    private static let finalizingSummary = String(localized: "Summarizing results…", comment: "Progress text shown while a scan is finalizing.")

    let path: String
    let isFinalizing: Bool

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Text(path)
            .foregroundStyle(.secondary)
            .multilineTextAlignment(.leading)
            .lineLimit(1)
            .truncationMode(.middle)
            .frame(maxWidth: 540, alignment: .leading)
            .overlay {
                if shouldShimmer {
                    ShimmeringTextHighlight(
                        text: path,
                        lineLimit: 1,
                        reservesSpace: false,
                        multilineTextAlignment: .leading,
                        truncationMode: .middle,
                        frameAlignment: .leading
                    )
                }
            }
    }

    private var shouldShimmer: Bool {
        isFinalizing && path == Self.finalizingSummary && !reduceMotion
    }
}

@MainActor
private final class ThrottledScanItemCounts: ObservableObject {
    @Published private(set) var counts = ScanItemCounts()

    private let updateInterval: RunLoop.SchedulerTimeType.Stride = .milliseconds(325)
    private var cancellable: AnyCancellable?

    func bind(to progress: ScanProgressState) {
        cancel()
        counts = ScanItemCounts(metrics: progress.metrics)

        cancellable = progress.$metrics
            .map(ScanItemCounts.init(metrics:))
            .removeDuplicates()
            .throttle(for: updateInterval, scheduler: RunLoop.main, latest: true)
            .sink { [weak self] counts in
                self?.counts = counts
            }
    }

    func cancel() {
        cancellable?.cancel()
        cancellable = nil
    }
}
