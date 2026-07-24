import XCTest
@testable import OneDiskCore

@MainActor
final class GrowthHistoryStoreTests: XCTestCase {
    func testStoreKeepsOneLatestRecordPerDay() async throws {
        let directory = try makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let store = GrowthHistoryStore(rootDirectory: directory)
        let calendar = Calendar(identifier: .gregorian)
        let firstDate = try XCTUnwrap(
            calendar.date(from: DateComponents(year: 2026, month: 7, day: 20, hour: 9))
        )
        let secondDate = try XCTUnwrap(
            calendar.date(from: DateComponents(year: 2026, month: 7, day: 20, hour: 21))
        )

        _ = try await store.save(snapshot(size: 10, date: firstDate))
        let records = try await store.save(snapshot(size: 20, date: secondDate))
        let loaded = try await store.records(for: "/history-root")

        XCTAssertEqual(records.count, 1)
        XCTAssertEqual(records.first?.rootAllocatedSize, 20)
        XCTAssertEqual(loaded.first?.rootAllocatedSize, 20)
    }

    func testImportedSnapshotIsNeverPersisted() async throws {
        let directory = try makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let store = GrowthHistoryStore(rootDirectory: directory)
        let root = makeTestDirectoryNode(id: "/history-root", name: "history-root", children: [])
        let tree = FileTreeStore(root: root)
        let imported = ScanSnapshot(
            target: ScanTarget(url: root.url),
            treeStore: tree,
            startedAt: .now,
            finishedAt: .now,
            scanWarnings: [],
            aggregateStats: tree.aggregateStats,
            isComplete: true,
            source: .imported(
                ImportedSnapshotContext(
                    sourceURL: URL(filePath: "/tmp/import.onediskscan"),
                    pathMode: .absolute,
                    liveActionCapability: .disabled
                )
            )
        )

        let records = try await store.save(imported)
        let contents = try FileManager.default.contentsOfDirectory(atPath: directory.path)
        XCTAssertTrue(records.isEmpty)
        XCTAssertTrue(contents.isEmpty)
    }

    func testAllRecordsLoadsEveryTargetInChronologicalOrder() async throws {
        let directory = try makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let store = GrowthHistoryStore(rootDirectory: directory)
        let later = Date(timeIntervalSince1970: 200)
        let earlier = Date(timeIntervalSince1970: 100)

        _ = try await store.save(snapshot(size: 20, date: later))
        _ = try await store.save(snapshot(size: 10, date: earlier, path: "/other-root"))

        let records = try await store.allRecords()

        XCTAssertEqual(records.map(\.targetPath), ["/other-root", "/history-root"])
    }

    private func snapshot(
        size: Int64,
        date: Date,
        path: String = "/history-root"
    ) -> ScanSnapshot {
        let file = makeTestFileNode(
            id: "\(path)/file",
            name: "file",
            size: size
        )
        let root = makeTestDirectoryNode(
            id: path,
            name: URL(filePath: path).lastPathComponent,
            children: [file]
        )
        let tree = FileTreeStore(
            root: root,
            childrenByID: [root.id: [file]]
        )
        return ScanSnapshot(
            target: ScanTarget(url: root.url),
            treeStore: tree,
            startedAt: date.addingTimeInterval(-10),
            finishedAt: date,
            scanWarnings: [],
            aggregateStats: tree.aggregateStats,
            isComplete: true
        )
    }
}
