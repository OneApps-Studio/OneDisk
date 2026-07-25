import AppKit
import SwiftUI

struct OneDiskMenuBarView: View {
    @Environment(\.openWindow) private var openWindow
    @EnvironmentObject private var appModel: AppModel
    @AppStorage(MenuBarDisplayStyle.storageKey) private var menuBarDisplayStyle = MenuBarDisplayStyle.compact
    @ObservedObject var diskStatus: DiskStatusModel

    var body: some View {
        Text(diskStatus.detail)
            .font(.headline)

        Divider()

        Button("Open OneDisk", systemImage: "macwindow") {
            openMainWindow()
        }

        Button("Rescan", systemImage: "arrow.clockwise") {
            if appModel.scanState.snapshot == nil {
                appModel.startScan(homeTarget)
            } else {
                appModel.rescan()
            }
        }
        .disabled(appModel.scanState.isScanOperationInProgress)

        Button("Scan Home Folder", systemImage: "house") {
            appModel.startScan(homeTarget)
            openMainWindow()
        }
        .disabled(appModel.scanState.isScanOperationInProgress)

        Button("Choose Folder…", systemImage: "folder.badge.plus") {
            appModel.presentOpenPanelAndScan()
            openMainWindow()
        }
        .disabled(appModel.scanState.isScanOperationInProgress)

        Divider()

        Picker("Menu Bar Display", selection: $menuBarDisplayStyle) {
            ForEach(MenuBarDisplayStyle.allCases) { style in
                Text(style.title).tag(style)
            }
        }

        SettingsLink {
            Label("Settings…", systemImage: "gearshape")
        }

        Button("Quit OneDisk", systemImage: "power", role: .destructive) {
            NSApp.terminate(nil)
        }
    }

    private var homeTarget: ScanTarget {
        ScanTarget(
            url: FileManager.default.homeDirectoryForCurrentUser,
            kind: .folder
        )
    }

    private func openMainWindow() {
        openWindow(id: "main")
        NSApp.activate(ignoringOtherApps: true)
    }
}
