import SwiftUI

struct GrowthWorkspaceView: View {
    @EnvironmentObject private var appModel: AppModel
    @State private var direction: GrowthDirection = .increase

    let scanState: ScanCoordinator
    @ObservedObject var navigation: WorkspaceNavigationModel
    let snapshot: ScanSnapshot
    let focusNode: FileNodeRecord
    @FocusState.Binding var focusedWorkspaceTarget: WorkspaceFocusTarget?
    let actions: WorkspaceActions

    var body: some View {
        VStack(spacing: 0) {
            GrowthHistoryBar(
                records: appModel.growthRecords,
                selectedID: appModel.selectedGrowthBaselineID,
                select: appModel.setGrowthBaseline
            )

            Divider()

            HStack {
                Picker("Change", selection: $direction) {
                    ForEach(GrowthDirection.allCases) { direction in
                        Text(direction.title).tag(direction)
                    }
                }
                .pickerStyle(.segmented)
                .frame(maxWidth: 240)

                Spacer()

                if let analysis = appModel.growthAnalysis {
                    Text("Net Change")
                        .foregroundStyle(.secondary)
                    Text(signedSize(analysis.netChange))
                        .monospacedDigit()
                        .bold()
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 9)

            Divider()

            if let analysis = appModel.growthAnalysis {
                if direction == .increase {
                    increaseContent(analysis)
                } else {
                    decreaseContent(analysis)
                }
            } else {
                ContentUnavailableView(
                    "No History Yet",
                    systemImage: "clock.arrow.circlepath",
                    description: Text("OneDisk saves one successful baseline per day. Run another scan on a later day to see what changed.")
                )
            }
        }
    }

    private func increaseContent(_ analysis: GrowthAnalysis) -> some View {
        let children = analysis.growthTreeStore
            .children(of: focusNode.id)
            .filter { $0.allocatedSize > 0 }

        return HStack(spacing: 0) {
            GrowthListView(
                nodes: children,
                deltaByPath: analysis.deltaByPath,
                select: actions.selectNodeImmediately,
                enter: actions.selectAndFocusNode
            )
            .frame(minWidth: 280, idealWidth: 330, maxWidth: 390)

            Divider()

            if analysis.positiveChangeTotal > 0 {
                TreemapChartView(
                    rootNode: analysis.growthTreeStore.node(id: focusNode.id) ?? analysis.growthTreeStore.root,
                    treeStore: DiskMapTreeStore(analysis.growthTreeStore),
                    snapshotID: snapshot.id,
                    activeTarget: scanState.selectedTarget,
                    trashSafetyPolicy: scanState.trashSafetyPolicy,
                    snapshotSource: scanState.snapshotSource,
                    focusedWorkspaceTarget: $focusedWorkspaceTarget,
                    selectedNodeID: navigation.selectedNodeID,
                    depthLimit: 1,
                    layoutID: "\(snapshot.id)|growth|\(analysis.baseline.id)|\(focusNode.id)",
                    isInputPending: false,
                    onSelect: actions.selectNode,
                    onZoom: actions.selectAndFocusNode,
                    onDiscardPileDragActiveChange: actions.setDiscardPileDragActive
                )
            } else {
                ContentUnavailableView(
                    "No Tracked Size Changes",
                    systemImage: "equal.circle",
                    description: Text("No positive growth was found for this comparison.")
                )
            }
        }
    }

    @ViewBuilder
    private func decreaseContent(_ analysis: GrowthAnalysis) -> some View {
        let decreases = analysis.changes.filter { $0.delta < 0 }

        if decreases.isEmpty {
            ContentUnavailableView(
                "No Decreases",
                systemImage: "arrow.down.right.circle",
                description: Text("No tracked items became smaller for this comparison.")
            )
        } else {
            List(decreases) { change in
                HStack {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(change.name)
                        Text(change.path)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                    Spacer()
                    Text(signedSize(change.delta))
                        .foregroundStyle(.orange)
                        .monospacedDigit()
                }
            }
            .listStyle(.inset)
        }
    }

    private func signedSize(_ bytes: Int64) -> String {
        if bytes > 0 { return "+\(OneDiskFormatters.size(bytes))" }
        if bytes < 0 { return "−\(OneDiskFormatters.size(abs(bytes)))" }
        return OneDiskFormatters.size(0)
    }
}
