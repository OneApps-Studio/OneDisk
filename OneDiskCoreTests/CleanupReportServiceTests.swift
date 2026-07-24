import Foundation
import XCTest
@testable import OneDiskCore

final class CleanupReportServiceTests: XCTestCase {
    func testMarkdownSeparatesSelectedBlockedProtectedAndEvidenceIssues() {
        let selected = candidate(id: "selected", path: "/Users/test/cache", risk: .regenerable)
        let blocked = candidate(id: "blocked", path: "/Users/test/browser", risk: .reviewRequired)
        let protectedRule = CleanupRule(
            id: "downloads",
            title: "Downloads",
            pathTemplate: "~/Downloads",
            risk: .protected,
            scope: .exact,
            minimumAgeDays: nil,
            explanation: "Protected personal data.",
            blockedProcessNames: []
        )
        let report = CleanupScanReport(
            scannedAt: Date(timeIntervalSince1970: 1_800_000_000),
            candidates: [selected, blocked],
            issues: [
                CleanupScanIssue(
                    id: "issue",
                    ruleID: "test",
                    path: "/Users/test/unreadable",
                    message: "Permission denied"
                ),
            ],
            protectedRules: [protectedRule]
        )

        let markdown = CleanupReportService.markdown(
            report: report,
            selectedCandidateIDs: [selected.id],
            blockedCandidateIDs: [blocked.id],
            receipt: nil,
            redactHomePath: false
        )

        XCTAssertTrue(markdown.contains("# OneDisk 安全清理报告"))
        XCTAssertTrue(markdown.contains("`/Users/test/cache`"))
        XCTAssertTrue(markdown.contains("相关进程运行中"))
        XCTAssertTrue(markdown.contains("Protected personal data."))
        XCTAssertTrue(markdown.contains("Permission denied"))
        XCTAssertTrue(markdown.contains("仅移入 macOS 废纸篓"))
    }

    private func candidate(id: String, path: String, risk: CleanupRisk) -> CleanupCandidate {
        let url = URL(filePath: path)
        return CleanupCandidate(
            id: id,
            ruleID: id,
            ruleTitle: id,
            url: url,
            title: id,
            allocatedSize: 4_096,
            lastModified: .distantPast,
            fileIdentity: FileIdentity(device: 1, inode: UInt64(id.utf8.count)),
            risk: risk,
            explanation: "Explanation",
            blockedProcessNames: [],
            ruleRootURL: url,
            ruleScope: .exact,
            minimumAgeDays: nil
        )
    }
}
