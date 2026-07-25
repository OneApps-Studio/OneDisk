import Darwin
import Foundation

/// A narrow scanner for paths explicitly declared in `CleanupCatalog`.
///
/// This intentionally does not crawl an entire disk or infer that every cache
/// is disposable. It only measures known rules, never follows symbolic links,
/// never crosses a volume boundary, and preserves incomplete results as issues.
actor CleanupScanner {
    private struct FileStat {
        let identity: FileIdentity
        let device: UInt64
        let inode: UInt64
        let linkCount: UInt64
        let allocatedSize: Int64
        let lastModified: Date
        let isDirectory: Bool
        let isSymbolicLink: Bool
    }

    private struct RuleScanResult: Sendable {
        let ruleTitle: String
        let candidates: [CleanupCandidate]
        let issues: [CleanupScanIssue]
    }

    private let maximumCandidateCount: Int
    private let safetyGuard: CleanupSafetyGuard

    init(
        maximumCandidateCount: Int = 10_000,
        safetyGuard: CleanupSafetyGuard = CleanupSafetyGuard()
    ) {
        self.maximumCandidateCount = maximumCandidateCount
        self.safetyGuard = safetyGuard
    }

    func scan(
        rules: [CleanupRule] = CleanupCatalog.rules,
        homeDirectory: URL = FileManager.default.homeDirectoryForCurrentUser,
        now: Date = .now,
        progressHandler: (@Sendable (CleanupScanProgress) async -> Void)? = nil
    ) async throws -> CleanupScanReport {
        let measuredRules = rules.filter { $0.risk != .protected }
        await progressHandler?(
            CleanupScanProgress(
                completedRuleCount: 0,
                totalRuleCount: measuredRules.count,
                latestRuleTitle: nil
            )
        )
        let workerLimit = min(max(ProcessInfo.processInfo.activeProcessorCount / 2, 2), 4)
        let safetyGuard = safetyGuard
        let ruleResults = try await withThrowingTaskGroup(
            of: RuleScanResult.self,
            returning: [RuleScanResult].self
        ) { group in
            var nextRuleIndex = 0
            var results: [RuleScanResult] = []
            results.reserveCapacity(measuredRules.count)

            func addNextRule() {
                guard nextRuleIndex < measuredRules.count else { return }
                let rule = measuredRules[nextRuleIndex]
                nextRuleIndex += 1
                group.addTask {
                    try Self.scanRule(
                        rule,
                        homeDirectory: homeDirectory,
                        now: now,
                        safetyGuard: safetyGuard
                    )
                }
            }

            for _ in 0..<min(workerLimit, measuredRules.count) {
                addNextRule()
            }
            while let result = try await group.next() {
                results.append(result)
                await progressHandler?(
                    CleanupScanProgress(
                        completedRuleCount: results.count,
                        totalRuleCount: measuredRules.count,
                        latestRuleTitle: result.ruleTitle
                    )
                )
                addNextRule()
            }
            return results
        }

        var candidates = Self.removingCoveredDiscoveryCandidates(
            ruleResults.flatMap(\.candidates)
        )
        let issues = ruleResults.flatMap(\.issues)
        guard candidates.count <= maximumCandidateCount else {
            throw CleanupSafetyGuard.SafetyError.tooManyCandidates(candidates.count)
        }

        candidates.sort {
            if $0.risk != $1.risk {
                return $0.risk.rawValue < $1.risk.rawValue
            }
            if $0.allocatedSize != $1.allocatedSize {
                return $0.allocatedSize > $1.allocatedSize
            }
            return $0.url.path.localizedStandardCompare($1.url.path) == .orderedAscending
        }

        return CleanupScanReport(
            scannedAt: now,
            candidates: candidates,
            issues: issues,
            protectedRules: rules.filter { $0.risk == .protected }
        )
    }

    private nonisolated static func scanRule(
        _ rule: CleanupRule,
        homeDirectory: URL,
        now: Date,
        safetyGuard: CleanupSafetyGuard
    ) throws -> RuleScanResult {
        let fileManager = FileManager()
        var candidates: [CleanupCandidate] = []
        var issues: [CleanupScanIssue] = []
        var seenHardLinks = Set<FileIdentity>()

        try Task.checkCancellation()
        let rootURL = URL(filePath: rule.resolvedPath(homeDirectory: homeDirectory), directoryHint: .isDirectory)
            .standardizedFileURL
        guard fileManager.fileExists(atPath: rootURL.path) else {
            return RuleScanResult(ruleTitle: rule.title, candidates: [], issues: [])
        }

        let candidateURLs: [URL]
        switch rule.scope {
        case .exact:
            candidateURLs = [rootURL]
        case .children:
            do {
                candidateURLs = try fileManager.contentsOfDirectory(
                    at: rootURL,
                    includingPropertiesForKeys: nil,
                    options: []
                )
            } catch {
                return RuleScanResult(
                    ruleTitle: rule.title,
                    candidates: [],
                    issues: [issue(rule: rule, url: rootURL, error: error)]
                )
            }
        }

        for candidateURL in candidateURLs {
            try Task.checkCancellation()
            let standardizedURL = candidateURL.standardizedFileURL
            do {
                try safetyGuard.validatePath(standardizedURL)
                let metadata = try fileStat(for: standardizedURL)
                guard !metadata.isSymbolicLink else {
                    issues.append(
                        CleanupScanIssue(
                            id: "\(rule.id)|\(standardizedURL.path)|symlink",
                            ruleID: rule.id,
                            path: standardizedURL.path,
                            message: String(localized: "Symbolic links are never cleanup candidates.")
                        )
                    )
                    continue
                }
                guard isOldEnough(
                    metadata.lastModified,
                    minimumAgeDays: rule.minimumAgeDays,
                    now: now
                ) else {
                    continue
                }

                let allocatedSize = try allocatedSize(
                    of: standardizedURL,
                    rootDevice: metadata.device,
                    seenHardLinks: &seenHardLinks,
                    fileManager: fileManager
                )
                guard allocatedSize > 0 else { continue }

                candidates.append(
                    CleanupCandidate(
                        id: "\(rule.id)|\(standardizedURL.path)",
                        ruleID: rule.id,
                        ruleTitle: rule.title,
                        category: rule.category,
                        url: standardizedURL,
                        title: rule.scope == .children
                            ? "\(rule.title) · \(standardizedURL.lastPathComponent)"
                            : rule.title,
                        allocatedSize: allocatedSize,
                        lastModified: metadata.lastModified,
                        fileIdentity: metadata.identity,
                        risk: rule.risk,
                        explanation: rule.explanation,
                        blockedProcessNames: rule.blockedProcessNames,
                        ruleRootURL: rootURL,
                        ruleScope: rule.scope,
                        minimumAgeDays: rule.minimumAgeDays
                    )
                )
            } catch {
                issues.append(issue(rule: rule, url: standardizedURL, error: error))
            }
        }

        return RuleScanResult(
            ruleTitle: rule.title,
            candidates: candidates,
            issues: issues
        )
    }

    private nonisolated static func allocatedSize(
        of rootURL: URL,
        rootDevice: UInt64,
        seenHardLinks: inout Set<FileIdentity>,
        fileManager: FileManager
    ) throws -> Int64 {
        var total: Int64 = 0
        let rootMetadata = try fileStat(for: rootURL)
        total += uniqueAllocatedSize(for: rootMetadata, seenHardLinks: &seenHardLinks)

        guard rootMetadata.isDirectory else { return total }
        var enumerationError: Error?
        guard let enumerator = fileManager.enumerator(
            at: rootURL,
            includingPropertiesForKeys: nil,
            options: [],
            errorHandler: { _, error in
                enumerationError = error
                return false
            }
        ) else {
            return total
        }

        for case let url as URL in enumerator {
            try Task.checkCancellation()
            do {
                let metadata = try fileStat(for: url)
                if metadata.isSymbolicLink || metadata.device != rootDevice {
                    if metadata.isDirectory || metadata.isSymbolicLink {
                        enumerator.skipDescendants()
                    }
                    continue
                }
                total += uniqueAllocatedSize(for: metadata, seenHardLinks: &seenHardLinks)
            } catch {
                // A changing cache tree is expected. The exact inaccessible
                // entry is omitted; the rule-level candidate remains usable.
                continue
            }
        }
        if let enumerationError {
            throw enumerationError
        }
        return total
    }

    private nonisolated static func uniqueAllocatedSize(
        for metadata: FileStat,
        seenHardLinks: inout Set<FileIdentity>
    ) -> Int64 {
        guard metadata.linkCount > 1, !metadata.isDirectory else {
            return metadata.allocatedSize
        }
        return seenHardLinks.insert(metadata.identity).inserted ? metadata.allocatedSize : 0
    }

    private nonisolated static func fileStat(for url: URL) throws -> FileStat {
        var value = stat()
        errno = 0
        let result = url.withUnsafeFileSystemRepresentation { path in
            guard let path else { return -1 }
            return Int(lstat(path, &value))
        }
        guard result == 0 else {
            throw CocoaError(.fileReadUnknown, userInfo: [
                NSFilePathErrorKey: url.path,
                NSUnderlyingErrorKey: POSIXError(POSIXErrorCode(rawValue: errno) ?? .EIO),
            ])
        }

        let fileType = value.st_mode & S_IFMT
        let allocatedSize = max(Int64(value.st_blocks) * 512, 0)
        let seconds = TimeInterval(value.st_mtimespec.tv_sec)
        let nanoseconds = TimeInterval(value.st_mtimespec.tv_nsec) / 1_000_000_000
        let device = UInt64(value.st_dev)
        let inode = UInt64(value.st_ino)
        return FileStat(
            identity: FileIdentity(device: device, inode: inode),
            device: device,
            inode: inode,
            linkCount: UInt64(value.st_nlink),
            allocatedSize: allocatedSize,
            lastModified: Date(timeIntervalSince1970: seconds + nanoseconds),
            isDirectory: fileType == S_IFDIR,
            isSymbolicLink: fileType == S_IFLNK
        )
    }

    private nonisolated static func isOldEnough(_ date: Date, minimumAgeDays: Int?, now: Date) -> Bool {
        guard let minimumAgeDays else { return true }
        let threshold = Calendar.current.date(
            byAdding: .day,
            value: -minimumAgeDays,
            to: now
        ) ?? now
        return date < threshold
    }

    private nonisolated static func issue(rule: CleanupRule, url: URL, error: Error) -> CleanupScanIssue {
        CleanupScanIssue(
            id: "\(rule.id)|\(url.path)|\(String(describing: error))",
            ruleID: rule.id,
            path: url.path,
            message: error.localizedDescription
        )
    }

    private nonisolated static func removingCoveredDiscoveryCandidates(
        _ candidates: [CleanupCandidate]
    ) -> [CleanupCandidate] {
        let targetedCandidates = candidates.filter {
            !CleanupCatalog.discoveryRuleIDs.contains($0.ruleID)
        }
        return candidates.filter { candidate in
            guard CleanupCatalog.discoveryRuleIDs.contains(candidate.ruleID) else {
                return true
            }
            let candidatePath = candidate.url.standardizedFileURL.path
            return !targetedCandidates.contains { targeted in
                pathsOverlap(
                    candidatePath,
                    targeted.url.standardizedFileURL.path
                )
            }
        }
    }

    private nonisolated static func pathsOverlap(_ lhs: String, _ rhs: String) -> Bool {
        lhs == rhs
            || rhs.hasPrefix(lhs.hasSuffix("/") ? lhs : lhs + "/")
            || lhs.hasPrefix(rhs.hasSuffix("/") ? rhs : rhs + "/")
    }
}
