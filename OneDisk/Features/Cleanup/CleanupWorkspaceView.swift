import SwiftUI

struct CleanupWorkspaceView: View {
    @EnvironmentObject private var appModel: AppModel

    var body: some View {
        CleanupDashboardView(
            coordinator: appModel.cleanupCoordinator,
            showLargeFiles: {
                appModel.workspaceMode = .largeFiles
            }
        )
    }
}

private struct CleanupDashboardView: View {
    @ObservedObject var coordinator: CleanupCoordinator
    let showLargeFiles: () -> Void

    @State private var isConfirmingCleanup = false
    @State private var selectedCategory: CleanupCategory?
    @State private var expandedCategories = Set<CleanupCategory>()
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
                Text("Smart Cleanup")
                    .font(.title2.weight(.semibold))
                Text("Clean common Mac junk and developer caches. Uncertain items always wait for your review.")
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
            cleanupSummary
            categoryOverview(report)

            if report.candidates.isEmpty {
                noCandidatesCard
            } else {
                categoryCandidates(report)

                protectedRulesSection(report.protectedRules)
                scanIssuesSection(report.issues)
            }

            largeFilesCard
        }
    }

    private var cleanupSummary: some View {
        HStack(spacing: 18) {
            VStack(alignment: .leading, spacing: 3) {
                Text("Ready to Clean")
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
            }

            Button("Clean Now", systemImage: "sparkles") {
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

    private func categoryOverview(_ report: CleanupScanReport) -> some View {
        LazyVGrid(
            columns: [GridItem(.adaptive(minimum: 185), spacing: 12)],
            spacing: 12
        ) {
            ForEach(availableCategories(in: report)) { category in
                let candidates = report.candidates.filter { $0.category == category }
                CleanupCategoryCard(
                    category: category,
                    totalSize: candidates.reduce(into: Int64(0)) { $0 += $1.allocatedSize },
                    candidateCount: candidates.count,
                    isSelected: activeCategory(for: report) == category
                ) {
                    selectedCategory = category
                }
            }
        }
    }

    private func categoryCandidates(_ report: CleanupScanReport) -> some View {
        let category = activeCategory(for: report)
        let candidates = report.candidates.filter { $0.category == category }
        let isExpanded = expandedCategories.contains(category)
        let visibleCandidates = isExpanded ? candidates : Array(candidates.prefix(8))
        return candidateSection(
            title: category.title,
            subtitle: category.subtitle,
            systemImage: category.systemImageName,
            tint: .accentColor,
            candidates: visibleCandidates,
            totalCandidateCount: candidates.count,
            isExpanded: isExpanded,
            toggleExpansion: {
                if isExpanded {
                    expandedCategories.remove(category)
                } else {
                    expandedCategories.insert(category)
                }
            }
        )
    }

    private func availableCategories(in report: CleanupScanReport) -> [CleanupCategory] {
        CleanupCategory.allCases.filter { category in
            report.candidates.contains { $0.category == category }
        }
    }

    private func activeCategory(for report: CleanupScanReport) -> CleanupCategory {
        if let selectedCategory,
           report.candidates.contains(where: { $0.category == selectedCategory }) {
            return selectedCategory
        }
        return availableCategories(in: report).max { lhs, rhs in
            let lhsSize = report.candidates
                .filter { $0.category == lhs }
                .reduce(into: Int64(0)) { $0 += $1.allocatedSize }
            let rhsSize = report.candidates
                .filter { $0.category == rhs }
                .reduce(into: Int64(0)) { $0 += $1.allocatedSize }
            return lhsSize < rhsSize
        } ?? .systemJunk
    }

    private var largeFilesCard: some View {
        Button(action: showLargeFiles) {
            HStack(spacing: 12) {
                Image(systemName: "doc.text.magnifyingglass")
                    .font(.title2)
                    .foregroundStyle(Color.accentColor)
                    .frame(width: 38, height: 38)
                    .background(Color.accentColor.opacity(0.1), in: RoundedRectangle(cornerRadius: 10))

                VStack(alignment: .leading, spacing: 2) {
                    Text("Find Large Files")
                        .font(.headline)
                    Text("Rank videos, installers, apps, and other space hogs from a completed scan.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()
                Image(systemName: "chevron.right")
                    .foregroundStyle(.tertiary)
            }
            .padding(16)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(.separator.opacity(0.45))
        }
    }

    private func candidateSection(
        title: String,
        subtitle: String,
        systemImage: String,
        tint: Color,
        candidates: [CleanupCandidate],
        totalCandidateCount: Int,
        isExpanded: Bool,
        toggleExpansion: @escaping () -> Void
    ) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            sectionLabel(
                title: title,
                subtitle: subtitle,
                systemImage: systemImage,
                tint: tint,
                count: totalCandidateCount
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

                if totalCandidateCount > 8 {
                    Divider()
                    Button(
                        isExpanded
                            ? String(localized: "Show Fewer")
                            : String(
                                localized: "Show all \(totalCandidateCount) items",
                                comment: "Expands a cleanup category to reveal every candidate."
                            ),
                        systemImage: isExpanded ? "chevron.up" : "chevron.down"
                    ) {
                        toggleExpansion()
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(Color.accentColor)
                    .padding(.top, 10)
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
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                Image(systemName: "sparkles")
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(.green)
                    .frame(width: 36, height: 36)
                    .background(.green.opacity(0.1), in: RoundedRectangle(cornerRadius: 9))
                    .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: 2) {
                    Text("Finding safe cleanup candidates…")
                        .font(.headline)
                    Text("Measuring only known cache locations without scanning personal folders.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                if let progress = coordinator.scanProgress {
                    Text(progress.fractionCompleted, format: .percent.precision(.fractionLength(0)))
                        .font(.title3.monospacedDigit().weight(.semibold))
                        .contentTransition(.numericText())
                }
            }

            if let progress = coordinator.scanProgress {
                ProgressView(value: progress.fractionCompleted, total: 1)
                    .tint(.green)

                HStack {
                    Text(
                        String(
                            localized: "Checked \(progress.completedRuleCount) of \(progress.totalRuleCount) cleanup locations",
                            comment: "Cleanup scan progress showing completed and total rule counts."
                        )
                    )
                    if let latestRuleTitle = progress.latestRuleTitle {
                        Spacer()
                        Text(latestRuleTitle)
                            .lineLimit(1)
                    }
                }
                .font(.caption)
                .foregroundStyle(.secondary)
            } else {
                ProgressView()
                    .controlSize(.small)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(.green.opacity(0.2))
        }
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
                HStack(spacing: 7) {
                    Text(candidate.title)
                        .font(.subheadline.weight(.medium))
                        .lineLimit(1)
                    Text(
                        candidate.risk == .regenerable
                            ? String(localized: "Safe")
                            : String(localized: "Review")
                    )
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(candidate.risk == .regenerable ? .green : .orange)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(
                            (candidate.risk == .regenerable ? Color.green : Color.orange).opacity(0.1),
                            in: Capsule()
                        )
                }
                if isBlocked {
                    Text(String(localized: "Close \(blockedProcessNames) to clean this item."))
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
        .help(Text(verbatim: "\(candidate.url.path)\n\(candidate.explanation)"))
        .opacity(isBlocked ? 0.68 : 1)
        .accessibilityElement(children: .contain)
    }

    private var blockedProcessNames: String {
        candidate.blockedProcessNames.joined(separator: ", ")
    }
}

private struct CleanupCategoryCard: View {
    let category: CleanupCategory
    let totalSize: Int64
    let candidateCount: Int
    let isSelected: Bool
    let select: () -> Void

    var body: some View {
        Button(action: select) {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Image(systemName: category.systemImageName)
                        .font(.title3)
                        .foregroundStyle(isSelected ? Color.accentColor : .secondary)
                    Spacer()
                    Text(OneDiskFormatters.size(totalSize))
                        .font(.headline)
                        .monospacedDigit()
                }

                Text(category.title)
                    .font(.subheadline.weight(.semibold))

                Text(
                    String(
                        localized: "\(candidateCount) items",
                        comment: "Cleanup category card candidate count."
                    )
                )
                .font(.caption)
                .foregroundStyle(.secondary)
            }
            .padding(14)
            .frame(maxWidth: .infinity, minHeight: 104, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .background(
            isSelected ? Color.accentColor.opacity(0.09) : Color(nsColor: .controlBackgroundColor),
            in: RoundedRectangle(cornerRadius: 13, style: .continuous)
        )
        .overlay {
            RoundedRectangle(cornerRadius: 13, style: .continuous)
                .stroke(
                    isSelected ? Color.accentColor.opacity(0.55) : Color(nsColor: .separatorColor).opacity(0.5),
                    lineWidth: isSelected ? 1.5 : 1
                )
        }
        .accessibilityLabel(category.title)
        .accessibilityValue(
            String(
                localized: "\(candidateCount) items, \(OneDiskFormatters.size(totalSize))",
                comment: "Cleanup category card accessibility value."
            )
        )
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
