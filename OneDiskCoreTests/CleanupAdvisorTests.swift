import XCTest
@testable import OneDiskCore

final class CleanupAdvisorTests: XCTestCase {
    func testAdvisorSeparatesRegenerableAndProtectedPaths() {
        let home = URL(filePath: "/Users/test", directoryHint: .isDirectory)
        let brew = makeTestSummarizedDirectoryNode(
            id: "/Users/test/Library/Caches/Homebrew",
            name: "Homebrew",
            size: 2_000
        )
        let downloads = makeTestSummarizedDirectoryNode(
            id: "/Users/test/Downloads",
            name: "Downloads",
            size: 5_000
        )
        let root = makeTestDirectoryNode(
            id: "/Users/test",
            name: "test",
            children: [brew, downloads]
        )
        let tree = FileTreeStore(
            root: root,
            childrenByID: [root.id: [brew, downloads]]
        )
        let snapshot = makeTestSnapshot(root: root, store: tree)

        let suggestions = CleanupAdvisor.suggestions(
            for: snapshot,
            homeDirectory: home
        )

        let brewSuggestion = suggestions.first { $0.path == brew.id }
        let downloadSuggestion = suggestions.first { $0.path == downloads.id }
        XCTAssertEqual(brewSuggestion?.risk, .regenerable)
        XCTAssertEqual(brewSuggestion?.canAddToCleanup, true)
        XCTAssertEqual(downloadSuggestion?.risk, .protected)
        XCTAssertEqual(downloadSuggestion?.canAddToCleanup, false)
    }

    func testDerivedDataRequiresAgeEvidence() {
        let home = URL(filePath: "/Users/test", directoryHint: .isDirectory)
        let recent = FileNodeRecord(
            id: "/Users/test/Library/Developer/Xcode/DerivedData/App",
            url: URL(filePath: "/Users/test/Library/Developer/Xcode/DerivedData/App"),
            name: "App",
            isDirectory: true,
            isSymbolicLink: false,
            allocatedSize: 1_000,
            logicalSize: 1_000,
            descendantFileCount: 10,
            lastModified: .now,
            isPackage: false,
            isAccessible: true,
            isSelfAccessible: true,
            isSynthetic: false,
            isAutoSummarized: true
        )
        let derivedData = makeTestDirectoryNode(
            id: "/Users/test/Library/Developer/Xcode/DerivedData",
            name: "DerivedData",
            children: [recent]
        )
        let root = makeTestDirectoryNode(
            id: "/Users/test",
            name: "test",
            children: [derivedData]
        )
        let tree = FileTreeStore(
            root: root,
            childrenByID: [
                root.id: [derivedData],
                derivedData.id: [recent],
            ]
        )

        let suggestion = CleanupAdvisor.suggestions(
            for: makeTestSnapshot(root: root, store: tree),
            homeDirectory: home
        ).first { $0.path == recent.id }

        XCTAssertEqual(suggestion?.isOldEnough, false)
        XCTAssertEqual(suggestion?.canAddToCleanup, false)
    }

    func testAdvisorDoesNotOfferSymbolicLinkAsCleanupCandidate() {
        let home = URL(filePath: "/Users/test", directoryHint: .isDirectory)
        let linkedCache = FileNodeRecord(
            id: "/Users/test/Library/Caches/Homebrew",
            url: URL(filePath: "/Users/test/Library/Caches/Homebrew"),
            name: "Homebrew",
            isDirectory: true,
            isSymbolicLink: true,
            allocatedSize: 2_000,
            logicalSize: 2_000,
            descendantFileCount: 10,
            lastModified: .now,
            isPackage: false,
            isAccessible: true,
            isSelfAccessible: true,
            isSynthetic: false,
            isAutoSummarized: true
        )
        let root = makeTestDirectoryNode(
            id: "/Users/test",
            name: "test",
            children: [linkedCache]
        )
        let tree = FileTreeStore(
            root: root,
            childrenByID: [root.id: [linkedCache]]
        )

        let suggestions = CleanupAdvisor.suggestions(
            for: makeTestSnapshot(root: root, store: tree),
            homeDirectory: home
        )

        XCTAssertFalse(suggestions.contains { $0.path == linkedCache.id })
    }
}
