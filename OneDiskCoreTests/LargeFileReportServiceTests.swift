import Foundation
import XCTest
@testable import OneDiskCore

final class LargeFileReportServiceTests: XCTestCase {
    func testReportIncludesRankingThresholdAndSafetyBoundary() {
        let file = makeTestFileNode(
            id: "/scan/Downloads/archive.zip",
            name: "archive.zip",
            size: 700,
            lastModified: Date(timeIntervalSince1970: 1_700_000_000)
        )
        let root = makeTestDirectoryNode(
            id: "/scan",
            name: "scan",
            children: [file]
        )
        let store = FileTreeStore(
            root: root,
            childrenByID: [root.id: [file]]
        )
        let snapshot = makeTestSnapshot(root: root, store: store)
        let report = LargeFileReportService.markdown(
            snapshot: snapshot,
            records: [LargeFileRecord(node: file, category: .archives)],
            minimumAllocatedSize: 500,
            redactHomePath: false
        )

        XCTAssertTrue(report.contains("# OneDisk 大文件报告"))
        XCTAssertTrue(report.contains("archive.zip"))
        XCTAssertTrue(report.contains("压缩包与安装包") || report.contains("Archives & Installers"))
        XCTAssertTrue(report.contains("不会自动删除文件"))
        XCTAssertTrue(report.contains("已分配空间"))
    }
}
