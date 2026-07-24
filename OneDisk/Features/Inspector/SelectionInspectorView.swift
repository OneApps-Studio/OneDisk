import SwiftUI

struct SelectionInspectorActions {
    let selectNodeAfterViewUpdate: (String?) -> Void
    let selectAndFocusNodeAfterViewUpdate: (String) -> Void
    let expandSummarizedNode: (FileNodeRecord) -> Void
    let zoomIntoSelection: () -> Void
    let selectedFileActions: SelectedFileActions
    let addPrimarySelectionToDiscardPile: () -> Void
    let openFullDiskAccessSettings: () -> Void
}

struct SelectionInspectorView: View {
    @EnvironmentObject private var appModel: AppModel
    @ObservedObject var scanState: ScanCoordinator
    @ObservedObject var navigation: WorkspaceNavigationModel
    let fullDiskAccessStatus: FullDiskAccessStatus
    let actions: SelectionInspectorActions

    var body: some View {
        Group {
            if let node = navigation.selectedNode {
                Form {
                    InspectorSummarySection(node: node)

                    InspectorDetailsSections(
                        node: node,
                        growthDelta: appModel.growthDelta(for: node),
                        activeTarget: scanState.selectedTarget
                    )

                    InspectorActionsSection(
                        availability: selectedActionAvailability,
                        canExpandSummarizedSelection: canExpandSummarizedSelection,
                        canZoomIntoSelection: canZoomIntoSelection,
                        fileActions: actions.selectedFileActions,
                        addToDiscardPile: actions.addPrimarySelectionToDiscardPile,
                        expandAction: { expandSummarizedSelection() },
                        zoomAction: actions.zoomIntoSelection
                    )

                    if !scanWarningsPreview.isEmpty {
                        InspectorWarningsSection(
                            warnings: scanWarningsPreview,
                            shouldSuggestFullDiskAccess: shouldSuggestFullDiskAccess
                        ) {
                            actions.openFullDiskAccessSettings()
                        }
                    }
                }
                .formStyle(.grouped)
            } else {
                InspectorNoSelectionView(
                    scanWarningsPreview: scanWarningsPreview,
                    shouldSuggestFullDiskAccess: shouldSuggestFullDiskAccess
                ) {
                    actions.openFullDiskAccessSettings()
                }
            }
        }
        .background(Color(nsColor: .windowBackgroundColor))
    }

    private var scanWarningsPreview: [ScanWarning] {
        Array((scanState.snapshot?.scanWarnings ?? []).prefix(5))
    }

    private var shouldSuggestFullDiskAccess: Bool {
        PermissionAdvisor.shouldSuggestFullDiskAccess(
            for: scanState.snapshot,
            fullDiskAccessStatus: fullDiskAccessStatus
        )
    }

    private var selectedActionAvailability: FileNodeActionAvailability {
        FileNodeActionAvailability(
            node: navigation.selectedNode,
            activeTarget: scanState.selectedTarget,
            trashSafetyPolicy: scanState.trashSafetyPolicy,
            snapshotSource: scanState.snapshotSource
        )
    }

    private var canExpandSummarizedSelection: Bool {
        navigation.selectedNode?.isAutoSummarized == true
    }

    private var canZoomIntoSelection: Bool {
        navigation.canZoomIntoSelection
    }

    private func expandSummarizedSelection() {
        guard let node = navigation.selectedNode else { return }
        actions.expandSummarizedNode(node)
    }

}
