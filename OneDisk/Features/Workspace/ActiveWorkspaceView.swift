import SwiftUI

struct ActiveWorkspaceView: View {
    @EnvironmentObject private var appModel: AppModel

    let scanState: ScanCoordinator
    @ObservedObject var navigation: WorkspaceNavigationModel

    let snapshot: ScanSnapshot
    let focusNode: FileNodeRecord
    @FocusState.Binding var focusedWorkspaceTarget: WorkspaceFocusTarget?
    let visualizationMode: ScanVisualizationMode
    let maxRenderedDepth: Int
    let showFreeSpaceInDiskMaps: Bool
    let discardPileHiddenNodeIDs: Set<FileNodeRecord.ID>
    let fullDiskAccessStatus: FullDiskAccessStatus
    let freeSpaceAvailableCapacity: (ScanSnapshot, FileNodeRecord) -> Int64?
    let actions: WorkspaceActions

    // Dismissal is scoped to a single target scan: transformed snapshots keep it hidden.
    @State private var dismissedWarningsScanScope: WarningDismissalScope?
    @StateObject private var visualizationFilter = DiskMapVisualizationFilterModel()

    private var shouldSuggestFullDiskAccess: Bool {
        PermissionAdvisor.shouldSuggestFullDiskAccess(
            for: snapshot,
            fullDiskAccessStatus: fullDiskAccessStatus
        )
    }

    var body: some View {
        VStack(spacing: 0) {
            WorkspaceHeaderView(
                navigation: navigation,
                snapshot: snapshot,
                focusNode: focusNode,
                actions: actions
            )

            Divider()

            workspaceContent
        }
    }

    @ViewBuilder
    private var workspaceContent: some View {
        switch appModel.workspaceMode {
        case .storage:
            storageWorkspace
        case .growth:
            GrowthWorkspaceView(
                scanState: scanState,
                navigation: navigation,
                snapshot: snapshot,
                focusNode: focusNode,
                focusedWorkspaceTarget: $focusedWorkspaceTarget,
                actions: actions
            )
        case .cleanup:
            CleanupWorkspaceView(scanState: scanState, actions: actions)
        }
    }

    private var storageWorkspace: some View {
        HStack(spacing: 0) {
            FolderListView(
                scanState: scanState,
                navigation: navigation,
                focusNode: focusNode,
                hiddenNodeIDs: discardPileHiddenNodeIDs,
                actions: actions
            )

            Divider()

            VStack(spacing: 0) {
                chartContent
                    .frame(maxWidth: .infinity, maxHeight: .infinity)

                if showsWarningFooter {
                    Divider()
                    WarningFooter(
                        warnings: snapshot.scanWarnings,
                        fullDiskAccessStatus: fullDiskAccessStatus,
                        shouldSuggestFullDiskAccess: shouldSuggestFullDiskAccess,
                        actions: actions,
                        onDismiss: { dismissedWarningsScanScope = warningDismissalScope }
                    )
                }
            }
        }
    }

    @ViewBuilder
    private var chartContent: some View {
        let baseVisualizationInput = diskMapVisualizationInput
        let filterRequest = DiskMapVisualizationFilterRequest(
            baseInput: baseVisualizationInput,
            snapshotID: snapshot.id,
            focusNodeID: focusNode.id,
            hiddenNodeIDs: discardPileHiddenNodeIDs
        )
        let visualizationInput = visualizationFilter.input(
            baseInput: baseVisualizationInput,
            request: filterRequest
        )
        let isVisualizationInputPending = visualizationFilter.isFiltering
            || visualizationFilter.isInputPending(for: filterRequest)

        let layoutID = [
            snapshot.id.uuidString,
            focusNode.id,
            visualizationInput.rootNode.id,
            visualizationInput.treeContentID.uuidString,
            "1",
            visualizationInput.layoutIDComponent
        ].joined(separator: "|")

        TreemapChartView(
            rootNode: visualizationInput.rootNode,
            treeStore: visualizationInput.treeStore,
            snapshotID: snapshot.id,
            activeTarget: scanState.selectedTarget,
            trashSafetyPolicy: scanState.trashSafetyPolicy,
            snapshotSource: scanState.snapshotSource,
            focusedWorkspaceTarget: $focusedWorkspaceTarget,
            selectedNodeID: navigation.selectedNodeID,
            depthLimit: 1,
            layoutID: layoutID,
            isInputPending: isVisualizationInputPending,
            onSelect: actions.selectNode,
            onZoom: actions.selectAndFocusNode,
            onDiscardPileDragActiveChange: actions.setDiscardPileDragActive
        )
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .onChange(of: filterRequest, initial: true) { _, request in
            visualizationFilter.update(
                baseInput: baseVisualizationInput,
                request: request
            )
        }
    }

    private var showsWarningFooter: Bool {
        !snapshot.scanWarnings.isEmpty && dismissedWarningsScanScope != warningDismissalScope
    }

    private var warningDismissalScope: WarningDismissalScope {
        WarningDismissalScope(targetID: snapshot.target.id, startedAt: snapshot.startedAt)
    }

    private var diskMapVisualizationInput: DiskMapVisualizationInput {
        DiskMapFreeSpaceVisualization.input(
            snapshot: snapshot,
            focusNode: focusNode,
            showFreeSpace: showFreeSpaceInDiskMaps,
            availableCapacity: freeSpaceAvailableCapacity(snapshot, focusNode)
        )
    }

}

private struct WarningDismissalScope: Equatable {
    let targetID: String
    let startedAt: Date
}
