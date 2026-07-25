import Foundation

nonisolated enum LargeFileReportService {
    static func markdown(
        snapshot: ScanSnapshot,
        records: [LargeFileRecord],
        minimumAllocatedSize: Int64,
        redactHomePath: Bool
    ) -> String {
        let home = FileManager.default.homeDirectoryForCurrentUser.standardizedFileURL.path
        let displayPath: (String) -> String = { value in
            guard redactHomePath, value.hasPrefix(home) else { return value }
            return "~" + value.dropFirst(home.count)
        }
        let totalSize = records.reduce(into: Int64(0)) { result, record in
            result += record.node.allocatedSize
        }
        var lines = [
            "# OneDisk 大文件报告",
            "",
            "- 扫描位置：`\(displayPath(snapshot.target.url.path))`",
            "- 扫描时间：\(formattedDate(snapshot.finishedAt ?? snapshot.startedAt))",
            "- 大小门槛：\(OneDiskFormatters.size(minimumAllocatedSize))",
            "- 匹配项目：\(records.count.formatted()) 项",
            "- 名义占用合计：\(OneDiskFormatters.size(totalSize))",
            "",
            "## 大文件排行",
            "",
            "| 排名 | 分类 | 路径 | 已分配空间 | 逻辑大小 | 修改时间 |",
            "|---:|---|---|---:|---:|---|",
        ]

        for (offset, record) in records.enumerated() {
            lines.append(
                "| \(offset + 1) | \(record.category.title) | `\(escapedTable(displayPath(record.node.url.path)))` | \(OneDiskFormatters.size(record.node.allocatedSize)) | \(OneDiskFormatters.size(record.node.logicalSize)) | \(formattedDate(record.node.lastModified)) |"
            )
        }
        if records.isEmpty {
            lines.append("| — | — | 没有达到当前门槛的文件 | — | — | — |")
        }

        lines.append(contentsOf: [
            "",
            "## 安全说明",
            "",
            "- 此报告只根据已完成的 OneDisk 扫描排序，不会自动删除文件。",
            "- 大文件可能是个人内容、数据库、备份、应用数据或项目源码；删除前必须逐项确认。",
            "- 已分配空间与逻辑大小可能因 APFS 克隆、稀疏文件和硬链接而不同。",
        ])
        return lines.joined(separator: "\n") + "\n"
    }

    private static func formattedDate(_ date: Date?) -> String {
        guard let date else { return "未知" }
        return date.formatted(date: .numeric, time: .shortened)
    }

    private static func escapedTable(_ value: String) -> String {
        value.replacingOccurrences(of: "|", with: "\\|")
    }
}
