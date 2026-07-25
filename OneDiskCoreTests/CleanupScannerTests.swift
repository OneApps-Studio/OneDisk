import Foundation
import XCTest
@testable import OneDiskCore

final class CleanupScannerTests: XCTestCase {
    func testScanReportsRuleLevelProgressFromStartToCompletion() async throws {
        let fixture = try TemporaryCleanupFixture()
        defer { fixture.remove() }
        let first = fixture.root.appending(path: "first", directoryHint: .isDirectory)
        let second = fixture.root.appending(path: "second", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: first, withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: second, withIntermediateDirectories: true)

        let progressRecorder = CleanupProgressRecorder()
        _ = try await CleanupScanner().scan(
            rules: [
                CleanupRule(
                    id: "first",
                    title: "First",
                    pathTemplate: "~/first",
                    risk: .regenerable,
                    scope: .exact,
                    minimumAgeDays: nil,
                    explanation: "Test data",
                    blockedProcessNames: []
                ),
                CleanupRule(
                    id: "second",
                    title: "Second",
                    pathTemplate: "~/second",
                    risk: .reviewRequired,
                    scope: .exact,
                    minimumAgeDays: nil,
                    explanation: "Test data",
                    blockedProcessNames: []
                ),
            ],
            homeDirectory: fixture.root,
            progressHandler: { progress in
                await progressRecorder.append(progress)
            }
        )

        let updates = await progressRecorder.updates
        XCTAssertEqual(updates.first?.completedRuleCount, 0)
        XCTAssertEqual(updates.first?.totalRuleCount, 2)
        XCTAssertEqual(updates.last?.completedRuleCount, 2)
        XCTAssertEqual(updates.last?.fractionCompleted, 1)
        XCTAssertEqual(Set(updates.compactMap(\.latestRuleTitle)), ["First", "Second"])
    }

    func testExactRuleMeasuresKnownCacheWithoutScanningHome() async throws {
        let fixture = try TemporaryCleanupFixture()
        defer { fixture.remove() }
        let cache = fixture.root.appending(path: "cache", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: cache, withIntermediateDirectories: true)
        try Data(repeating: 0xA5, count: 32 * 1_024).write(to: cache.appending(path: "payload.bin"))

        let report = try await CleanupScanner().scan(
            rules: [
                CleanupRule(
                    id: "test-cache",
                    title: "Test Cache",
                    pathTemplate: "~/cache",
                    risk: .regenerable,
                    scope: .exact,
                    minimumAgeDays: nil,
                    explanation: "Test data",
                    blockedProcessNames: []
                ),
            ],
            homeDirectory: fixture.root
        )

        let candidate = try XCTUnwrap(report.candidates.first)
        XCTAssertEqual(candidate.url.standardizedFileURL, cache.standardizedFileURL)
        XCTAssertGreaterThan(candidate.allocatedSize, 0)
        XCTAssertTrue(candidate.isSelectedByDefault)
        XCTAssertTrue(report.issues.isEmpty)
    }

    func testCandidatePreservesRuleCategory() async throws {
        let fixture = try TemporaryCleanupFixture()
        defer { fixture.remove() }
        let cache = fixture.root.appending(path: "browser-cache", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: cache, withIntermediateDirectories: true)
        try Data(repeating: 0xA5, count: 8 * 1_024).write(to: cache.appending(path: "payload.bin"))

        let report = try await CleanupScanner().scan(
            rules: [
                CleanupRule(
                    id: "browser-cache",
                    title: "Browser Cache",
                    pathTemplate: "~/browser-cache",
                    category: .browserData,
                    risk: .reviewRequired,
                    scope: .exact,
                    minimumAgeDays: nil,
                    explanation: "Test data",
                    blockedProcessNames: []
                ),
            ],
            homeDirectory: fixture.root
        )

        XCTAssertEqual(try XCTUnwrap(report.candidates.first).category, .browserData)
    }

    func testGeneralCacheDiscoveryDoesNotDuplicateTargetedCandidate() async throws {
        let fixture = try TemporaryCleanupFixture()
        defer { fixture.remove() }
        let caches = fixture.root.appending(path: "Library/Caches", directoryHint: .isDirectory)
        let homebrew = caches.appending(path: "Homebrew", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: homebrew, withIntermediateDirectories: true)
        try Data(repeating: 0xA5, count: 8 * 1_024).write(to: homebrew.appending(path: "payload.bin"))

        let report = try await CleanupScanner().scan(
            rules: [
                CleanupRule(
                    id: "user-application-caches",
                    title: "Application Cache",
                    pathTemplate: "~/Library/Caches",
                    category: .applicationCaches,
                    risk: .reviewRequired,
                    scope: .children,
                    minimumAgeDays: nil,
                    explanation: "General cache",
                    blockedProcessNames: []
                ),
                CleanupRule(
                    id: "homebrew-cache",
                    title: "Homebrew Cache",
                    pathTemplate: "~/Library/Caches/Homebrew",
                    category: .developerTools,
                    risk: .regenerable,
                    scope: .exact,
                    minimumAgeDays: nil,
                    explanation: "Targeted cache",
                    blockedProcessNames: []
                ),
            ],
            homeDirectory: fixture.root
        )

        XCTAssertEqual(report.candidates.map(\.ruleID), ["homebrew-cache"])
    }

    func testChildrenRuleOnlyIncludesOldEnoughDirectChildren() async throws {
        let fixture = try TemporaryCleanupFixture()
        defer { fixture.remove() }
        let cache = fixture.root.appending(path: "children", directoryHint: .isDirectory)
        let old = cache.appending(path: "old", directoryHint: .isDirectory)
        let recent = cache.appending(path: "recent", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: old, withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: recent, withIntermediateDirectories: true)
        try Data(repeating: 1, count: 8 * 1_024).write(to: old.appending(path: "old.bin"))
        try Data(repeating: 2, count: 8 * 1_024).write(to: recent.appending(path: "recent.bin"))

        let now = Date(timeIntervalSince1970: 1_800_000_000)
        try FileManager.default.setAttributes(
            [.modificationDate: now.addingTimeInterval(-10 * 86_400)],
            ofItemAtPath: old.path
        )
        try FileManager.default.setAttributes(
            [.modificationDate: now.addingTimeInterval(-1 * 86_400)],
            ofItemAtPath: recent.path
        )

        let report = try await CleanupScanner().scan(
            rules: [
                CleanupRule(
                    id: "old-children",
                    title: "Old Children",
                    pathTemplate: "~/children",
                    risk: .regenerable,
                    scope: .children,
                    minimumAgeDays: 7,
                    explanation: "Test data",
                    blockedProcessNames: []
                ),
            ],
            homeDirectory: fixture.root,
            now: now
        )

        XCTAssertEqual(report.candidates.map(\.url.lastPathComponent), ["old"])
    }

    func testSymbolicLinkCandidateIsSkippedAndReported() async throws {
        let fixture = try TemporaryCleanupFixture()
        defer { fixture.remove() }
        let cache = fixture.root.appending(path: "links", directoryHint: .isDirectory)
        let destination = fixture.root.appending(path: "destination", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: cache, withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: destination, withIntermediateDirectories: true)
        try FileManager.default.createSymbolicLink(
            at: cache.appending(path: "alias"),
            withDestinationURL: destination
        )

        let report = try await CleanupScanner().scan(
            rules: [
                CleanupRule(
                    id: "links",
                    title: "Links",
                    pathTemplate: "~/links",
                    risk: .regenerable,
                    scope: .children,
                    minimumAgeDays: nil,
                    explanation: "Test data",
                    blockedProcessNames: []
                ),
            ],
            homeDirectory: fixture.root
        )

        XCTAssertTrue(report.candidates.isEmpty)
        XCTAssertEqual(report.issues.count, 1)
    }
}

private actor CleanupProgressRecorder {
    private(set) var updates: [CleanupScanProgress] = []

    func append(_ progress: CleanupScanProgress) {
        updates.append(progress)
    }
}

private struct TemporaryCleanupFixture {
    let root: URL

    init() throws {
        root = FileManager.default.temporaryDirectory
            .appending(path: "OneDiskCleanupTests-\(UUID().uuidString)", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
    }

    func remove() {
        try? FileManager.default.removeItem(at: root)
    }
}
