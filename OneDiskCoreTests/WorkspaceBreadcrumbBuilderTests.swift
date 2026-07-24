import XCTest
@testable import OneDiskCore

final class WorkspaceBreadcrumbBuilderTests: XCTestCase {
    func testFolderScanIncludesPhysicalAncestorsBeforeScannedTree() {
        let target = ScanTarget(
            url: URL(filePath: "/Users/example", directoryHint: .isDirectory),
            kind: .folder
        )
        let home = makeTestDirectoryNode(
            id: "/Users/example",
            name: "example",
            children: []
        )
        let library = makeTestDirectoryNode(
            id: "/Users/example/Library",
            name: "Library",
            children: []
        )

        let segments = WorkspaceBreadcrumbBuilder.segments(
            target: target,
            nodes: [home, library],
            volumeResolver: { _ in URL(filePath: "/", directoryHint: .isDirectory) },
            displayNameResolver: { $0.path == "/" ? "Macintosh HD" : $0.lastPathComponent }
        )

        XCTAssertEqual(
            segments.map(\.title),
            ["Macintosh HD", "Users", "example", "Library"]
        )
        XCTAssertNil(segments[1].nodeID)
        XCTAssertEqual(segments[2].nodeID, home.id)
        XCTAssertEqual(segments[3].nodeID, library.id)
    }

    func testExternalVolumeUsesMountedVolumeAsBreadcrumbRoot() {
        let volume = URL(filePath: "/Volumes/Work", directoryHint: .isDirectory)
        let target = ScanTarget(
            url: volume.appending(path: "Projects", directoryHint: .isDirectory),
            kind: .folder
        )
        let projects = makeTestDirectoryNode(
            id: "/Volumes/Work/Projects",
            name: "Projects",
            children: []
        )

        let segments = WorkspaceBreadcrumbBuilder.segments(
            target: target,
            nodes: [projects],
            volumeResolver: { _ in volume },
            displayNameResolver: { $0.path == volume.path ? "Work" : $0.lastPathComponent }
        )

        XCTAssertEqual(segments.map(\.title), ["Work", "Projects"])
        XCTAssertTrue(segments[0].isVolumeRoot)
        XCTAssertEqual(segments[1].nodeID, projects.id)
    }
}
