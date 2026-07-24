import XCTest
@testable import OneDiskCore

final class GrowthRecordComparatorTests: XCTestCase {
    func testComparisonExplainsVolumeAndPathGrowthSeparately() throws {
        let gibibyte: Int64 = 1_073_741_824
        let before = record(
            date: Date(timeIntervalSince1970: 100),
            usersSize: 300 * gibibyte,
            cacheSize: 20 * gibibyte,
            available: 150 * gibibyte
        )
        let after = record(
            date: Date(timeIntervalSince1970: 200),
            usersSize: 380 * gibibyte,
            cacheSize: 100 * gibibyte,
            available: 50 * gibibyte
        )

        let comparison = try XCTUnwrap(
            GrowthRecordComparator.compare(
                before: before,
                after: after,
                homeDirectory: URL(filePath: "/Users/test")
            )
        )

        XCTAssertEqual(comparison.scannedSizeChange, 80 * gibibyte)
        XCTAssertEqual(comparison.volumeUsedChange, 100 * gibibyte)
        XCTAssertEqual(
            comparison.directChanges(under: "/", direction: .increase).map(\.path),
            ["/Users"]
        )
        XCTAssertEqual(
            comparison.topContributors(direction: .increase).first?.path,
            "/Users/test/.gradle/caches"
        )
        XCTAssertEqual(comparison.developerCacheGrowth, 80 * gibibyte)
    }

    func testComparisonRejectsDifferentTargetsAndReverseDates() {
        let first = record(date: Date(timeIntervalSince1970: 200), targetPath: "/first")
        let second = record(date: Date(timeIntervalSince1970: 100), targetPath: "/second")

        XCTAssertNil(GrowthRecordComparator.compare(before: first, after: second))
        XCTAssertNil(GrowthRecordComparator.compare(before: first, after: first))
    }

    func testHistoryIndexPrefersStartupDiskAndSortsEachTimeline() {
        let olderRoot = record(date: Date(timeIntervalSince1970: 100))
        let newerRoot = record(date: Date(timeIntervalSince1970: 200))
        let folder = record(
            date: Date(timeIntervalSince1970: 300),
            targetPath: "/Users/test/Downloads"
        )

        let targets = GrowthHistoryIndex.targets(from: [newerRoot, folder, olderRoot])

        XCTAssertEqual(targets.map(\.targetPath), ["/", "/Users/test/Downloads"])
        XCTAssertEqual(targets[0].records.map(\.scannedAt), [
            Date(timeIntervalSince1970: 100),
            Date(timeIntervalSince1970: 200),
        ])
    }

    func testMarkdownReportCarriesEvidenceAndDeveloperCacheSignal() throws {
        let before = record(date: Date(timeIntervalSince1970: 100), cacheSize: 10)
        let after = record(date: Date(timeIntervalSince1970: 200), cacheSize: 30)
        let comparison = try XCTUnwrap(
            GrowthRecordComparator.compare(
                before: before,
                after: after,
                homeDirectory: URL(filePath: "/Users/test")
            )
        )

        let report = GrowthReportService.markdown(comparison: comparison)

        XCTAssertTrue(report.contains("# OneDisk Growth Report"))
        XCTAssertTrue(report.contains("Gradle Build Cache"))
        XCTAssertTrue(report.contains("/Users/test/.gradle/caches"))
        XCTAssertTrue(report.contains("APFS available space"))
    }

    private func record(
        date: Date,
        targetPath: String = "/",
        usersSize: Int64 = 100,
        cacheSize: Int64 = 20,
        available: Int64 = 500
    ) -> GrowthSnapshotRecord {
        let cache = makeTestSummarizedDirectoryNode(
            id: "/Users/test/.gradle/caches",
            name: "caches",
            size: cacheSize
        )
        let gradle = makeTestDirectoryNode(
            id: "/Users/test/.gradle",
            name: ".gradle",
            children: [cache]
        )
        let userOther = makeTestFileNode(
            id: "/Users/test/other",
            name: "other",
            size: max(usersSize - cacheSize, 0)
        )
        let user = makeTestDirectoryNode(
            id: "/Users/test",
            name: "test",
            children: [gradle, userOther]
        )
        let users = makeTestDirectoryNode(
            id: "/Users",
            name: "Users",
            children: [user]
        )
        let root = makeTestDirectoryNode(
            id: "/",
            name: "Macintosh HD",
            children: [users]
        )
        let store = FileTreeStore(
            root: root,
            childrenByID: [
                root.id: [users],
                users.id: [user],
                user.id: [gradle, userOther],
                gradle.id: [cache],
            ]
        )
        let snapshot = ScanSnapshot(
            target: ScanTarget(url: URL(filePath: targetPath), kind: targetPath == "/" ? .volume : .folder),
            treeStore: store,
            startedAt: date.addingTimeInterval(-10),
            finishedAt: date,
            scanWarnings: [],
            aggregateStats: store.aggregateStats,
            isComplete: true,
            volumeCapacity: VolumeCapacitySnapshot(
                totalCapacity: 500 * 1_073_741_824,
                availableCapacity: available
            )
        )
        return GrowthSnapshotRecord(snapshot: snapshot)
    }
}
