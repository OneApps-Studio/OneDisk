import SwiftUI

struct CleanupWorkspaceView: View {
    @EnvironmentObject private var appModel: AppModel

    var body: some View {
        CleanupDashboardView(
            coordinator: appModel.cleanupCoordinator
        )
    }
}

private struct CleanupDashboardView: View {
    @ObservedObject var coordinator: CleanupCoordinator

    @State private var isConfirmingCleanup = false
    @State private var showsReviewCandidates = false
    @State private var showsProtectedRules = false
    @State private var showsScanIssues = false

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 18) {
                header

                if let receipt = coordinator.receipt {
                    completionCard(receipt)
                }

                switch coordinator.phase {
                case .idle:
                    idleCard
                case .scanning:
                    scanningCard
                case .cleaning:
                    cleaningCard
                case .ready, .completed:
                    reportContent
                }
            }
            .padding(24)
            .frame(maxWidth: 940)
            .frame(maxWidth: .infinity)
        }
        .background(Color(nsColor: .windowBackgroundColor))
        .task {
            coordinator.startIfNeeded()
        }
        .confirmationDialog(
            String(localized: "Move Selected Caches to Trash?"),
            isPresented: $isConfirmingCleanup,
            titleVisibility: .visible
        ) {
            Button(cleanButtonTitle, role: .destructive) {
                coordinator.cleanSelected()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text(
                String(
                    localized: "OneDisk will revalidate every path and move eligible items to the Trash. The estimate may differ from physical space recovered on APFS."
                )
            )
        }
        .alert(
            String(localized: "Cleanup Needs Attention"),
            isPresented: Binding(
                get: { coordinator.errorMessage != nil },
                set: { if !$0 { coordinator.dismissError() } }
            )
        ) {
            Button("OK") {
                coordinator.dismissError()
            }
        } message: {
            Text(coordinator.errorMessage ?? "")
        }
    }

    private var header: some View {
        HStack(alignment: .center, spacing: 16) {
            ZStack {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(.green.opacity(0.13))
                Image(systemName: "sparkles")
                    .font(.system(size: 28, weight: .semibold))
                    .foregroundStyle(.green)
            }
            .frame(width: 58, height: 58)
            .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 4) {
                Text("Safe Cleanup")
                    .font(.title2.weight(.semibold))
                Text("One click for known, regenerable caches. Personal data and broad application folders stay protected.")
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 16)

            cleanupReportMenu

            if coordinator.phase == .scanning || coordinator.phase == .cleaning {
                Button("Cancel", systemImage: "xmark") {
                    coordinator.cancel()
                }
            } else {
                Button("Scan Again", systemImage: "arrow.clockwise") {
                    coordinator.scan()
                }
                .buttonStyle(.bordered)
            }
        }
    }

    private var cleanupReportMenu: some View {
        Menu {
            Button("Copy Markdown Report", systemImage: "doc.on.doc") {
                guard let report = coordinator.currentMarkdownReport() else { return }
                ReportActionController.copy(report)
            }
            Button("Export Markdown…", systemImage: "square.and.arrow.up") {
                guard let report = coordinator.currentMarkdownReport() else { return }
                Task { await ReportActionController.export(report, format: .markdown) }
            }
            Button("Export Text…", systemImage: "doc.plaintext") {
                guard let report = coordinator.currentMarkdownReport() else { return }
                Task { await ReportActionController.export(report, format: .text) }
            }
            Divider()
            Button("Copy and Open Codex", systemImage: "arrow.up.forward.app") {
                guard let report = coordinator.currentMarkdownReport() else { return }
                ReportActionController.openInCodex(report)
            }
        } label: {
            Label("Report", systemImage: "doc.text.magnifyingglass")
        }
        .menuStyle(.borderlessButton)
        .fixedSize()
        .disabled(coordinator.report == nil)
    }

    @ViewBuilder
    private var reportContent: some View {
        if let report = coordinator.report {
            cleanupSummary(report)

            if report.candidates.isEmpty {
                noCandidatesCard
            } else {
                candidateSection(
                    title: String(localized: "Safe to Regenerate"),
                    subtitle: String(localized: "Selected by default. These caches can be downloaded or rebuilt."),
                    systemImage: "checkmark.shield.fill",
                    tint: .green,
                    candidates: report.regenerableCandidates
                )

                if !report.reviewCandidates.isEmpty {
                    DisclosureGroup(isExpanded: $showsReviewCandidates) {
                        VStack(spacing: 0) {
                            ForEach(report.reviewCandidates) { candidate in
                                CleanupCandidateRow(
                                    candidate: candidate,
                                    isBlocked: coordinator.blockedCandidateIDs.contains(candidate.id),
                                    isSelected: Binding(
                                        get: { coordinator.selectedCandidateIDs.contains(candidate.id) },
                                        set: { coordinator.setSelected($0, candidateID: candidate.id) }
                                    ),
                                    reveal: { coordinator.reveal(candidate) },
                                    copyPath: { coordinator.copyPath(candidate) }
                                )
                                if candidate.id != report.reviewCandidates.last?.id {
                                    Divider()
                                }
                            }
                        }
                        .padding(.top, 10)
                    } label: {
                        sectionLabel(
                            title: String(localized: "Needs Your Review"),
                            subtitle: String(localized: "Shared downloads and browser runtimes are never selected automatically."),
                            systemImage: "exclamationmark.triangle.fill",
                            tint: .orange,
                            count: report.reviewCandidates.count
                        )
                    }
                    .cleanupSectionStyle()
                }

                protectedRulesSection(report.protectedRules)
                scanIssuesSection(report.issues)
            }
        }
    }

    private func cleanupSummary(_ report: CleanupScanReport) -> some View {
        HStack(spacing: 18) {
            VStack(alignment: .leading, spacing: 3) {
                Text("Estimated Safe Cleanup")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(OneDiskFormatters.size(coordinator.selectedEstimatedSize))
                    .font(.system(.largeTitle, design: .rounded, weight: .bold))
                    .monospacedDigit()
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 3) {
                Text(
                    String(
                        localized: "\(coordinator.selectedCandidates.count) selected",
                        comment: "Number of cleanup candidates selected."
                    )
                )
                .font(.subheadline.weight(.medium))
                Text("Moved to Trash, never permanently deleted")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Button(cleanButtonTitle, systemImage: "trash", role: .destructive) {
                isConfirmingCleanup = true
            }
            .buttonStyle(.borderedProminent)
            .tint(.green)
            .controlSize(.large)
            .disabled(coordinator.selectedCandidates.isEmpty)
            .accessibilityHint("Reviews every selected path again before moving it to the Trash.")
        }
        .padding(20)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(.green.opacity(0.22))
        }
        .accessibilityElement(children: .contain)
    }

    private func candidateSection(
        title: String,
        subtitle: String,
        systemImage: String,
        tint: Color,
        candidates: [CleanupCandidate]
    ) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            sectionLabel(
                title: title,
                subtitle: subtitle,
                systemImage: systemImage,
                tint: tint,
                count: candidates.count
            )
            .padding(.bottom, 8)

            if candidates.isEmpty {
                Text("No matching cache was found.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .padding(.vertical, 12)
            } else {
                ForEach(candidates) { candidate in
                    CleanupCandidateRow(
                        candidate: candidate,
                        isBlocked: coordinator.blockedCandidateIDs.contains(candidate.id),
                        isSelected: Binding(
                            get: { coordinator.selectedCandidateIDs.contains(candidate.id) },
                            set: { coordinator.setSelected($0, candidateID: candidate.id) }
                        ),
                        reveal: { coordinator.reveal(candidate) },
                        copyPath: { coordinator.copyPath(candidate) }
                    )
                    if candidate.id != candidates.last?.id {
                        Divider()
                    }
                }
            }
        }
        .cleanupSectionStyle()
    }

    private func protectedRulesSection(_ rules: [CleanupRule]) -> some View {
        DisclosureGroup(isExpanded: $showsProtectedRules) {
            VStack(alignment: .leading, spacing: 10) {
                ForEach(rules) { rule in
                    VStack(alignment: .leading, spacing: 2) {
                        Label(rule.title, systemImage: "lock")
                            .font(.subheadline.weight(.medium))
                        Text(rule.explanation)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .padding(.leading, 22)
                    }
                }
            }
            .padding(.top, 12)
        } label: {
            sectionLabel(
                title: String(localized: "Protected by OneDisk"),
                subtitle: String(localized: "Personal data and high-risk locations are excluded from cleanup scans."),
                systemImage: "lock.shield.fill",
                tint: .secondary,
                count: rules.count
            )
        }
        .cleanupSectionStyle()
    }

    @ViewBuilder
    private func scanIssuesSection(_ issues: [CleanupScanIssue]) -> some View {
        if !issues.isEmpty {
            DisclosureGroup(isExpanded: $showsScanIssues) {
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(issues) { issue in
                        VStack(alignment: .leading, spacing: 2) {
                            Text(issue.path)
                                .font(.caption.monospaced())
                                .lineLimit(1)
                                .truncationMode(.middle)
                            Text(issue.message)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                .padding(.top, 10)
            } label: {
                sectionLabel(
                    title: String(localized: "Incomplete Measurements"),
                    subtitle: String(localized: "These paths were skipped instead of reusing stale or uncertain sizes."),
                    systemImage: "exclamationmark.circle",
                    tint: .orange,
                    count: issues.count
                )
            }
            .cleanupSectionStyle()
        }
    }

    private func sectionLabel(
        title: String,
        subtitle: String,
        systemImage: String,
        tint: Color,
        count: Int
    ) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: systemImage)
                .foregroundStyle(tint)
                .frame(width: 22)
            VStack(alignment: .leading, spacing: 2) {
                HStack {
                    Text(title)
                        .font(.headline)
                    Text(count.formatted())
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 2)
                        .background(.quaternary, in: Capsule())
                }
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var idleCard: some View {
        ContentUnavailableView {
            Label("Ready to Find Safe Caches", systemImage: "sparkles")
        } description: {
            Text("The targeted scan checks only known cache locations.")
        } actions: {
            Button("Scan for Cleanup", systemImage: "magnifyingglass") {
                coordinator.scan()
            }
            .buttonStyle(.borderedProminent)
        }
        .frame(maxWidth: .infinity, minHeight: 320)
    }

    private var scanningCard: some View {
        statusCard(
            title: String(localized: "Finding safe cleanup candidates…"),
            subtitle: String(localized: "Measuring only known cache locations without scanning personal folders.")
        )
    }

    private var cleaningCard: some View {
        statusCard(
            title: String(localized: "Moving selected caches to Trash…"),
            subtitle: String(localized: "OneDisk is revalidating identities and will verify available space afterward.")
        )
    }

    private func statusCard(title: String, subtitle: String) -> some View {
        VStack(spacing: 12) {
            ProgressView()
                .controlSize(.large)
            Text(title)
                .font(.headline)
            Text(subtitle)
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, minHeight: 280)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private var noCandidatesCard: some View {
        ContentUnavailableView(
            "No Safe Cleanup Needed",
            systemImage: "checkmark.shield.fill",
            description: Text("No eligible item was found in the known cache catalog.")
        )
        .frame(maxWidth: .infinity, minHeight: 260)
    }

    private func completionCard(_ receipt: CleanupExecutionReceipt) -> some View {
        HStack(spacing: 12) {
            Image(systemName: receipt.movedItemCount > 0 ? "checkmark.circle.fill" : "exclamationmark.circle.fill")
                .font(.title2)
                .foregroundStyle(receipt.movedItemCount > 0 ? .green : .orange)

            VStack(alignment: .leading, spacing: 3) {
                Text(
                    String(
                        localized: "\(receipt.movedItemCount) items moved to Trash",
                        comment: "Cleanup completion summary."
                    )
                )
                .font(.headline)
                Text(completionDetail(receipt))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Button("Open Trash", systemImage: "trash") {
                coordinator.openTrash()
            }
        }
        .padding(14)
        .background(.green.opacity(0.08), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    private func completionDetail(_ receipt: CleanupExecutionReceipt) -> String {
        let estimate = OneDiskFormatters.size(receipt.estimatedMovedSize)
        if let confirmed = receipt.confirmedAvailableCapacityChange {
            return String(
                localized: "Estimated \(estimate); available space changed by \(OneDiskFormatters.size(confirmed))."
            )
        }
        return String(localized: "Estimated \(estimate). Physical APFS recovery could not be measured.")
    }

    private var cleanButtonTitle: String {
        let size = OneDiskFormatters.size(coordinator.selectedEstimatedSize)
        return String(localized: "Clean \(size)")
    }
}

private struct CleanupCandidateRow: View {
    let candidate: CleanupCandidate
    let isBlocked: Bool
    @Binding var isSelected: Bool
    let reveal: () -> Void
    let copyPath: () -> Void

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            Toggle(isOn: $isSelected) {
                EmptyView()
            }
            .labelsHidden()
            .toggleStyle(.checkbox)
            .disabled(isBlocked)
            .accessibilityLabel(
                String(
                    localized: "Select \(candidate.title)",
                    comment: "Accessibility label for selecting a cleanup candidate."
                )
            )

            Image(systemName: candidate.risk.systemImageName)
                .foregroundStyle(candidate.risk == .regenerable ? .green : .orange)
                .frame(width: 22)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 3) {
                Text(candidate.title)
                    .font(.subheadline.weight(.medium))
                    .lineLimit(1)
                Text(candidate.url.path)
                    .font(.caption.monospaced())
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .truncationMode(.middle)
                    .help(candidate.url.path)
                Text(candidate.explanation)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
                if isBlocked {
                    Text(
                        String(
                            localized: "Close \(blockedProcessNames) and scan again before cleaning."
                        )
                    )
                    .font(.caption)
                    .foregroundStyle(.orange)
                }
            }

            Spacer(minLength: 16)

            VStack(alignment: .trailing, spacing: 3) {
                Text(OneDiskFormatters.size(candidate.allocatedSize))
                    .font(.subheadline.weight(.semibold))
                    .monospacedDigit()
                if let lastModified = candidate.lastModified {
                    Text(lastModified, format: .relative(presentation: .named))
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                }
            }
        }
        .padding(.vertical, 10)
        .contentShape(Rectangle())
        .onTapGesture {
            if !isBlocked {
                isSelected.toggle()
            }
        }
        .contextMenu {
            Button("Reveal in Finder", systemImage: "folder") {
                reveal()
            }
            Button("Copy Path", systemImage: "doc.on.doc") {
                copyPath()
            }
        }
        .opacity(isBlocked ? 0.68 : 1)
        .accessibilityElement(children: .contain)
    }

    private var blockedProcessNames: String {
        candidate.blockedProcessNames.joined(separator: ", ")
    }
}

private extension View {
    func cleanupSectionStyle() -> some View {
        padding(16)
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(.separator.opacity(0.45))
            }
    }
}
