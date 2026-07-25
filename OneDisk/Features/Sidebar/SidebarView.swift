import SwiftUI

struct SidebarActions {
    let selectTargetAfterViewUpdate: (String?) -> Void
    let revealInFinder: (ScanTarget) -> Void
    let removeRecentTarget: (ScanTarget) -> Void
    let reviewDiscardPile: () -> Void
    let addDroppedNodesToDiscardPile: ([FileNodeRecord.ID], UUID) -> Bool
}

struct SidebarView: View {
    @EnvironmentObject private var appModel: AppModel
    @ObservedObject var model: SidebarModel
    @ObservedObject var scanState: ScanCoordinator
    @FocusState.Binding var focusedWorkspaceTarget: WorkspaceFocusTarget?
    let discardPileSummary: DiscardPileSummary
    let discardPileDragIsActive: Bool
    let actions: SidebarActions

    @State private var discardPileDropIsTargeted = false

    var body: some View {
        VStack(spacing: 0) {
            List(selection: $appModel.workspaceMode) {
                Section("OneDisk") {
                    ForEach(WorkspaceMode.allCases) { mode in
                        Label(mode.title, systemImage: mode.systemImageName)
                            .tag(mode)
                    }
                }

                if !volumeRows.isEmpty {
                    Section("Disks") {
                        ForEach(volumeRows) { row in
                            let isActive = model.activeTargetID == row.id
                            SidebarTargetButton(
                                target: row.target,
                                subtitle: row.subtitle,
                                isActive: isActive,
                                scanProgress: activeScanProgress(isActive: isActive),
                                select: {
                                    appModel.workspaceMode = .storage
                                    actions.selectTargetAfterViewUpdate(row.id)
                                },
                                revealInFinder: { actions.revealInFinder(row.target) }
                            )
                        }
                    }
                }

                if !model.recentScanTargetRows.isEmpty {
                    Section("Recent Scans") {
                        ForEach(model.recentScanTargetRows) { row in
                            let isActive = model.activeTargetID == row.id
                            SidebarTargetButton(
                                target: row.target,
                                subtitle: row.subtitle,
                                isActive: isActive,
                                scanProgress: activeScanProgress(isActive: isActive),
                                select: {
                                    appModel.workspaceMode = .storage
                                    actions.selectTargetAfterViewUpdate(row.id)
                                },
                                revealInFinder: { actions.revealInFinder(row.target) },
                                removeFromRecentScans: { actions.removeRecentTarget(row.target) }
                            )
                        }
                    }
                }
            }
            .listStyle(.sidebar)

            if scanState.snapshot != nil {
                Divider()

                DiscardPileSidebarButton(
                    summary: discardPileSummary,
                    isDropHintActive: discardPileDragIsActive,
                    isDropTargeted: $discardPileDropIsTargeted,
                    addDroppedPayloads: addDroppedPayloadsToDiscardPile
                ) {
                    actions.reviewDiscardPile()
                }
            }
        }
        .navigationTitle("OneDisk")
        .focused($focusedWorkspaceTarget, equals: .sidebar)
    }

    private var volumeRows: [SidebarTargetDisplay] {
        model.smartTargetRows.filter { $0.target.kind == .volume }
    }

    private func activeScanProgress(isActive: Bool) -> ScanProgressState? {
        guard isActive, scanState.isScanOperationInProgress else { return nil }
        return scanState.progress
    }

    private func addDroppedPayloadsToDiscardPile(_ payloads: [DiscardPileDragPayload]) -> Bool {
        let snapshotIDs = Set(payloads.map(\.snapshotID))
        guard payloads.isEmpty == false,
              snapshotIDs.count == 1,
              let snapshotID = snapshotIDs.first else { return false }
        return actions.addDroppedNodesToDiscardPile(
            payloads.flatMap(\.nodeIDs),
            snapshotID
        )
    }
}

private struct DiscardPileSidebarButton: View {
    let summary: DiscardPileSummary
    let isDropHintActive: Bool
    @Binding var isDropTargeted: Bool
    let addDroppedPayloads: ([DiscardPileDragPayload]) -> Bool
    let action: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                ZStack {
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .fill(iconBackgroundColor)
                    Image(systemName: iconSystemName)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(iconForegroundColor)
                }
                .frame(width: 30, height: 30)

                VStack(alignment: .leading, spacing: 2) {
                    Text("Discard Pile")
                        .font(.subheadline.weight(.semibold))
                    subtitleText
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                if isDropHintActive || isDropTargeted {
                    Image(systemName: isDropTargeted ? "plus.circle.fill" : "arrow.down.circle")
                        .font(.title3)
                        .foregroundStyle(Color.accentColor)
                        .accessibilityHidden(true)
                        .transition(.opacity.combined(with: .scale(scale: 0.86)))
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity)
            .background {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(dropBackgroundColor)
            }
            .overlay {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .strokeBorder(dropBorderColor, style: dropBorderStyle)
            }
            .contentShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        }
        .buttonStyle(.plain)
        .shadow(
            color: isDropTargeted ? Color.accentColor.opacity(0.22) : Color.clear,
            radius: isDropTargeted ? 8 : 0,
            x: 0,
            y: 2
        )
        .padding(.horizontal, 8)
        .padding(.vertical, 6)
        .dropDestination(for: DiscardPileDragPayload.self) { payloads, _ in
            addDroppedPayloads(payloads)
        } isTargeted: { isTargeted in
            isDropTargeted = isTargeted
        }
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.16), value: isDropHintActive)
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.16), value: isDropTargeted)
        .accessibilityLabel("Discard Pile")
        .accessibilityValue(subtitle)
        .help("Review Discard Pile")
    }

    private var iconSystemName: String {
        isDropTargeted ? "tray.and.arrow.down.fill" : "checklist"
    }

    private var iconForegroundColor: Color {
        if isDropHintActive || isDropTargeted || !summary.isEmpty {
            return .accentColor
        }

        return .secondary
    }

    private var iconBackgroundColor: Color {
        if isDropTargeted {
            return Color.accentColor.opacity(0.2)
        }

        if isDropHintActive {
            return Color.accentColor.opacity(0.11)
        }

        return .clear
    }

    private var dropBackgroundColor: Color {
        if isDropTargeted {
            return Color.accentColor.opacity(0.18)
        }

        if isDropHintActive {
            return Color.accentColor.opacity(0.07)
        }

        return .clear
    }

    private var dropBorderColor: Color {
        if isDropTargeted {
            return Color.accentColor.opacity(0.72)
        }

        if isDropHintActive {
            return Color.accentColor.opacity(0.42)
        }

        return .clear
    }

    private var dropBorderStyle: StrokeStyle {
        StrokeStyle(
            lineWidth: isDropTargeted ? 1.5 : 1,
            lineCap: .round,
            dash: isDropTargeted ? [] : [5, 4]
        )
    }

    private var subtitleText: some View {
        Text(subtitle)
            .font(.caption)
            .foregroundStyle(subtitleForegroundColor)
            .lineLimit(1)
            .overlay {
                if shouldShimmerSubtitle {
                    ShimmeringTextHighlight(
                        text: subtitle,
                        font: .caption
                    )
                }
            }
    }

    private var subtitleForegroundColor: Color {
        if isDropTargeted {
            return .primary
        }

        if isDropHintActive {
            return .accentColor
        }

        return .secondary
    }

    private var shouldShimmerSubtitle: Bool {
        isDropHintActive && !isDropTargeted && !reduceMotion
    }

    private var subtitle: String {
        if isDropTargeted {
            return String(localized: "Release to add", comment: "Drop target hint shown while files are dragged over the Discard Pile.")
        }

        if isDropHintActive {
            return String(localized: "Drop here to add", comment: "Drop target hint shown while a file drag is active.")
        }

        guard !summary.isEmpty else {
            return String(localized: "No items marked", comment: "Discard Pile subtitle when it is empty.")
        }

        let size = OneDiskFormatters.size(summary.totalAllocatedSize)
        return String(localized: "\(summary.itemCount) items • \(size)", comment: "Discard Pile subtitle showing the marked item count and total allocated size. The item count controls pluralization.")
    }
}

private struct SidebarTargetButton: View {
    let target: ScanTarget
    let subtitle: String
    let isActive: Bool
    let scanProgress: ScanProgressState?
    let select: () -> Void
    let revealInFinder: () -> Void
    let removeFromRecentScans: (() -> Void)?

    init(
        target: ScanTarget,
        subtitle: String,
        isActive: Bool,
        scanProgress: ScanProgressState? = nil,
        select: @escaping () -> Void,
        revealInFinder: @escaping () -> Void,
        removeFromRecentScans: (() -> Void)? = nil
    ) {
        self.target = target
        self.subtitle = subtitle
        self.isActive = isActive
        self.scanProgress = scanProgress
        self.select = select
        self.revealInFinder = revealInFinder
        self.removeFromRecentScans = removeFromRecentScans
    }

    var body: some View {
        Button(action: select) {
            Label {
                HStack(spacing: 8) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(target.sidebarTitle)
                        Text(subtitle)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }

                    Spacer(minLength: 0)

                    if let scanProgress {
                        SidebarScanProgressIndicator(progress: scanProgress)
                    } else if isActive {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundStyle(Color.accentColor)
                            .accessibilityLabel("Current scan")
                    }
                }
            } icon: {
                Image(systemName: target.sidebarSymbolName)
                    .foregroundStyle(target.kind == .volume ? Color.accentColor : Color.secondary)
            }
        }
        .buttonStyle(.plain)
        .contentShape(.rect)
        .contextMenu {
            Button("Reveal in Finder", systemImage: OneDiskSystemImages.revealInFinder) {
                revealInFinder()
            }

            if let removeFromRecentScans {
                Button("Remove from Recent Scans", systemImage: "minus.circle", role: .destructive) {
                    removeFromRecentScans()
                }
            }
        }
        .help(target.url.path)
    }
}

private struct SidebarScanProgressIndicator: View {
    @ObservedObject var progress: ScanProgressState

    var body: some View {
        if progress.executionMode == .preparingIncremental {
            ProgressView()
                .controlSize(.mini)
                .accessibilityLabel("Preparing scan")
        } else {
            let percentage = progress.metrics.progressPercentage
            HStack(spacing: 5) {
                ProgressView(value: progress.metrics.progressFraction, total: 1)
                    .controlSize(.mini)
                    .frame(width: 34)
                Text(verbatim: "\(percentage)%")
                    .font(.caption2.monospacedDigit().weight(.semibold))
                    .foregroundStyle(.secondary)
                    .contentTransition(.numericText())
            }
            .accessibilityElement(children: .combine)
            .accessibilityLabel("Scan progress")
            .accessibilityValue(
                Text(
                    Double(percentage) / 100,
                    format: .percent.precision(.fractionLength(0))
                )
            )
        }
    }
}
