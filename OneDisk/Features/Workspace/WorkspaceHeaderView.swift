import SwiftUI

struct WorkspaceHeaderView: View {
    @EnvironmentObject private var appModel: AppModel
    @ObservedObject var navigation: WorkspaceNavigationModel

    let snapshot: ScanSnapshot
    let focusNode: FileNodeRecord
    @Binding var storageLayoutMode: StorageLayoutMode
    @Binding var visualizationMode: ScanVisualizationMode
    let actions: WorkspaceActions

    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 7) {
                        Text(focusNode.name)
                            .font(.title3.weight(.semibold))
                        if snapshot.source.isImported {
                            ReadOnlySnapshotBadge()
                        }
                    }
                    Text(statusSubtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .textSelection(.enabled)
                        .lineLimit(1)
                }

                Spacer(minLength: 10)

                if appModel.workspaceMode == .storage {
                    layoutMenu
                }

                Button {
                    actions.rescan()
                } label: {
                    Label("Rescan", systemImage: "arrow.clockwise")
                }
                .disabled(!actions.canRescanCurrentFolder())
                .help("Rescan")

                reportMenu

                if let finishedAt = snapshot.finishedAt {
                    Text(OneDiskFormatters.date(finishedAt))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            HStack(spacing: 14) {
                BreadcrumbBar(
                    segments: WorkspaceBreadcrumbBuilder.segments(
                        target: snapshot.target,
                        nodes: navigation.breadcrumbNodes
                    ),
                    onSelect: selectBreadcrumbSegment
                )

                Spacer(minLength: 10)

                MetricStrip(snapshot: snapshot)
                    .frame(maxWidth: 470)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 11)
    }

    private var statusSubtitle: String {
        snapshot.target.url.path
    }

    private func selectBreadcrumbSegment(_ segment: WorkspaceBreadcrumbSegment) {
        if let nodeID = segment.nodeID {
            actions.focusNode(nodeID)
            return
        }

        actions.startScan(
            ScanTarget(
                url: segment.url,
                kind: segment.isVolumeRoot ? .volume : .folder
            )
        )
    }

    private var layoutMenu: some View {
        Menu {
            Button {
                storageLayoutMode = .focused
            } label: {
                Label(
                    StorageLayoutMode.focused.title,
                    systemImage: storageLayoutMode == .focused
                        ? "checkmark"
                        : StorageLayoutMode.focused.systemImageName
                )
            }

            Button {
                storageLayoutMode = .classic
            } label: {
                Label(
                    StorageLayoutMode.classic.title,
                    systemImage: storageLayoutMode == .classic
                        ? "checkmark"
                        : StorageLayoutMode.classic.systemImageName
                )
            }

            if storageLayoutMode == .classic {
                Divider()

                Menu("Map", systemImage: "chart.pie") {
                    Button {
                        visualizationMode = .treemap
                    } label: {
                        Label(
                            "Treemap",
                            systemImage: visualizationMode == .treemap ? "checkmark" : "rectangle.3.group"
                        )
                    }

                    Button {
                        visualizationMode = .sunburst
                    } label: {
                        Label(
                            "Sunburst",
                            systemImage: visualizationMode == .sunburst ? "checkmark" : "circle.hexagongrid"
                        )
                    }
                }
            }
        } label: {
            Label(storageLayoutMode.title, systemImage: storageLayoutMode.systemImageName)
        }
        .menuStyle(.borderlessButton)
        .fixedSize()
        .help("Switch between OneDisk's focused navigation and the original full-depth Radix layout.")
    }

    private var reportMenu: some View {
        Menu {
            Button("Copy Markdown Report", systemImage: "doc.on.doc") {
                guard let report = appModel.currentMarkdownReport(redactHomePath: false) else { return }
                ReportActionController.copy(report)
            }
            Button("Export Markdown…", systemImage: "square.and.arrow.up") {
                guard let report = appModel.currentMarkdownReport(redactHomePath: false) else { return }
                Task { await ReportActionController.export(report, format: .markdown) }
            }
            Button("Export Text…", systemImage: "doc.plaintext") {
                guard let report = appModel.currentMarkdownReport(redactHomePath: false) else { return }
                Task { await ReportActionController.export(report, format: .text) }
            }
            Divider()
            Button("Copy and Open Codex", systemImage: "arrow.up.forward.app") {
                guard let report = appModel.currentMarkdownReport(redactHomePath: false) else { return }
                ReportActionController.openInCodex(report)
            }
        } label: {
            Label("Report", systemImage: "doc.text.magnifyingglass")
        }
        .menuStyle(.borderlessButton)
        .fixedSize()
    }
}

private struct ReadOnlySnapshotBadge: View {
    var body: some View {
        HStack(alignment: .center, spacing: 5) {
            Image(systemName: "lock")
                .font(.caption.weight(.semibold))
                .imageScale(.small)

            Text("Imported Snapshot")
                .font(.caption.weight(.medium))
        }
        .foregroundStyle(.secondary)
        .padding(.horizontal, 7)
        .padding(.vertical, 3)
        .background(.quaternary, in: Capsule())
        .help("Imported snapshots are read-only.")
    }
}

private struct WorkspaceMetricView: View {
    let title: String
    let value: String

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.subheadline.weight(.semibold))
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct MetricStrip: View {
    let snapshot: ScanSnapshot

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 12) {
                metricRow
            }

            Grid(alignment: .leading, horizontalSpacing: 16, verticalSpacing: 8) {
                GridRow {
                    WorkspaceMetricView(title: String(localized: "Scanned", comment: "Workspace metric label for allocated storage scanned."), value: OneDiskFormatters.size(displayedAllocatedSize))
                    WorkspaceMetricView(title: String(localized: "Files", comment: "Workspace metric label for file count."), value: "\(displayedFileCount)")
                }

                GridRow {
                    WorkspaceMetricView(title: String(localized: "Folders", comment: "Workspace metric label for folder count."), value: "\(displayedDirectoryCount)")
                    WorkspaceMetricView(title: String(localized: "Warnings", comment: "Workspace metric label for warning count."), value: "\(warningCount)")
                }
            }
        }
    }

    private var metricRow: some View {
        Group {
            WorkspaceMetricView(title: String(localized: "Scanned", comment: "Workspace metric label for allocated storage scanned."), value: OneDiskFormatters.size(displayedAllocatedSize))
            WorkspaceMetricView(title: String(localized: "Files", comment: "Workspace metric label for file count."), value: "\(displayedFileCount)")
            WorkspaceMetricView(title: String(localized: "Folders", comment: "Workspace metric label for folder count."), value: "\(displayedDirectoryCount)")
            WorkspaceMetricView(title: String(localized: "Warnings", comment: "Workspace metric label for warning count."), value: "\(warningCount)")
        }
    }

    private var displayedFileCount: Int {
        snapshot.aggregateStats.fileCount
    }

    private var displayedDirectoryCount: Int {
        snapshot.aggregateStats.directoryCount
    }

    private var displayedAllocatedSize: Int64 {
        snapshot.aggregateStats.totalAllocatedSize
    }

    private var warningCount: Int {
        snapshot.scanWarnings.count
    }
}
