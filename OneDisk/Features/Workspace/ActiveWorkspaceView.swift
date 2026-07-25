import SwiftUI

struct ActiveWorkspaceView: View {
    @EnvironmentObject private var appModel: AppModel

    let scanState: ScanCoordinator
    @ObservedObject var navigation: WorkspaceNavigationModel

    let snapshot: ScanSnapshot
    let focusNode: FileNodeRecord
    @FocusState.Binding var focusedWorkspaceTarget: WorkspaceFocusTarget?
    @Binding var visualizationMode: ScanVisualizationMode
    let maxRenderedDepth: Int
    let showFreeSpaceInDiskMaps: Bool
    let discardPileHiddenNodeIDs: Set<FileNodeRecord.ID>
    let fullDiskAccessStatus: FullDiskAccessStatus
    let freeSpaceAvailableCapacity: (ScanSnapshot, FileNodeRecord) -> Int64?
    let actions: WorkspaceActions

    // Dismissal is scoped to a single target scan: transformed snapshots keep it hidden.
    @State private var dismissedWarningsScanScope: WarningDismissalScope?
    @StateObject private var visualizationFilter = DiskMapVisualizationFilterModel()
    @AppStorage("storageLayoutMode") private var storageLayoutMode = StorageLayoutMode.focused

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
                storageLayoutMode: $storageLayoutMode,
                visualizationMode: $visualizationMode,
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
            CleanupWorkspaceView()
        case .largeFiles:
            LargeFilesWorkspaceView(
                snapshot: snapshot,
                isScanning: scanState.isScanning,
                scanProgress: scanState.progress,
                selectedTarget: scanState.selectedTarget,
                startupDiskTarget: nil,
                actions: actions
            )
        }
    }

    private var storageWorkspace: some View {
        Group {
            switch storageLayoutMode {
            case .focused:
                focusedStorageWorkspace
            case .classic:
                classicStorageWorkspace
            }
        }
    }

    private var focusedStorageWorkspace: some View {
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
                focusedChartContent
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
    private var focusedChartContent: some View {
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
            StorageLayoutMode.focused.rawValue,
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

    private var classicStorageWorkspace: some View {
        WorkspaceSplitView(topMinHeight: 260, bottomMinHeight: 200) {
            classicChartContent
        } bottom: {
            classicContentsPane
        }
    }

    @ViewBuilder
    private var classicChartContent: some View {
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
            StorageLayoutMode.classic.rawValue,
            String(maxRenderedDepth),
            visualizationInput.layoutIDComponent
        ].joined(separator: "|")

        Group {
            switch visualizationMode {
            case .sunburst:
                SunburstChartView(
                    rootNode: visualizationInput.rootNode,
                    parentNode: visualizationParentNode(for: visualizationInput),
                    treeStore: visualizationInput.treeStore,
                    snapshotID: snapshot.id,
                    activeTarget: scanState.selectedTarget,
                    trashSafetyPolicy: scanState.trashSafetyPolicy,
                    snapshotSource: scanState.snapshotSource,
                    focusedWorkspaceTarget: $focusedWorkspaceTarget,
                    selectedNodeID: navigation.selectedNodeID,
                    selectedAncestorIDs: navigation.selectedAncestorIDs,
                    depthLimit: maxRenderedDepth,
                    layoutID: layoutID,
                    isInputPending: isVisualizationInputPending,
                    onSelect: actions.selectNode,
                    onZoom: actions.selectAndFocusNode,
                    onSegmentClick: actions.recordSunburstSegmentClick,
                    onNavigateToParent: actions.navigateToParent,
                    onDiscardPileDragActiveChange: actions.setDiscardPileDragActive
                )
            case .treemap:
                TreemapChartView(
                    rootNode: visualizationInput.rootNode,
                    treeStore: visualizationInput.treeStore,
                    snapshotID: snapshot.id,
                    activeTarget: scanState.selectedTarget,
                    trashSafetyPolicy: scanState.trashSafetyPolicy,
                    snapshotSource: scanState.snapshotSource,
                    focusedWorkspaceTarget: $focusedWorkspaceTarget,
                    selectedNodeID: navigation.selectedNodeID,
                    depthLimit: maxRenderedDepth,
                    layoutID: layoutID,
                    isInputPending: isVisualizationInputPending,
                    onSelect: actions.selectNode,
                    onZoom: actions.selectAndFocusNode,
                    onDiscardPileDragActiveChange: actions.setDiscardPileDragActive
                )
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .onChange(of: filterRequest, initial: true) { _, request in
            visualizationFilter.update(
                baseInput: baseVisualizationInput,
                request: request
            )
        }
    }

    private var classicContentsPane: some View {
        VStack(spacing: 0) {
            FileBrowserTableView(
                scanState: scanState,
                navigation: navigation,
                focusedWorkspaceTarget: $focusedWorkspaceTarget,
                hiddenNodeIDs: discardPileHiddenNodeIDs,
                actions: fileBrowserActions
            )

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

    private func visualizationParentNode(for input: DiskMapVisualizationInput) -> FileNodeRecord? {
        guard input.rootNode.id == focusNode.id else { return nil }
        return input.treeStore.parent(of: input.rootNode.id)
    }

    private var fileBrowserActions: FileBrowserActions {
        FileBrowserActions(
            selectNode: actions.selectNodeImmediately,
            selectNodeAfterViewUpdate: actions.selectNode,
            selectNodes: actions.selectNodesImmediately,
            selectNodesAfterViewUpdate: actions.selectNodes,
            expandSummarizedNode: actions.expandSummarizedNode,
            zoomIntoSelection: actions.zoomIntoSelection,
            rescanFolder: actions.rescanFolder,
            selectedFileActions: actions.selectedFileActions,
            bulkFileActions: actions.bulkFileActions,
            setDiscardPileDragActiveAfterThreshold: actions.setDiscardPileDragActiveAfterThreshold
        )
    }
}

private struct WarningDismissalScope: Equatable {
    let targetID: String
    let startedAt: Date
}
