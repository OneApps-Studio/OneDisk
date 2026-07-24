import Foundation
import XCTest
@testable import OneDiskCore

final class CleanupExecutorTests: XCTestCase {
    func testExecutorMovesIdentityMatchedCandidateToTrashHandler() async throws {
        let identity = FileIdentity(device: 1, inode: 2)
        let candidate = makeCandidate(identity: identity)
        let recorder = CleanupTrashRecorder()
        let executor = CleanupExecutor(
            dependencies: CleanupExecutorDependencies(
                processProbe: { _ in false },
                identityProvider: { _ in identity },
                modificationDateProvider: { _ in .distantPast },
                moveToTrash: { recorder.append($0) }
            )
        )

        let items = await executor.execute(candidates: [candidate])
        let result = try XCTUnwrap(items.first)

        XCTAssertEqual(result.status, .movedToTrash)
        XCTAssertEqual(recorder.urls, [candidate.url])
    }

    func testExecutorRejectsCandidateWhoseIdentityChanged() async throws {
        let candidate = makeCandidate(identity: FileIdentity(device: 1, inode: 2))
        let recorder = CleanupTrashRecorder()
        let executor = CleanupExecutor(
            dependencies: CleanupExecutorDependencies(
                processProbe: { _ in false },
                identityProvider: { _ in FileIdentity(device: 1, inode: 99) },
                modificationDateProvider: { _ in .distantPast },
                moveToTrash: { recorder.append($0) }
            )
        )

        let items = await executor.execute(candidates: [candidate])
        let result = try XCTUnwrap(items.first)

        guard case .failed = result.status else {
            return XCTFail("Expected identity mismatch to fail")
        }
        XCTAssertTrue(recorder.urls.isEmpty)
    }

    func testExecutorRejectsCandidateWhileRelatedProcessRuns() async throws {
        let identity = FileIdentity(device: 1, inode: 2)
        let candidate = makeCandidate(
            identity: identity,
            blockedProcessNames: ["ExampleApp"]
        )
        let recorder = CleanupTrashRecorder()
        let executor = CleanupExecutor(
            dependencies: CleanupExecutorDependencies(
                processProbe: { names in names == ["ExampleApp"] },
                identityProvider: { _ in identity },
                modificationDateProvider: { _ in .distantPast },
                moveToTrash: { recorder.append($0) }
            )
        )

        let items = await executor.execute(candidates: [candidate])
        let result = try XCTUnwrap(items.first)

        guard case .failed(let message) = result.status else {
            return XCTFail("Expected running process to fail")
        }
        XCTAssertTrue(message.contains("ExampleApp"))
        XCTAssertTrue(recorder.urls.isEmpty)
    }

    func testExecutorRejectsPathOutsideDeclaredRule() async throws {
        let identity = FileIdentity(device: 1, inode: 2)
        let candidate = makeCandidate(
            identity: identity,
            url: URL(filePath: "/private/tmp/OneDiskExecutorTests/other"),
            ruleRootURL: URL(filePath: "/private/tmp/OneDiskExecutorTests/cache")
        )
        let recorder = CleanupTrashRecorder()
        let executor = CleanupExecutor(
            dependencies: CleanupExecutorDependencies(
                processProbe: { _ in false },
                identityProvider: { _ in identity },
                modificationDateProvider: { _ in .distantPast },
                moveToTrash: { recorder.append($0) }
            )
        )

        let items = await executor.execute(candidates: [candidate])
        let result = try XCTUnwrap(items.first)

        guard case .failed = result.status else {
            return XCTFail("Expected rule boundary violation to fail")
        }
        XCTAssertTrue(recorder.urls.isEmpty)
    }

    private func makeCandidate(
        identity: FileIdentity,
        blockedProcessNames: [String] = [],
        url: URL = URL(filePath: "/private/tmp/OneDiskExecutorTests/cache"),
        ruleRootURL: URL = URL(filePath: "/private/tmp/OneDiskExecutorTests/cache")
    ) -> CleanupCandidate {
        CleanupCandidate(
            id: "test|\(url.path)",
            ruleID: "test",
            ruleTitle: "Test",
            url: url,
            title: "Test",
            allocatedSize: 4_096,
            lastModified: .distantPast,
            fileIdentity: identity,
            risk: .regenerable,
            explanation: "Test",
            blockedProcessNames: blockedProcessNames,
            ruleRootURL: ruleRootURL,
            ruleScope: .exact,
            minimumAgeDays: nil
        )
    }
}

private final class CleanupTrashRecorder: @unchecked Sendable {
    private let lock = NSLock()
    private var storedURLs: [URL] = []

    var urls: [URL] {
        lock.withLock { storedURLs }
    }

    func append(_ url: URL) {
        lock.withLock {
            storedURLs.append(url)
        }
    }
}
