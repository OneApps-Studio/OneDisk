//
//  OneDiskApp.swift
//  OneDisk
//
//  Created by Colin Kim on 4/1/26.
//

import AppKit
import SwiftUI

@main
struct OneDiskApp: App {
    @StateObject private var appModel = AppModel()
    @StateObject private var diskStatus = DiskStatusModel()
    @AppStorage(ScheduledScanController.enabledKey) private var scheduledScanEnabled = false
    @AppStorage(ScheduledScanController.intervalHoursKey) private var scheduledScanIntervalHours = 24
    @AppStorage(MenuBarDisplayStyle.storageKey) private var menuBarDisplayStyle = MenuBarDisplayStyle.compact
    private let issueReportURL = URL(string: "https://github.com/OneApps-Studio/OneDisk/issues/new/choose")

    init() {
        NSWindow.allowsAutomaticWindowTabbing = false
    }

    var body: some Scene {
        Window("OneDisk", id: "main") {
            ContentView()
                .environmentObject(appModel)
                .frame(minWidth: 1180, maxWidth: .infinity, minHeight: 620, maxHeight: .infinity)
        }
        .defaultSize(width: 1480, height: 820)
        .windowResizability(.contentMinSize)
        .commands {
            OneDiskCommands(
                appModel: appModel,
                scanState: appModel.scanState,
                navigation: appModel.navigation
            )

            CommandGroup(after: .help) {
                Button("Report Issue…", systemImage: "flag") {
                    if let issueReportURL {
                        NSWorkspace.shared.open(issueReportURL)
                    }
                }
            }
        }

        Settings {
            SettingsView()
                .environmentObject(appModel)
        }

        MenuBarExtra {
            OneDiskMenuBarView(diskStatus: diskStatus)
                .environmentObject(appModel)
                .onAppear {
                    diskStatus.start()
                }
        } label: {
            HStack(spacing: 4) {
                if menuBarDisplayStyle.showsIcon {
                    Image(systemName: "internaldrive")
                }
                if let text = diskStatus.menuBarText(style: menuBarDisplayStyle) {
                    Text(text)
                        .monospacedDigit()
                }
            }
            .accessibilityLabel(diskStatus.detail)
            .task {
                diskStatus.start()
            }
            .task(id: "\(scheduledScanEnabled)-\(scheduledScanIntervalHours)") {
                await ScheduledScanController.run(
                    appModel: appModel,
                    enabled: scheduledScanEnabled,
                    intervalHours: scheduledScanIntervalHours
                )
            }
        }
        .menuBarExtraStyle(.menu)
    }
}
