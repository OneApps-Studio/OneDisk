import Foundation

nonisolated enum GrowthReportService {
    static func markdown(
        comparison: GrowthRecordComparison,
        redactHomePath: Bool = false
    ) -> String {
        let pathTransform: (String) -> String = { path in
            guard redactHomePath else { return path }
            let home = FileManager.default.homeDirectoryForCurrentUser.standardizedFileURL.path
            if path == home { return "~" }
            if path.hasPrefix(home + "/") {
                return "~" + path.dropFirst(home.count)
            }
            return path
        }

        var lines = [
            "# OneDisk Growth Report",
            "",
            "- Target: `\(pathTransform(comparison.after.targetPath))`",
            "- Baseline: \(comparison.before.scannedAt.formatted(date: .abbreviated, time: .shortened))",
            "- Latest: \(comparison.after.scannedAt.formatted(date: .abbreviated, time: .shortened))",
            "- Scanned path change: \(signedSize(comparison.scannedSizeChange))",
        ]

        if let volumeUsedChange = comparison.volumeUsedChange {
            lines.append("- APFS used-space change: \(signedSize(volumeUsedChange))")
        } else {
            lines.append("- APFS used-space change: unavailable")
        }

        lines += [
            "",
            "## Top growth",
            "",
        ]
        append(
            comparison.topContributors(direction: .increase, limit: 12),
            to: &lines,
            pathTransform: pathTransform
        )

        lines += [
            "",
            "## Top decreases",
            "",
        ]
        append(
            comparison.topContributors(direction: .decrease, limit: 12),
            to: &lines,
            pathTransform: pathTransform
        )

        lines += [
            "",
            "## Developer cache signals",
            "",
        ]
        if comparison.cleanupInsights.isEmpty {
            lines.append("- No tracked cleanup-catalog path changed in this interval.")
        } else {
            for insight in comparison.cleanupInsights.prefix(12) {
                lines.append(
                    "- \(insight.title): \(signedSize(insight.delta)) — `\(pathTransform(insight.path))`"
                )
            }
        }

        lines += [
            "",
            "## Evidence note",
            "",
            "APFS available space can move because of snapshots and purgeable space. Folder attribution above comes from two completed path snapshots; sparse baselines are marked as limited evidence.",
        ]
        return lines.joined(separator: "\n")
    }

    private static func append(
        _ changes: [GrowthChange],
        to lines: inout [String],
        pathTransform: (String) -> String
    ) {
        if changes.isEmpty {
            lines.append("- No tracked change.")
            return
        }
        for change in changes {
            lines.append(
                "- \(signedSize(change.delta)) — `\(pathTransform(change.path))` "
                    + "(before \(OneDiskFormatters.size(change.previousSize)), "
                    + "after \(OneDiskFormatters.size(change.currentSize)); "
                    + "\(change.evidence.reportLabel))"
            )
        }
    }

    private static func signedSize(_ bytes: Int64) -> String {
        if bytes > 0 { return "+\(OneDiskFormatters.size(bytes))" }
        if bytes < 0 { return "−\(OneDiskFormatters.size(abs(bytes)))" }
        return OneDiskFormatters.size(0)
    }
}
