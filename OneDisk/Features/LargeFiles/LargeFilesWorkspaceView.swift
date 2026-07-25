import SwiftUI

struct LargeFilesWorkspaceView: View {
    let snapshot: ScanSnapshot?
    let isScanning: Bool
    @ObservedObject var scanProgress: ScanProgressState
    let selectedTarget: ScanTarget?
    let startupDiskTarget: ScanTarget?
    let actions: WorkspaceActions

    @State private var minimumSize = LargeFileMinimumSize.fiveHundredMB
    @State private var selectedCategory: LargeFileCategory?
    @State private var records: [LargeFileRecord] = []
    @State private var isLoading = false

    var body: some View {
        VStack(spacing: 0) {
            header
            Divider()
            content
        }
        .task(id: analysisRequestID) {
            await refreshRecords()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }

    private var header: some View {
        HStack(spacing: 14) {
            Image(systemName: "doc.text.magnifyingglass")
                .font(.system(size: 25, weight: .semibold))
                .foregroundStyle(Color.accentColor)
                .frame(width: 48, height: 48)
                .background(Color.accentColor.opacity(0.11), in: RoundedRectangle(cornerRadius: 12))
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 3) {
                Text("Large Files")
                    .font(.title2.weight(.semibold))
                if let snapshot {
                    Text(
                        String(
                            localized: "Largest items in \(snapshot.target.displayName)",
                            comment: "Large-files workspace subtitle naming the scanned location."
                        )
                    )
                    .foregroundStyle(.secondary)
                } else {
                    Text("Scan a disk or folder to rank its largest files and packages.")
                        .foregroundStyle(.secondary)
                }
            }

            Spacer(minLength: 16)

            if snapshot != nil {
                reportMenu

                Picker("Minimum Size", selection: $minimumSize) {
                    ForEach(LargeFileMinimumSize.allCases) { size in
                        Text(size.title).tag(size)
                    }
                }
                .labelsHidden()
                .frame(width: 170)

                Button("Rescan", systemImage: "arrow.clockwise") {
                    actions.rescan()
                }
                .disabled(isScanning || !actions.canRescanCurrentFolder())
            }
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 18)
    }

    private var reportMenu: some View {
        Menu {
            Button("Copy Markdown Report", systemImage: "doc.on.doc") {
                guard let report = currentReport else { return }
                ReportActionController.copy(report)
            }
            Button("Export Markdown…", systemImage: "square.and.arrow.up") {
                guard let report = currentReport else { return }
                Task { await ReportActionController.export(report, format: .markdown) }
            }
            Button("Export Text…", systemImage: "doc.plaintext") {
                guard let report = currentReport else { return }
                Task { await ReportActionController.export(report, format: .text) }
            }
            Divider()
            Button("Copy and Open Codex", systemImage: "arrow.up.forward.app") {
                guard let report = currentReport else { return }
                ReportActionController.openInCodex(report)
            }
        } label: {
            Label("Report", systemImage: "doc.text.magnifyingglass")
        }
        .menuStyle(.borderlessButton)
        .fixedSize()
        .disabled(records.isEmpty || isLoading)
    }

    private var currentReport: String? {
        guard let snapshot else { return nil }
        return LargeFileReportService.markdown(
            snapshot: snapshot,
            records: records,
            minimumAllocatedSize: minimumSize.rawValue,
            redactHomePath: true
        )
    }

    @ViewBuilder
    private var content: some View {
        if isScanning {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    ScanActivityCard(
                        progress: scanProgress,
                        selectedTarget: selectedTarget,
                        stopScan: actions.stopScan
                    )

                    Label(
                        "Large-file ranking starts automatically when the scan finishes.",
                        systemImage: "info.circle"
                    )
                    .font(.callout)
                    .foregroundStyle(.secondary)
                }
                .padding(24)
                .frame(maxWidth: 860)
                .frame(maxWidth: .infinity, alignment: .top)
            }
        } else if snapshot == nil {
            emptyScanState
        } else if isLoading {
            ContentUnavailableView {
                ProgressView()
                    .controlSize(.large)
            } description: {
                Text("Ranking large files…")
            }
        } else if records.isEmpty {
            ContentUnavailableView(
                "No Files Above This Size",
                systemImage: "checkmark.circle",
                description: Text("Choose a smaller size threshold or scan a broader location.")
            )
        } else {
            resultsContent
        }
    }

    private var emptyScanState: some View {
        ContentUnavailableView {
            Label("Find Space Hogs", systemImage: "doc.text.magnifyingglass")
        } description: {
            Text("OneDisk only ranks files after a completed scan. Nothing is deleted automatically.")
        } actions: {
            Button("Choose Folder…", systemImage: "folder.badge.plus") {
                actions.chooseFolder()
            }
            .buttonStyle(.borderedProminent)

            if let startupDiskTarget {
                Button(
                    String(
                        localized: "Scan \(startupDiskTarget.displayName)",
                        comment: "Button that starts a large-file scan of the startup disk."
                    ),
                    systemImage: "internaldrive"
                ) {
                    actions.startScan(startupDiskTarget)
                }
            }
        }
    }

    private var resultsContent: some View {
        VStack(spacing: 0) {
            resultsSummary
            Divider()
            List(filteredRecords) { record in
                LargeFileRow(
                    record: record,
                    reveal: {
                        actions.bulkFileActions.revealInFinder([record.node])
                    },
                    copyPath: {
                        actions.bulkFileActions.copyPaths([record.node])
                    },
                    addToReview: {
                        actions.bulkFileActions.addToDiscardPile([record.node])
                    }
                )
            }
            .listStyle(.plain)
        }
    }

    private var resultsSummary: some View {
        HStack(spacing: 12) {
            Text(
                String(
                    localized: "\(filteredRecords.count) large items",
                    comment: "Count of items in the large-files ranking."
                )
            )
            .font(.headline)

            Text(OneDiskFormatters.size(filteredTotalSize))
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)
                .monospacedDigit()

            Spacer()

            Picker("File Type", selection: $selectedCategory) {
                Text("All Types").tag(Optional<LargeFileCategory>.none)
                ForEach(LargeFileCategory.allCases) { category in
                    Text(category.title).tag(Optional(category))
                }
            }
            .frame(width: 180)
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 12)
    }

    private var filteredRecords: [LargeFileRecord] {
        guard let selectedCategory else { return records }
        return records.filter { $0.category == selectedCategory }
    }

    private var filteredTotalSize: Int64 {
        filteredRecords.reduce(into: Int64(0)) { result, record in
            result += record.node.allocatedSize
        }
    }

    private var analysisRequestID: String {
        "\(snapshot?.id.uuidString ?? "none")|\(minimumSize.rawValue)"
    }

    private func refreshRecords() async {
        guard let snapshot else {
            records = []
            isLoading = false
            return
        }

        isLoading = true
        let minimumAllocatedSize = minimumSize.rawValue
        let resolvedRecords = await Task.detached(priority: .userInitiated) {
            LargeFileFinder.records(
                in: snapshot,
                minimumAllocatedSize: minimumAllocatedSize
            )
        }.value
        guard !Task.isCancelled else { return }
        records = resolvedRecords
        if let selectedCategory,
           !records.contains(where: { $0.category == selectedCategory }) {
            self.selectedCategory = nil
        }
        isLoading = false
    }
}

private struct LargeFileRow: View {
    let record: LargeFileRecord
    let reveal: () -> Void
    let copyPath: () -> Void
    let addToReview: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: record.category.systemImageName)
                .font(.title3)
                .foregroundStyle(.secondary)
                .frame(width: 28)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 3) {
                Text(record.node.name)
                    .font(.body.weight(.medium))
                    .lineLimit(1)
                Text(record.node.url.deletingLastPathComponent().path)
                    .font(.caption.monospaced())
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .truncationMode(.middle)
            }

            Spacer(minLength: 16)

            VStack(alignment: .trailing, spacing: 3) {
                Text(OneDiskFormatters.size(record.node.allocatedSize))
                    .font(.body.weight(.semibold))
                    .monospacedDigit()
                Text(record.category.title)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Button("Review", systemImage: "text.badge.plus") {
                addToReview()
            }
            .labelStyle(.iconOnly)
            .help("Add to Discard Pile")
        }
        .padding(.vertical, 6)
        .contextMenu {
            Button("Reveal in Finder", systemImage: "folder") {
                reveal()
            }
            Button("Copy Path", systemImage: "doc.on.doc") {
                copyPath()
            }
            Divider()
            Button("Add to Discard Pile", systemImage: "text.badge.plus") {
                addToReview()
            }
        }
        .accessibilityElement(children: .contain)
    }
}
