import AppKit
import Foundation

@MainActor
enum ReportActionController {
    static func copy(_ report: String) {
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(report, forType: .string)
    }

    static func export(_ report: String, format: ReportFormat) async {
        guard let url = await destinationURL(format: format) else { return }
        do {
            try report.write(to: url, atomically: true, encoding: .utf8)
        } catch {
            NSAlert(error: error).runModal()
        }
    }

    static func openInCodex(_ report: String) {
        copy(report)
        let workspace = NSWorkspace.shared
        let candidates = [
            workspace.urlForApplication(withBundleIdentifier: "com.openai.codex"),
            URL(filePath: "/Applications/ChatGPT.app", directoryHint: .isDirectory),
        ]
        guard let appURL = candidates.compactMap({ $0 }).first(where: {
            FileManager.default.fileExists(atPath: $0.path)
        }) else {
            let alert = NSAlert()
            alert.messageText = String(localized: "Codex was not found")
            alert.informativeText = String(
                localized: "The report was copied. Open Codex and paste it into a task."
            )
            alert.runModal()
            return
        }
        workspace.openApplication(
            at: appURL,
            configuration: NSWorkspace.OpenConfiguration()
        )
    }

    private static func destinationURL(format: ReportFormat) async -> URL? {
        await withCheckedContinuation { continuation in
            let panel = NSSavePanel()
            panel.nameFieldStringValue = "OneDisk-Report.\(format.rawValue)"
            panel.canCreateDirectories = true
            panel.begin { response in
                continuation.resume(returning: response == .OK ? panel.url : nil)
            }
        }
    }
}
