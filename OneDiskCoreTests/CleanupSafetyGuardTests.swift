import XCTest
@testable import OneDiskCore

final class CleanupSafetyGuardTests: XCTestCase {
    func testRejectsSIPAndProtectedPaths() {
        let guardUnderTest = CleanupSafetyGuard()

        XCTAssertThrowsError(
            try guardUnderTest.validatePath(URL(filePath: "/System/Library/Caches"))
        ) { error in
            XCTAssertEqual(
                error as? CleanupSafetyGuard.SafetyError,
                .sipProtected("/System/Library/Caches")
            )
        }

        XCTAssertThrowsError(
            try guardUnderTest.validatePath(URL(filePath: "/private/var/db/example"))
        ) { error in
            XCTAssertEqual(
                error as? CleanupSafetyGuard.SafetyError,
                .protectedPath("/private/var/db/example")
            )
        }
    }

    func testAllowsUserCachePath() throws {
        try CleanupSafetyGuard().validatePath(
            URL(filePath: "/Users/test/Library/Caches/example")
        )
    }

    func testRejectsOversizedCandidateBatch() {
        let guardUnderTest = CleanupSafetyGuard(maximumCandidateCount: 2)
        let candidates = [
            URL(filePath: "/Users/test/Library/Caches/a"),
            URL(filePath: "/Users/test/Library/Caches/b"),
            URL(filePath: "/Users/test/Library/Caches/c"),
        ]

        XCTAssertThrowsError(try guardUnderTest.validateCandidates(candidates)) { error in
            XCTAssertEqual(
                error as? CleanupSafetyGuard.SafetyError,
                .tooManyCandidates(3)
            )
        }
    }

    func testCanonicalizesKnownMacOSFirmlinkPrefixes() {
        XCTAssertEqual(
            CleanupSafetyGuard.canonicalizeMacOSFirmlinks("/private/var/log/example"),
            "/var/log/example"
        )
        XCTAssertEqual(
            CleanupSafetyGuard.canonicalizeMacOSFirmlinks("/private/custom/example"),
            "/private/custom/example"
        )
    }
}
