import XCTest
@testable import OneDiskCore

final class GrowthAnalyzerTests: XCTestCase {
    func testAnalysisUsesPathDeltasAndBuildsIndependentGrowthProjection() {
        let mebibyte: Int64 = 1_048_576
        let oldFile = makeTestFileNode(
            id: "/root/cache.bin",
            name: "cache.bin",
            size: 2 * mebibyte
        )
        let oldRoot = makeTestDirectoryNode(
            id: "/root",
            name: "root",
            children: [oldFile]
        )
        let oldStore = FileTreeStore(
            root: oldRoot,
            childrenByID: [oldRoot.id: [oldFile]]
        )
        let baseline = GrowthSnapshotRecord(
            snapshot: makeTestSnapshot(root: oldRoot, store: oldStore)
        )

        let newFile = makeTestFileNode(
            id: "/root/cache.bin",
            name: "cache.bin",
            size: 5 * mebibyte
        )
        let newRoot = makeTestDirectoryNode(
            id: "/root",
            name: "root",
            children: [newFile]
        )
        let newStore = FileTreeStore(
            root: newRoot,
            childrenByID: [newRoot.id: [newFile]]
        )
        let current = makeTestSnapshot(root: newRoot, store: newStore)

        let analysis = GrowthAnalyzer.analyze(snapshot: current, comparedWith: baseline)

        XCTAssertEqual(analysis.netChange, 3 * mebibyte)
        XCTAssertEqual(analysis.deltaByPath["/root/cache.bin"], 3 * mebibyte)
        XCTAssertEqual(
            analysis.growthTreeStore.node(id: "/root/cache.bin")?.allocatedSize,
            3 * mebibyte
        )
        XCTAssertEqual(analysis.positiveChangeTotal, 3 * mebibyte)
    }

    func testSubMegabyteFilesAreNotMisreportedAsEntirelyNew() {
        let oldFile = makeTestFileNode(id: "/root/tiny", name: "tiny", size: 100)
        let oldRoot = makeTestDirectoryNode(id: "/root", name: "root", children: [oldFile])
        let oldStore = FileTreeStore(
            root: oldRoot,
            childrenByID: [oldRoot.id: [oldFile]]
        )
        let baseline = GrowthSnapshotRecord(
            snapshot: makeTestSnapshot(root: oldRoot, store: oldStore)
        )

        let newFile = makeTestFileNode(id: "/root/tiny", name: "tiny", size: 200)
        let newRoot = makeTestDirectoryNode(id: "/root", name: "root", children: [newFile])
        let newStore = FileTreeStore(
            root: newRoot,
            childrenByID: [newRoot.id: [newFile]]
        )
        let analysis = GrowthAnalyzer.analyze(
            snapshot: makeTestSnapshot(root: newRoot, store: newStore),
            comparedWith: baseline
        )

        XCTAssertNil(analysis.deltaByPath["/root/tiny"])
        XCTAssertEqual(analysis.deltaByPath["/root"], 100)
        XCTAssertEqual(
            analysis.growthTreeStore.node(id: "/root/tiny")?.allocatedSize,
            0
        )
    }
}
