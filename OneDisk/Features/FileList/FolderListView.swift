import SwiftUI

struct FolderListView: View {
    let scanState: ScanCoordinator
    @ObservedObject var navigation: WorkspaceNavigationModel
    let focusNode: FileNodeRecord
    let hiddenNodeIDs: Set<FileNodeRecord.ID>
    let actions: WorkspaceActions

    private var nodes: [FileNodeRecord] {
        guard let store = scanState.fileTreeStore else { return [] }
        return store.children(of: focusNode.id).filter { !hiddenNodeIDs.contains($0.id) }
    }

    private var selection: Binding<Set<FileNodeRecord.ID>> {
        Binding(
            get: {
                guard let selected = navigation.selectedNodeID else { return [] }
                return [selected]
            },
            set: { selected in
                actions.selectNodeImmediately(selected.first)
            }
        )
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("Contents")
                    .font(.headline)
                Spacer()
                Text(nodes.count, format: .number)
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 11)

            Divider()

            Table(of: FileNodeRecord.self, selection: selection) {
                TableColumn("Name") { node in
                    Label {
                        Text(node.name)
                            .lineLimit(1)
                    } icon: {
                        Image(systemName: node.systemImageName)
                            .foregroundStyle(node.isDirectory ? Color.accentColor : Color.secondary)
                    }
                }
                .width(min: 150, ideal: 210)

                TableColumn("Allocated") { node in
                    Text(OneDiskFormatters.size(node.allocatedSize))
                        .monospacedDigit()
                }
                .width(min: 86, ideal: 96)
            } rows: {
                ForEach(nodes) { node in
                    TableRow(node)
                }
            }
            .tableStyle(.inset)
            .alternatingRowBackgrounds(.enabled)
            .contextMenu(forSelectionType: FileNodeRecord.ID.self) { selectedIDs in
                if let node = selectedIDs.first.flatMap(nodeWithID) {
                    contextMenu(for: node)
                }
            } primaryAction: { selectedIDs in
                guard let node = selectedIDs.first.flatMap(nodeWithID) else { return }
                if node.isDirectory, scanState.fileTreeStore?.containsChildren(id: node.id) == true {
                    actions.selectAndFocusNode(node.id)
                } else {
                    actions.selectedFileActions.open()
                }
            }
            .accessibilityLabel("Contents")
            .accessibilityHint("Select an item to inspect it. Double-click a folder to enter it.")
        }
        .frame(minWidth: 280, idealWidth: 330, maxWidth: 390)
    }

    private func nodeWithID(_ id: FileNodeRecord.ID) -> FileNodeRecord? {
        scanState.fileTreeStore?.node(id: id)
    }

    @ViewBuilder
    private func contextMenu(for node: FileNodeRecord) -> some View {
        let availability = FileNodeActionAvailability(
            node: node,
            activeTarget: scanState.selectedTarget,
            trashSafetyPolicy: scanState.trashSafetyPolicy,
            snapshotSource: scanState.snapshotSource
        )

        Button(FileNodeAction.quickLook.title, systemImage: FileNodeAction.quickLook.systemImageName) {
            actions.selectNodeImmediately(node.id)
            actions.selectedFileActions.quickLook()
        }
        .disabled(!availability.canPreviewWithQuickLook)

        Button(FileNodeAction.revealInFinder.title, systemImage: FileNodeAction.revealInFinder.systemImageName) {
            actions.selectNodeImmediately(node.id)
            actions.selectedFileActions.revealInFinder()
        }
        .disabled(!availability.canRevealInFinder)

        Button(FileNodeAction.copyPath.title, systemImage: FileNodeAction.copyPath.systemImageName) {
            actions.selectNodeImmediately(node.id)
            actions.selectedFileActions.copyPath()
        }
        .disabled(!availability.canCopyPath)

        Divider()

        Button("Add to Cleanup", systemImage: "checklist") {
            actions.bulkFileActions.addToDiscardPile([node])
        }
        .disabled(!availability.canMoveToTrash)

        Button(FileNodeAction.moveToTrash.title, systemImage: FileNodeAction.moveToTrash.systemImageName, role: .destructive) {
            actions.bulkFileActions.moveToTrash([node])
        }
        .disabled(!availability.canMoveToTrash)
    }
}
