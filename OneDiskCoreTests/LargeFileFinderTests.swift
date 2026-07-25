import Foundation
import XCTest
@testable import OneDiskCore

final class LargeFileFinderTests: XCTestCase {
    func testRecordsRanksFilesAndPackagesWithoutRepeatingDirectories() {
        let video = makeTestFileNode(
            id: "/scan/Movies/movie.mov",
            name: "movie.mov",
            size: 900
        )
        let archive = makeTestFileNode(
            id: "/scan/Downloads/archive.zip",
            name: "archive.zip",
            size: 700
        )
        let packageChild = makeTestFileNode(
            id: "/scan/Apps/Example.app/Contents/data.bin",
            name: "data.bin",
            size: 600
        )
        let package = makeTestDirectoryNode(
            id: "/scan/Apps/Example.app",
            name: "Example.app",
            children: [packageChild],
            isPackage: true
        )
        let movies = makeTestDirectoryNode(
            id: "/scan/Movies",
            name: "Movies",
            children: [video]
        )
        let downloads = makeTestDirectoryNode(
            id: "/scan/Downloads",
            name: "Downloads",
            children: [archive]
        )
        let apps = makeTestDirectoryNode(
            id: "/scan/Apps",
            name: "Apps",
            children: [package]
        )
        let root = makeTestDirectoryNode(
            id: "/scan",
            name: "scan",
            children: [movies, downloads, apps]
        )
        let store = FileTreeStore(
            root: root,
            childrenByID: [
                root.id: [movies, downloads, apps],
                movies.id: [video],
                downloads.id: [archive],
                apps.id: [package],
            ]
        )
        let snapshot = makeTestSnapshot(root: root, store: store)

        let records = LargeFileFinder.records(
            in: snapshot,
            minimumAllocatedSize: 500
        )

        XCTAssertEqual(records.map(\.node.name), ["movie.mov", "archive.zip", "Example.app"])
        XCTAssertEqual(records.map(\.category), [.video, .archives, .applications])
        XCTAssertFalse(records.contains { $0.node.name == "Movies" })
        XCTAssertFalse(records.contains { $0.node.name == "data.bin" })
    }

    func testRecordsHonorsThresholdLimitAndDeveloperClassification() {
        let nodeModules = makeTestFileNode(
            id: "/scan/project/node_modules/cache.bin",
            name: "cache.bin",
            size: 800
        )
        let database = makeTestFileNode(
            id: "/scan/data.sqlite",
            name: "data.sqlite",
            size: 700
        )
        let small = makeTestFileNode(
            id: "/scan/small.iso",
            name: "small.iso",
            size: 99
        )
        let root = makeTestDirectoryNode(
            id: "/scan",
            name: "scan",
            children: [database, nodeModules, small]
        )
        let store = FileTreeStore(
            root: root,
            childrenByID: [
                root.id: [database, nodeModules, small],
            ]
        )
        let snapshot = makeTestSnapshot(root: root, store: store)

        let records = LargeFileFinder.records(
            in: snapshot,
            minimumAllocatedSize: 100,
            limit: 1
        )

        XCTAssertEqual(records.count, 1)
        XCTAssertEqual(records.first?.node.name, "cache.bin")
        XCTAssertEqual(records.first?.category, .developerArtifacts)
    }
}
