import Foundation

nonisolated enum CleanupReportService {
    static func markdown(
        report: CleanupScanReport,
        selectedCandidateIDs: Set<CleanupCandidate.ID>,
        blockedCandidateIDs: Set<CleanupCandidate.ID>,
        receipt: CleanupExecutionReceipt?,
        redactHomePath: Bool
    ) -> String {
        let home = FileManager.default.homeDirectoryForCurrentUser.standardizedFileURL.path
        let displayPath: (String) -> String = { value in
            guard redactHomePath, value.hasPrefix(home) else { return value }
            return "~" + value.dropFirst(home.count)
        }
        let selected = report.candidates.filter { selectedCandidateIDs.contains($0.id) }
        let selectedSize = selected.reduce(into: Int64(0)) { $0 += $1.allocatedSize }

        var lines = [
            "# OneDisk 安全清理报告",
            "",
            "- 扫描时间：\(formattedDate(report.scannedAt))",
            "- 可信候选：\(report.candidates.count.formatted()) 项",
            "- 当前选择：\(selected.count.formatted()) 项，估算 \(OneDiskFormatters.size(selectedSize))",
            "- 测量不完整：\(report.issues.count.formatted()) 项",
            "",
            "## 可再生成缓存",
            "",
        ]
        appendCandidates(
            report.regenerableCandidates,
            selectedCandidateIDs: selectedCandidateIDs,
            blockedCandidateIDs: blockedCandidateIDs,
            displayPath: displayPath,
            to: &lines
        )

        lines.append(contentsOf: ["", "## 需要确认的候选", ""])
        appendCandidates(
            report.reviewCandidates,
            selectedCandidateIDs: selectedCandidateIDs,
            blockedCandidateIDs: blockedCandidateIDs,
            displayPath: displayPath,
            to: &lines
        )

        lines.append(contentsOf: ["", "## 保护项目", ""])
        for rule in report.protectedRules {
            lines.append("- **\(rule.title)**：\(rule.explanation)")
        }

        if !report.issues.isEmpty {
            lines.append(contentsOf: ["", "## 证据不足 / 跳过", ""])
            for issue in report.issues {
                lines.append("- `\(displayPath(issue.path))`：\(issue.message)")
            }
        }

        if let receipt {
            lines.append(contentsOf: ["", "## 最近一次清理回执", ""])
            lines.append("- 已移入废纸篓：\(receipt.movedItemCount.formatted()) 项")
            lines.append("- 名义大小：\(OneDiskFormatters.size(receipt.estimatedMovedSize))")
            if let confirmed = receipt.confirmedAvailableCapacityChange {
                lines.append("- 可用空间复核变化：\(signedSize(confirmed))")
            } else {
                lines.append("- 可用空间复核变化：证据不足")
            }
            for item in receipt.items {
                lines.append("- `\(displayPath(item.candidate.url.path))`：\(statusText(item.status))")
            }
        }

        lines.append(contentsOf: [
            "",
            "## 安全边界",
            "",
            "- 默认选择只来自 OneDisk 明确声明的可再生成规则；通用应用缓存只作为需要确认的逐项候选。",
            "- 执行前重新校验路径边界、文件系统 identity、时间条件和相关运行进程。",
            "- 所有自动清理仅移入 macOS 废纸篓，不做永久删除。",
            "- APFS 克隆、硬链接和可清除空间会使名义大小与实际释放空间不同；以清理后可用空间复核为准。",
            "- Downloads、照片、影片、邮件、消息、应用容器、源码、Archives、模拟器设备和 Codex 会话受保护。",
        ])
        return lines.joined(separator: "\n") + "\n"
    }

    private static func appendCandidates(
        _ candidates: [CleanupCandidate],
        selectedCandidateIDs: Set<CleanupCandidate.ID>,
        blockedCandidateIDs: Set<CleanupCandidate.ID>,
        displayPath: (String) -> String,
        to lines: inout [String]
    ) {
        guard !candidates.isEmpty else {
            lines.append("无。")
            return
        }
        lines.append("| 选择 | 分类 | 状态 | 路径 | 名义大小 | 说明 |")
        lines.append("|---|---|---|---|---:|---|")
        for candidate in candidates {
            let selection = selectedCandidateIDs.contains(candidate.id) ? "是" : "否"
            let state = blockedCandidateIDs.contains(candidate.id)
                ? "相关进程运行中"
                : candidate.risk.title
            lines.append(
                "| \(selection) | \(candidate.category.title) | \(state) | `\(escapedTable(displayPath(candidate.url.path)))` | \(OneDiskFormatters.size(candidate.allocatedSize)) | \(escapedTable(candidate.explanation)) |"
            )
        }
    }

    private static func statusText(_ status: CleanupExecutionStatus) -> String {
        switch status {
        case .movedToTrash:
            return "已移入废纸篓"
        case .skipped(let reason):
            return "跳过：\(reason)"
        case .failed(let reason):
            return "失败：\(reason)"
        }
    }

    private static func formattedDate(_ date: Date) -> String {
        date.formatted(date: .numeric, time: .shortened)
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
