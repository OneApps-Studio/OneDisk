import Foundation

nonisolated enum OneDiskReportService {
    static func markdown(
        snapshot: ScanSnapshot,
        growth: GrowthAnalysis?,
        cleanupSuggestions: [CleanupSuggestion],
        redactHomePath: Bool
    ) -> String {
        let home = FileManager.default.homeDirectoryForCurrentUser.standardizedFileURL.path
        let path: (String) -> String = { value in
            guard redactHomePath, value.hasPrefix(home) else { return value }
            return "~" + value.dropFirst(home.count)
        }
        var lines = [
            "# OneDisk 磁盘分析报告",
            "",
            "- 扫描位置：`\(path(snapshot.target.url.path))`",
            "- 扫描时间：\(formattedDate(snapshot.finishedAt ?? snapshot.startedAt))",
            "- 当前占用：\(OneDiskFormatters.size(snapshot.root.allocatedSize))",
            "- 文件：\(snapshot.aggregateStats.fileCount.formatted())",
            "- 文件夹：\(snapshot.aggregateStats.directoryCount.formatted())",
            "- 扫描警告：\(snapshot.scanWarnings.count.formatted())",
        ]
        if let capacity = snapshot.volumeCapacity {
            lines.append("- 磁盘可用：\(OneDiskFormatters.size(capacity.availableCapacity)) / \(OneDiskFormatters.size(capacity.totalCapacity))")
        }

        lines.append(contentsOf: ["", "## 增长归因", ""])
        if let growth {
            lines.append("- 对比基线：\(formattedDate(growth.baseline.scannedAt))")
            lines.append("- 净变化：\(signedSize(growth.netChange))")
            lines.append("")
            lines.append("| 路径 | 上次 | 当前 | 变化 | 修改时间 | 证据 |")
            lines.append("|---|---:|---:|---:|---|---|")
            for change in growth.changes.prefix(20) {
                lines.append(
                    "| `\(escapedTable(path(change.path)))` | \(OneDiskFormatters.size(change.previousSize)) | \(OneDiskFormatters.size(change.currentSize)) | \(signedSize(change.delta)) | \(formattedDate(change.lastModified)) | \(change.evidence.reportLabel) |"
                )
            }
        } else {
            lines.append("尚无可比较的历史基线。完成下一次扫描后即可生成增长归因。")
        }

        lines.append(contentsOf: ["", "## 清理候选", ""])
        if cleanupSuggestions.isEmpty {
            lines.append("当前扫描范围内没有匹配到 OneDisk 的可信清理规则。")
        } else {
            lines.append("| 风险 | 路径 | 大小 | 说明 |")
            lines.append("|---|---|---:|---|")
            for suggestion in cleanupSuggestions.prefix(30) {
                lines.append(
                    "| \(suggestion.risk.title) | `\(escapedTable(path(suggestion.path)))` | \(OneDiskFormatters.size(suggestion.allocatedSize)) | \(escapedTable(suggestion.explanation)) |"
                )
            }
        }

        lines.append(contentsOf: [
            "",
            "## 安全说明",
            "",
            "- OneDisk 不会仅凭单次可用空间波动推断具体目录增长。",
            "- 普通清理默认进入废纸篓；受保护项目只报告、不删除。",
            "- APFS 克隆和可清除空间的逻辑大小不等于实际可回收物理空间。",
        ])
        return lines.joined(separator: "\n") + "\n"
    }

    private static func formattedDate(_ date: Date?) -> String {
        guard let date else { return "未知" }
        return date.formatted(date: .numeric, time: .shortened)
    }

    private static func signedSize(_ bytes: Int64) -> String {
        if bytes > 0 {
            return "+\(OneDiskFormatters.size(bytes))"
        }
        if bytes < 0 {
            return "−\(OneDiskFormatters.size(abs(bytes)))"
        }
        return OneDiskFormatters.size(0)
    }

    private static func escapedTable(_ value: String) -> String {
        value.replacingOccurrences(of: "|", with: "\\|")
    }
}
