import Charts
import SwiftUI

struct GrowthOverviewWorkspaceView: View {
    @EnvironmentObject private var appModel: AppModel
    @AppStorage(ScheduledScanController.enabledKey) private var scheduledScanEnabled = false

    @ObservedObject var scanState: ScanCoordinator
    let records: [GrowthSnapshotRecord]
    let isLoading: Bool
    let historyError: String?
    let availableTargets: [ScanTarget]
    let startupDiskTarget: ScanTarget?
    let actions: WorkspaceActions

    @State private var selectedTargetPath: String?
    @State private var selectedAfterID: UUID?
    @State private var selectedBeforeID: UUID?
    @State private var comparison: GrowthRecordComparison?
    @State private var focusPath = "/"
    @State private var direction = GrowthDirectionValue.increase

    var body: some View {
        Group {
            if isLoading, records.isEmpty {
                ProgressView("Loading Growth History…")
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if histories.isEmpty {
                firstBaselineState
            } else if let history = selectedHistory {
                dashboard(history)
            }
        }
        .task(id: historySignature) {
            normalizeSelection()
        }
        .task(id: comparisonSignature) {
            await loadComparison()
        }
    }

    private func dashboard(_ history: GrowthTargetHistory) -> some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 16) {
                header(history)

                if scanState.isScanOperationInProgress {
                    activeScanBanner
                }

                if history.records.count < 2 {
                    baselineReadyCard(history)
                } else if let comparison {
                    GrowthTimelineCard(
                        history: history,
                        selectedAfterID: comparison.after.id,
                        selectAfter: selectAfter
                    )

                    summaryCards(comparison)

                    evidenceNote(comparison)

                    GrowthAttributionBrowser(
                        comparison: comparison,
                        targetName: history.targetName,
                        focusPath: $focusPath,
                        direction: $direction
                    )
                } else {
                    ProgressView("Comparing Snapshots…")
                        .frame(maxWidth: .infinity)
                        .padding(80)
                }
            }
            .padding(22)
            .frame(maxWidth: 1120)
            .frame(maxWidth: .infinity)
        }
        .background(Color(nsColor: .windowBackgroundColor))
    }

    private func header(_ history: GrowthTargetHistory) -> some View {
        HStack(alignment: .center, spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(Color.accentColor.opacity(0.12))
                Image(systemName: "chart.line.uptrend.xyaxis")
                    .font(.system(size: 27, weight: .semibold))
                    .foregroundStyle(Color.accentColor)
            }
            .frame(width: 56, height: 56)
            .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 3) {
                Text("What Changed?")
                    .font(.title2.weight(.semibold))
                Text("See where disk space changed between two completed scans.")
                    .foregroundStyle(.secondary)
            }

            Spacer()

            targetMenu(history)
            comparisonMenu(history)
            growthReportMenu

            Button("Scan Now", systemImage: "arrow.clockwise") {
                scan(history)
            }
            .buttonStyle(.borderedProminent)
            .disabled(scanState.isScanOperationInProgress || mountedTarget(for: history) == nil)
        }
    }

    private func targetMenu(_ history: GrowthTargetHistory) -> some View {
        Menu {
            ForEach(histories) { option in
                Button {
                    selectTarget(option)
                } label: {
                    if option.id == history.id {
                        Label(option.targetName, systemImage: "checkmark")
                    } else {
                        Text(option.targetName)
                    }
                }
            }
        } label: {
            Label(history.targetName, systemImage: "internaldrive")
        }
        .menuStyle(.borderlessButton)
        .fixedSize()
        .help("Switch Growth History")
    }

    private func comparisonMenu(_ history: GrowthTargetHistory) -> some View {
        Menu {
            if let after = selectedAfter(in: history) {
                Section("Compared with") {
                    ForEach(Array(history.records.filter { $0.scannedAt < after.scannedAt }.reversed())) { record in
                        Button {
                            selectedBeforeID = record.id
                            focusPath = history.targetPath
                        } label: {
                            if record.id == selectedBefore(in: history)?.id {
                                Label(record.scannedAt.formatted(date: .abbreviated, time: .shortened), systemImage: "checkmark")
                            } else {
                                Text(record.scannedAt.formatted(date: .abbreviated, time: .shortened))
                            }
                        }
                    }
                }
            }
        } label: {
            Label("Baseline", systemImage: "calendar")
        }
        .menuStyle(.borderlessButton)
        .fixedSize()
        .disabled(history.records.count < 2)
    }

    private var growthReportMenu: some View {
        Menu {
            Button("Copy Growth Report", systemImage: "doc.on.doc") {
                guard let comparison else { return }
                ReportActionController.copy(
                    GrowthReportService.markdown(comparison: comparison)
                )
            }
            Button("Export Growth Report…", systemImage: "square.and.arrow.up") {
                guard let comparison else { return }
                let report = GrowthReportService.markdown(comparison: comparison)
                Task { await ReportActionController.export(report, format: .markdown) }
            }
            Divider()
            Button("Copy and Open Codex", systemImage: "arrow.up.forward.app") {
                guard let comparison else { return }
                ReportActionController.openInCodex(
                    GrowthReportService.markdown(comparison: comparison)
                )
            }
        } label: {
            Label("Report", systemImage: "doc.text.magnifyingglass")
        }
        .menuStyle(.borderlessButton)
        .fixedSize()
        .disabled(comparison == nil)
    }

    private var activeScanBanner: some View {
        HStack(spacing: 12) {
            ProgressView(value: scanState.progress.metrics.progressFraction)
                .frame(width: 150)
            VStack(alignment: .leading, spacing: 2) {
                Text("Updating Growth Baseline")
                    .font(.subheadline.weight(.semibold))
                Text(scanState.progress.metrics.currentPath)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .truncationMode(.middle)
            }
            Spacer()
            Button("Stop") {
                actions.stopScan()
            }
        }
        .padding(13)
        .background(Color.accentColor.opacity(0.08), in: .rect(cornerRadius: 12))
    }

    private func baselineReadyCard(_ history: GrowthTargetHistory) -> some View {
        ContentUnavailableView {
            Label("Baseline Saved", systemImage: "checkmark.circle.fill")
        } description: {
            if let latest = history.latestRecord {
                Text(
                    "The first scan was saved on \(latest.scannedAt.formatted(date: .abbreviated, time: .shortened)). Run the same disk scan again to reveal where space changed."
                )
            }
        } actions: {
            Button("Scan Again", systemImage: "arrow.clockwise") {
                scan(history)
            }
            .buttonStyle(.borderedProminent)
            .disabled(scanState.isScanOperationInProgress || mountedTarget(for: history) == nil)

            SettingsLink {
                Label(
                    scheduledScanEnabled ? "Daily Scans Enabled" : "Set Up Daily Scans",
                    systemImage: "calendar.badge.clock"
                )
            }
        }
        .frame(maxWidth: .infinity, minHeight: 440)
    }

    private func summaryCards(_ comparison: GrowthRecordComparison) -> some View {
        HStack(spacing: 12) {
            GrowthMetricCard(
                title: String(localized: "Disk Used"),
                value: comparison.volumeUsedAfter.map(OneDiskFormatters.size) ?? "—",
                delta: comparison.volumeUsedChange,
                subtitle: String(localized: "APFS capacity reading"),
                tint: .blue
            )

            GrowthMetricCard(
                title: String(localized: "Scanned Paths"),
                value: OneDiskFormatters.size(comparison.after.rootAllocatedSize),
                delta: comparison.scannedSizeChange,
                subtitle: String(localized: "Folder snapshot attribution"),
                tint: .purple
            )

            GrowthMetricCard(
                title: String(localized: "Developer Caches"),
                value: OneDiskFormatters.size(max(comparison.developerCacheGrowth, 0)),
                delta: comparison.developerCacheGrowth > 0 ? comparison.developerCacheGrowth : nil,
                subtitle: comparison.developerCacheGrowth > 0
                    ? String(localized: "Known cache paths grew")
                    : String(localized: "No known cache growth"),
                tint: .green,
                actionTitle: comparison.cleanupInsights.isEmpty
                    ? nil
                    : String(localized: "Review Cleanup"),
                action: {
                    appModel.workspaceMode = .cleanup
                }
            )
        }
    }

    private func evidenceNote(_ comparison: GrowthRecordComparison) -> some View {
        HStack(alignment: .top, spacing: 9) {
            Image(systemName: comparison.hasSparseEvidence ? "exclamationmark.triangle.fill" : "info.circle.fill")
                .foregroundStyle(comparison.hasSparseEvidence ? Color.orange : Color.secondary)
            Text(
                comparison.hasSparseEvidence
                    ? "Some snapshots contain only the largest 10,000 paths. Missing smaller paths are marked as limited evidence."
                    : "APFS used space can differ from folder totals because snapshots and purgeable space fluctuate. Path changes below come only from completed folder snapshots."
            )
            .font(.caption)
            .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 2)
    }

    private var firstBaselineState: some View {
        ContentUnavailableView {
            Label("Start a Disk Growth Baseline", systemImage: "chart.line.uptrend.xyaxis")
        } description: {
            VStack(spacing: 6) {
                Text("Scan a disk once now, then OneDisk can answer exactly which tracked paths changed after the next scan.")
                if let historyError {
                    Text(historyError)
                        .foregroundStyle(.red)
                }
            }
        } actions: {
            if let startupDiskTarget {
                Button("Scan \(startupDiskTarget.sidebarTitle)") {
                    actions.startScan(startupDiskTarget)
                }
                .buttonStyle(.borderedProminent)
            }
            SettingsLink {
                Label("Set Up Daily Scans", systemImage: "calendar.badge.clock")
            }
        }
    }

    private var histories: [GrowthTargetHistory] {
        GrowthHistoryIndex.targets(from: records)
    }

    private var selectedHistory: GrowthTargetHistory? {
        histories.first { $0.targetPath == selectedTargetPath } ?? histories.first
    }

    private var historySignature: String {
        records.map(\.id.uuidString).joined(separator: "|")
    }

    private var comparisonSignature: String {
        [
            selectedTargetPath ?? "",
            selectedBeforeID?.uuidString ?? "",
            selectedAfterID?.uuidString ?? "",
        ].joined(separator: "|")
    }

    private func normalizeSelection() {
        guard let history = selectedHistory else {
            selectedTargetPath = nil
            selectedBeforeID = nil
            selectedAfterID = nil
            comparison = nil
            return
        }
        if selectedTargetPath != history.targetPath {
            selectedTargetPath = history.targetPath
        }
        guard let after = selectedAfter(in: history) else { return }
        selectedAfterID = after.id
        if selectedBefore(in: history) == nil {
            selectedBeforeID = previousRecord(before: after, in: history)?.id
        }
        if focusPath.isEmpty || !isEqualOrDescendant(focusPath, of: history.targetPath) {
            focusPath = history.targetPath
        }
    }

    private func selectTarget(_ history: GrowthTargetHistory) {
        selectedTargetPath = history.targetPath
        selectedAfterID = history.latestRecord?.id
        selectedBeforeID = history.records.dropLast().last?.id
        focusPath = history.targetPath
        comparison = nil
    }

    private func selectAfter(_ id: UUID) {
        guard let history = selectedHistory,
              let after = history.records.first(where: { $0.id == id }) else {
            return
        }
        selectedAfterID = id
        selectedBeforeID = previousRecord(before: after, in: history)?.id
        focusPath = history.targetPath
    }

    private func selectedAfter(in history: GrowthTargetHistory) -> GrowthSnapshotRecord? {
        history.records.first { $0.id == selectedAfterID } ?? history.latestRecord
    }

    private func selectedBefore(in history: GrowthTargetHistory) -> GrowthSnapshotRecord? {
        guard let after = selectedAfter(in: history) else { return nil }
        if let selected = history.records.first(where: {
            $0.id == selectedBeforeID && $0.scannedAt < after.scannedAt
        }) {
            return selected
        }
        return previousRecord(before: after, in: history)
    }

    private func previousRecord(
        before record: GrowthSnapshotRecord,
        in history: GrowthTargetHistory
    ) -> GrowthSnapshotRecord? {
        history.records.last { $0.scannedAt < record.scannedAt }
    }

    private func loadComparison() async {
        guard let history = selectedHistory,
              let before = selectedBefore(in: history),
              let after = selectedAfter(in: history) else {
            comparison = nil
            return
        }
        let result = await Task.detached(priority: .userInitiated) {
            GrowthRecordComparator.compare(before: before, after: after)
        }.value
        guard !Task.isCancelled else { return }
        comparison = result
    }

    private func scan(_ history: GrowthTargetHistory) {
        guard let target = mountedTarget(for: history) else { return }
        if scanState.snapshot?.target.id == target.id {
            actions.rescan()
        } else {
            actions.startScan(target)
        }
    }

    private func mountedTarget(for history: GrowthTargetHistory) -> ScanTarget? {
        ScheduledScanTargetResolver.resolve(
            preferredPath: history.targetPath,
            availableTargets: availableTargets
        ).flatMap { target in
            target.url.standardizedFileURL.path == history.targetPath ? target : nil
        }
    }

    private func isEqualOrDescendant(_ path: String, of ancestor: String) -> Bool {
        if path == ancestor { return true }
        return path.hasPrefix(ancestor == "/" ? "/" : ancestor + "/")
    }
}

private struct GrowthTimelineCard: View {
    let history: GrowthTargetHistory
    let selectedAfterID: UUID
    let selectAfter: (UUID) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack {
                Text("Daily Disk History")
                    .font(.headline)
                Spacer()
                Text(
                    String(
                        localized: "\(history.records.count) baselines",
                        comment: "Number of saved disk-growth baselines."
                    )
                )
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Chart(chartRecords) { record in
                LineMark(
                    x: .value("Date", record.scannedAt),
                    y: .value("Used Space", chartValue(record))
                )
                .lineStyle(.init(lineWidth: 2))
                .foregroundStyle(Color.accentColor)

                AreaMark(
                    x: .value("Date", record.scannedAt),
                    y: .value("Used Space", chartValue(record))
                )
                .foregroundStyle(
                    .linearGradient(
                        colors: [Color.accentColor.opacity(0.22), Color.accentColor.opacity(0.01)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )

                PointMark(
                    x: .value("Date", record.scannedAt),
                    y: .value("Used Space", chartValue(record))
                )
                .symbolSize(record.id == selectedAfterID ? 70 : 35)
                .foregroundStyle(record.id == selectedAfterID ? Color.accentColor : Color.secondary)
            }
            .chartYAxis {
                AxisMarks(position: .leading) { value in
                    AxisGridLine()
                    AxisValueLabel {
                        if let bytes = value.as(Int64.self) {
                            Text(OneDiskFormatters.size(bytes))
                        }
                    }
                }
            }
            .chartXAxis {
                AxisMarks(values: .stride(by: .day)) {
                    AxisGridLine()
                    AxisValueLabel(format: .dateTime.weekday(.abbreviated))
                }
            }
            .chartYScale(domain: chartDomain)
            .frame(height: 94)

            ScrollView(.horizontal) {
                HStack(spacing: 7) {
                    ForEach(chartRecords.reversed()) { record in
                        Button {
                            selectAfter(record.id)
                        } label: {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(record.scannedAt, format: .dateTime.weekday(.abbreviated))
                                    .font(.caption)
                                Text(record.scannedAt, format: .dateTime.month().day())
                                    .font(.subheadline.weight(.semibold))
                                if let delta = delta(for: record) {
                                    Text(signedSize(delta))
                                        .font(.caption.monospacedDigit())
                                        .foregroundStyle(delta > 0 ? Color.orange : Color.green)
                                } else {
                                    Text("Baseline")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }
                            .frame(minWidth: 74, alignment: .leading)
                            .padding(.horizontal, 9)
                            .padding(.vertical, 6)
                            .background(
                                record.id == selectedAfterID
                                    ? Color.accentColor.opacity(0.14)
                                    : Color(nsColor: .controlBackgroundColor),
                                in: .rect(cornerRadius: 9)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .scrollIndicators(.hidden)
        }
        .padding(14)
        .background(.regularMaterial, in: .rect(cornerRadius: 14))
    }

    private var chartRecords: [GrowthSnapshotRecord] {
        Array(history.records.suffix(14))
    }

    private func chartValue(_ record: GrowthSnapshotRecord) -> Int64 {
        if let total = record.volumeTotalCapacity,
           let available = record.volumeAvailableCapacity {
            return max(total - available, 0)
        }
        return record.rootAllocatedSize
    }

    private func delta(for record: GrowthSnapshotRecord) -> Int64? {
        guard let index = history.records.firstIndex(where: { $0.id == record.id }),
              index > history.records.startIndex else {
            return nil
        }
        return chartValue(record) - chartValue(history.records[history.records.index(before: index)])
    }

    private var chartDomain: ClosedRange<Int64> {
        let values = chartRecords.map(chartValue)
        guard let minimum = values.min(), let maximum = values.max() else {
            return 0...1
        }
        let spread = max(maximum - minimum, 1)
        let padding = max(spread / 5, 1_073_741_824)
        return max(minimum - padding, 0)...max(maximum + padding, 1)
    }
}

private struct GrowthMetricCard: View {
    let title: String
    let value: String
    let delta: Int64?
    let subtitle: String
    let tint: Color
    var actionTitle: String?
    var action: (() -> Void)?

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(title)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
                Circle()
                    .fill(tint)
                    .frame(width: 7, height: 7)
            }
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(value)
                    .font(.system(.title2, design: .rounded, weight: .bold))
                    .monospacedDigit()
                if let delta {
                    Text(signedSize(delta))
                        .font(.caption.weight(.semibold).monospacedDigit())
                        .foregroundStyle(delta > 0 ? Color.orange : Color.green)
                }
            }
            Text(subtitle)
                .font(.caption)
                .foregroundStyle(.secondary)
            if let actionTitle, let action {
                Button(actionTitle, action: action)
                    .buttonStyle(.link)
                    .font(.caption)
            }
        }
        .frame(maxWidth: .infinity, minHeight: 86, alignment: .topLeading)
        .padding(14)
        .background(tint.opacity(0.08), in: .rect(cornerRadius: 13))
        .overlay {
            RoundedRectangle(cornerRadius: 13)
                .stroke(tint.opacity(0.18))
        }
    }
}

private struct GrowthAttributionBrowser: View {
    let comparison: GrowthRecordComparison
    let targetName: String
    @Binding var focusPath: String
    @Binding var direction: GrowthDirectionValue

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(direction == .increase ? "Where Space Grew" : "Where Space Shrunk")
                        .font(.headline)
                    Text(comparisonRange)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Picker("Change", selection: $direction) {
                    Text("Increase").tag(GrowthDirectionValue.increase)
                    Text("Decrease").tag(GrowthDirectionValue.decrease)
                }
                .pickerStyle(.segmented)
                .frame(width: 210)
            }

            HStack(spacing: 0) {
                topContributors
                    .frame(minWidth: 310, idealWidth: 350, maxWidth: 380)

                Divider()

                VStack(spacing: 0) {
                    GrowthPathBreadcrumb(
                        targetName: targetName,
                        targetPath: comparison.after.targetPath,
                        focusPath: focusPath,
                        select: { focusPath = $0 }
                    )

                    Divider()

                    HistoricalGrowthTreemap(
                        changes: comparison.directChanges(
                            under: focusPath,
                            direction: direction
                        ),
                        direction: direction,
                        canEnter: {
                            comparison.hasChanges(below: $0, direction: direction)
                        },
                        enter: { focusPath = $0 }
                    )
                }
            }
            .frame(height: 360)
            .background(.regularMaterial, in: .rect(cornerRadius: 14))
            .clipShape(.rect(cornerRadius: 14))
        }
    }

    private var topContributors: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text(direction == .increase ? "Top Growth" : "Top Decreases")
                    .font(.subheadline.weight(.semibold))
                Spacer()
                Text("Tracked paths")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .padding(12)

            Divider()

            let contributors = comparison.topContributors(direction: direction)
            if contributors.isEmpty {
                ContentUnavailableView(
                    direction == .increase ? "No Tracked Growth" : "No Tracked Decrease",
                    systemImage: "equal.circle"
                )
            } else {
                ScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(Array(contributors.enumerated()), id: \.element.id) { index, change in
                            GrowthContributorRow(
                                rank: index + 1,
                                change: change,
                                insight: comparison.cleanupInsight(for: change.path),
                                maximumMagnitude: contributors.first?.delta.magnitude ?? 1,
                                action: {
                                    focusPath = comparison.hasChanges(
                                        below: change.path,
                                        direction: direction
                                    )
                                        ? change.path
                                        : URL(filePath: change.path)
                                            .deletingLastPathComponent()
                                            .standardizedFileURL.path
                                }
                            )
                            if change.id != contributors.last?.id {
                                Divider().padding(.leading, 42)
                            }
                        }
                    }
                }
            }
        }
    }

    private var comparisonRange: String {
        "\(comparison.before.scannedAt.formatted(date: .abbreviated, time: .shortened)) → \(comparison.after.scannedAt.formatted(date: .abbreviated, time: .shortened))"
    }
}

private struct GrowthContributorRow: View {
    let rank: Int
    let change: GrowthChange
    let insight: GrowthCleanupInsight?
    let maximumMagnitude: UInt64
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(alignment: .top, spacing: 9) {
                Text(verbatim: "\(rank)")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
                    .frame(width: 22, height: 22)
                    .background(.quaternary, in: Circle())

                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text(change.name)
                            .font(.subheadline.weight(.medium))
                            .lineLimit(1)
                        Spacer()
                        Text(signedSize(change.delta))
                            .font(.subheadline.weight(.semibold).monospacedDigit())
                            .foregroundStyle(change.delta > 0 ? Color.orange : Color.green)
                    }
                    Text(change.path)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                    GeometryReader { geometry in
                        Capsule()
                            .fill(change.delta > 0 ? Color.orange.opacity(0.72) : Color.green.opacity(0.72))
                            .frame(
                                width: geometry.size.width
                                    * CGFloat(Double(change.delta.magnitude) / Double(max(maximumMagnitude, 1)))
                            )
                    }
                    .frame(height: 3)
                    HStack(spacing: 6) {
                        Text(
                            verbatim: "\(OneDiskFormatters.size(change.previousSize)) → \(OneDiskFormatters.size(change.currentSize))"
                        )
                        if let insight {
                            Label(
                                insight.risk.title,
                                systemImage: insight.risk.systemImageName
                            )
                            .foregroundStyle(insightColor(insight.risk))
                        }
                    }
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                }
            }
            .padding(.horizontal, 11)
            .padding(.vertical, 9)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func insightColor(_ risk: CleanupRisk) -> Color {
        switch risk {
        case .regenerable:
            return .green
        case .reviewRequired:
            return .orange
        case .protected:
            return .secondary
        }
    }
}

private struct GrowthPathBreadcrumb: View {
    let targetName: String
    let targetPath: String
    let focusPath: String
    let select: (String) -> Void

    var body: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 5) {
                ForEach(Array(paths.enumerated()), id: \.element) { index, path in
                    if index > 0 {
                        Image(systemName: "chevron.right")
                            .font(.caption2)
                            .foregroundStyle(.tertiary)
                    }
                    Button(index == 0 ? targetName : URL(filePath: path).lastPathComponent) {
                        select(path)
                    }
                    .buttonStyle(.plain)
                    .font(.subheadline.weight(path == focusPath ? .semibold : .regular))
                    .foregroundStyle(path == focusPath ? Color.primary : Color.secondary)
                }
            }
            .padding(.horizontal, 13)
            .padding(.vertical, 10)
        }
        .scrollIndicators(.hidden)
    }

    private var paths: [String] {
        let root = URL(filePath: targetPath).standardizedFileURL.path
        let focus = URL(filePath: focusPath).standardizedFileURL.path
        guard focus != root else { return [root] }
        let relative = String(
            focus.dropFirst(root == "/" ? 1 : min(root.count + 1, focus.count))
        )
        var result = [root]
        var current = root
        for component in relative.split(separator: "/") {
            current = URL(filePath: current)
                .appending(path: String(component))
                .standardizedFileURL.path
            result.append(current)
        }
        return result
    }
}

private struct HistoricalGrowthTreemap: View {
    let changes: [GrowthChange]
    let direction: GrowthDirectionValue
    let canEnter: (String) -> Bool
    let enter: (String) -> Void

    @State private var hoveredPath: String?
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        GeometryReader { geometry in
            let layout = makeLayout(size: geometry.size)
            ZStack(alignment: .topLeading) {
                if layout.segments.isEmpty {
                    ContentUnavailableView(
                        direction == .increase ? "No Growth Here" : "No Decrease Here",
                        systemImage: "equal.circle",
                        description: Text("Choose a path from the ranked list or go back in the breadcrumb.")
                    )
                } else {
                    TreemapBaseCanvas(
                        segments: layout.segments,
                        renderVersion: layout.renderVersion,
                        colorScheme: colorScheme
                    )
                    TreemapLabelCanvas(
                        segments: layout.segments,
                        renderVersion: layout.renderVersion,
                        colorScheme: colorScheme
                    )
                    .allowsHitTesting(false)

                    if let hoveredPath,
                       let change = changes.first(where: { $0.path == hoveredPath }) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(change.name)
                                .font(.subheadline.weight(.semibold))
                            Text(signedSize(change.delta))
                                .font(.caption.monospacedDigit())
                            if canEnter(change.path) {
                                Text("Click to explore")
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .padding(9)
                        .background(.thickMaterial, in: .rect(cornerRadius: 9))
                        .shadow(radius: 5, y: 2)
                        .padding(10)
                        .allowsHitTesting(false)
                    }
                }
            }
            .contentShape(Rectangle())
            .onContinuousHover { phase in
                switch phase {
                case .active(let point):
                    hoveredPath = hitPath(at: point, segments: layout.segments, size: geometry.size)
                case .ended:
                    hoveredPath = nil
                }
            }
            .gesture(
                SpatialTapGesture().onEnded { value in
                    guard let path = hitPath(
                        at: value.location,
                        segments: layout.segments,
                        size: geometry.size
                    ), canEnter(path) else {
                        return
                    }
                    enter(path)
                }
            )
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Growth Treemap")
            .accessibilityValue("\(changes.count) changed paths")
            .accessibilityHint("Choose a path from the ranked list for keyboard navigation.")
        }
        .padding(12)
    }

    private func makeLayout(size: CGSize) -> (segments: [TreemapSegment], renderVersion: Int) {
        guard !changes.isEmpty, size.width > 0, size.height > 0 else {
            return ([], 0)
        }
        let nodes = changes.map { change in
            FileNodeRecord(
                id: change.path,
                url: URL(filePath: change.path),
                name: change.name,
                isDirectory: canEnter(change.path),
                isSymbolicLink: false,
                allocatedSize: Int64(clamping: change.delta.magnitude),
                logicalSize: Int64(clamping: change.delta.magnitude),
                descendantFileCount: 0,
                lastModified: change.lastModified,
                isPackage: false,
                isAccessible: true,
                isSelfAccessible: true,
                isSynthetic: false,
                isAutoSummarized: false
            )
        }
        let rootID = "growth-treemap-root"
        let root = FileNodeRecord.directory(
            id: rootID,
            url: URL(filePath: "/"),
            name: "Growth",
            children: nodes,
            lastModified: nil,
            isPackage: false,
            isAccessible: true
        )
        let store = FileTreeStore(root: root, childrenByID: [rootID: nodes])
        let segments = TreemapLayout.segments(
            in: store,
            rootID: rootID,
            depthLimit: 1,
            size: CGSize(
                width: max(size.width - 24, 1),
                height: max(size.height - 24, 1)
            ),
            minimumTileArea: 80
        )
        return (
            segments,
            changes.reduce(into: 0) { result, change in
                result &+= change.path.hashValue
                result &+= Int(truncatingIfNeeded: change.delta)
            }
        )
    }

    private func hitPath(
        at point: CGPoint,
        segments: [TreemapSegment],
        size: CGSize
    ) -> String? {
        let chartSize = CGSize(
            width: max(size.width - 24, 1),
            height: max(size.height - 24, 1)
        )
        let chartPoint = CGPoint(x: point.x - 12, y: point.y - 12)
        return segments.last {
            TreemapRenderer.displayRect(for: $0, in: chartSize).contains(chartPoint)
        }?.nodeID
    }
}

private func signedSize(_ bytes: Int64) -> String {
    if bytes > 0 { return "+\(OneDiskFormatters.size(bytes))" }
    if bytes < 0 { return "−\(OneDiskFormatters.size(abs(bytes)))" }
    return OneDiskFormatters.size(0)
}
