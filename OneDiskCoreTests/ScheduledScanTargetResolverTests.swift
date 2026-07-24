import XCTest
@testable import OneDiskCore

final class ScheduledScanTargetResolverTests: XCTestCase {
    func testResolverUsesSelectedMountedVolume() {
        let root = makeTestTarget("/", kind: .volume)
        let external = makeTestTarget("/Volumes/External", kind: .volume)
        let folder = makeTestTarget("/Users/test")

        let target = ScheduledScanTargetResolver.resolve(
            preferredPath: "/Volumes/External",
            availableTargets: [folder, root, external]
        )

        XCTAssertEqual(target, external)
    }

    func testResolverFallsBackToStartupDiskInsteadOfRecentFolder() {
        let root = makeTestTarget("/", kind: .volume)
        let folder = makeTestTarget("/Users/test/Library/Caches")

        let target = ScheduledScanTargetResolver.resolve(
            preferredPath: "/Volumes/Missing",
            availableTargets: [folder, root]
        )

        XCTAssertEqual(target, root)
    }
}
