import SwiftUI

struct InspectorActionsSection: View {
    let availability: FileNodeActionAvailability
    let canExpandSummarizedSelection: Bool
    let canZoomIntoSelection: Bool
    let fileActions: SelectedFileActions
    let addToDiscardPile: () -> Void
    let expandAction: () -> Void
    let zoomAction: () -> Void

    var body: some View {
        Section("Actions") {
            VStack(alignment: .leading, spacing: 8) {
                if canExpandSummarizedSelection {
                    Button {
                        expandAction()
                    } label: {
                        Label("Expand Fully", systemImage: "arrowshape.turn.up.right.circle.fill")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                } else if canZoomIntoSelection {
                    Button {
                        zoomAction()
                    } label: {
                        Label("Zoom Into Folder", systemImage: "plus.magnifyingglass")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                } else {
                    quickLookButton
                        .buttonStyle(.borderedProminent)
                }

                HStack(spacing: 8) {
                    revealInFinderButton
                    copyPathButton
                }

                Menu {
                    if canExpandSummarizedSelection || canZoomIntoSelection {
                        Button(FileNodeAction.quickLook.title, systemImage: FileNodeAction.quickLook.systemImageName) {
                            fileActions.perform(.quickLook)
                        }
                        .disabled(!FileNodeAction.quickLook.isEnabled(in: availability))
                    }

                    Button(FileNodeAction.open.title, systemImage: FileNodeAction.open.systemImageName) {
                        fileActions.perform(.open)
                    }
                    .disabled(!FileNodeAction.open.isEnabled(in: availability))

                    Button(FileNodeAction.openInTerminal.title, systemImage: FileNodeAction.openInTerminal.systemImageName) {
                        fileActions.perform(.openInTerminal)
                    }
                    .disabled(!FileNodeAction.openInTerminal.isEnabled(in: availability))

                    Divider()

                    Button("Add to Cleanup", systemImage: "checklist") {
                        addToDiscardPile()
                    }
                    .disabled(!availability.canMoveToTrash)

                    Button(
                        FileNodeAction.moveToTrash.title,
                        systemImage: FileNodeAction.moveToTrash.systemImageName,
                        role: .destructive
                    ) {
                        fileActions.perform(.moveToTrash)
                    }
                    .disabled(!FileNodeAction.moveToTrash.isEnabled(in: availability))
                } label: {
                    Label("More Actions", systemImage: "ellipsis.circle")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
            }
            .controlSize(.regular)
        }
    }

    private var quickLookButton: some View {
        Button {
            fileActions.perform(.quickLook)
        } label: {
            Label(FileNodeAction.quickLook.title, systemImage: FileNodeAction.quickLook.systemImageName)
                .frame(maxWidth: .infinity)
        }
        .disabled(!FileNodeAction.quickLook.isEnabled(in: availability))
    }

    private var revealInFinderButton: some View {
        Button {
            fileActions.perform(.revealInFinder)
        } label: {
            Label(FileNodeAction.revealInFinder.title, systemImage: FileNodeAction.revealInFinder.systemImageName)
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(.bordered)
        .disabled(!FileNodeAction.revealInFinder.isEnabled(in: availability))
    }

    private var copyPathButton: some View {
        Button {
            fileActions.perform(.copyPath)
        } label: {
            Label(FileNodeAction.copyPath.title, systemImage: FileNodeAction.copyPath.systemImageName)
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(.bordered)
        .disabled(!FileNodeAction.copyPath.isEnabled(in: availability))
    }
}
