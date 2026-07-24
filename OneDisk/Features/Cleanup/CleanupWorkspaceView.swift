import SwiftUI

struct CleanupWorkspaceView: View {
    @EnvironmentObject private var appModel: AppModel

    let scanState: ScanCoordinator
    let actions: WorkspaceActions

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text("Cleanup")
                        .font(.headline)
                    Text("Only reviewed, precisely matched paths are offered. Protected data remains read-only.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 2) {
                    Text("Cleanable")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text(OneDiskFormatters.size(cleanableSize))
                        .font(.title3)
                        .bold()
                        .monospacedDigit()
                }

                Button("Review Cleanup", systemImage: "checklist") {
                    appModel.presentDiscardPileReview()
                }
                .disabled(appModel.discardPileSummary.isEmpty)
            }
            .padding(14)

            Divider()

            if appModel.cleanupSuggestions.isEmpty {
                ContentUnavailableView(
                    "No Cleanup Candidates",
                    systemImage: "checkmark.shield",
                    description: Text("No known cleanup rule matched the current scan. OneDisk will not guess.")
                )
            } else {
                List(appModel.cleanupSuggestions) { suggestion in
                    CleanupSuggestionRow(
                        suggestion: suggestion,
                        select: { actions.selectNodeImmediately(suggestion.nodeID) },
                        add: { appModel.addCleanupSuggestion(suggestion) }
                    )
                    .contextMenu {
                        Button("Reveal in Finder", systemImage: FileNodeAction.revealInFinder.systemImageName) {
                            actions.selectNodeImmediately(suggestion.nodeID)
                            actions.selectedFileActions.revealInFinder()
                        }
                        Button("Copy Path", systemImage: FileNodeAction.copyPath.systemImageName) {
                            actions.selectNodeImmediately(suggestion.nodeID)
                            actions.selectedFileActions.copyPath()
                        }
                        Divider()
                        Button("Add to Cleanup", systemImage: "checklist") {
                            appModel.addCleanupSuggestion(suggestion)
                        }
                        .disabled(!suggestion.canAddToCleanup)
                    }
                }
                .listStyle(.inset)
            }
        }
    }

    private var cleanableSize: Int64 {
        appModel.cleanupSuggestions
            .filter(\.canAddToCleanup)
            .reduce(into: Int64(0)) { $0 += $1.allocatedSize }
    }
}
