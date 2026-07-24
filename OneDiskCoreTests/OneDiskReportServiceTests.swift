import XCTest
@testable import OneDiskCore

final class OneDiskReportServiceTests: XCTestCase {
    func testReportIncludesGrowthEvidenceAndSafetyBoundary() {
        let oldFile = makeTestFileNode(
            id: "/Users/test/cache.bin",
            name: "cache.bin",
            size: 2_000_000
        )
        let oldRoot = makeTestDirectoryNode(
            id: "/Users/test",
            name: "test",
            children: [oldFile]
        )
        let oldTree = FileTreeStore(
            root: oldRoot,
            childrenByID: [oldRoot.id: [oldFile]]
        )
        let baseline = GrowthSnapshotRecord(
            snapshot: makeTestSnapshot(root: oldRoot, store: oldTree)
        )

        let newFile = makeTestFileNode(
            id: "/Users/test/cache.bin",
            name: "cache.bin",
            size: 4_000_000
        )
        let newRoot = makeTestDirectoryNode(
            id: "/Users/test",
            name: "test",
            children: [newFile]
        )
        let newTree = FileTreeStore(
            root: newRoot,
            childrenByID: [newRoot.id: [newFile]]
        )
        let current = makeTestSnapshot(root: newRoot, store: newTree)
        let growth = GrowthAnalyzer.analyze(snapshot: current, comparedWith: baseline)

        let report = OneDiskReportService.markdown(
            snapshot: current,
            growth: growth,
            cleanupSuggestions: [],
            redactHomePath: false
        )

        XCTAssertTrue(report.contains("# OneDisk 磁盘分析报告"))
        XCTAssertTrue(report.contains("/Users/test/cache.bin"))
        XCTAssertTrue(report.contains("APFS"))
        XCTAssertTrue(report.contains("不会仅凭单次可用空间波动"))
    }
}
