import Foundation

nonisolated struct CleanupCandidate: Identifiable, Hashable, Sendable {
    let id: String
    let ruleID: String
    let ruleTitle: String
    let category: CleanupCategory
    let url: URL
    let title: String
    let allocatedSize: Int64
    let lastModified: Date?
    let fileIdentity: FileIdentity
    let risk: CleanupRisk
    let explanation: String
    let blockedProcessNames: [String]
    let ruleRootURL: URL
    let ruleScope: CleanupRuleScope
    let minimumAgeDays: Int?

    init(
        id: String,
        ruleID: String,
        ruleTitle: String,
        category: CleanupCategory = .developerTools,
        url: URL,
        title: String,
        allocatedSize: Int64,
        lastModified: Date?,
        fileIdentity: FileIdentity,
        risk: CleanupRisk,
        explanation: String,
        blockedProcessNames: [String],
        ruleRootURL: URL,
        ruleScope: CleanupRuleScope,
        minimumAgeDays: Int?
    ) {
        self.id = id
        self.ruleID = ruleID
        self.ruleTitle = ruleTitle
        self.category = category
        self.url = url
        self.title = title
        self.allocatedSize = allocatedSize
        self.lastModified = lastModified
        self.fileIdentity = fileIdentity
        self.risk = risk
        self.explanation = explanation
        self.blockedProcessNames = blockedProcessNames
        self.ruleRootURL = ruleRootURL
        self.ruleScope = ruleScope
        self.minimumAgeDays = minimumAgeDays
    }

    var isSelectedByDefault: Bool {
        risk == .regenerable
    }
}

nonisolated struct CleanupScanIssue: Identifiable, Hashable, Sendable {
    let id: String
    let ruleID: String
    let path: String
    let message: String
}

nonisolated struct CleanupScanProgress: Equatable, Sendable {
    let completedRuleCount: Int
    let totalRuleCount: Int
    let latestRuleTitle: String?

    var fractionCompleted: Double {
        guard totalRuleCount > 0 else { return 0 }
        return min(max(Double(completedRuleCount) / Double(totalRuleCount), 0), 1)
    }
}

nonisolated struct CleanupScanReport: Sendable {
    let scannedAt: Date
    let candidates: [CleanupCandidate]
    let issues: [CleanupScanIssue]
    let protectedRules: [CleanupRule]

    var regenerableCandidates: [CleanupCandidate] {
        candidates.filter { $0.risk == .regenerable }
    }

    var reviewCandidates: [CleanupCandidate] {
        candidates.filter { $0.risk == .reviewRequired }
    }

    var estimatedRegenerableSize: Int64 {
        regenerableCandidates.reduce(into: Int64(0)) { result, candidate in
            result += candidate.allocatedSize
        }
    }
}

nonisolated enum CleanupExecutionStatus: Equatable, Sendable {
    case movedToTrash
    case skipped(String)
    case failed(String)
}

nonisolated struct CleanupExecutionItem: Identifiable, Sendable {
    let candidate: CleanupCandidate
    let status: CleanupExecutionStatus

    var id: String { candidate.id }
}

nonisolated struct CleanupExecutionReceipt: Sendable {
    let startedAt: Date
    let finishedAt: Date
    let items: [CleanupExecutionItem]
    let availableCapacityBefore: Int64?
    let availableCapacityAfter: Int64?

    var movedItems: [CleanupExecutionItem] {
        items.filter { $0.status == .movedToTrash }
    }

    var movedItemCount: Int {
        movedItems.count
    }

    var estimatedMovedSize: Int64 {
        movedItems.reduce(into: Int64(0)) { result, item in
            result += item.candidate.allocatedSize
        }
    }

    var confirmedAvailableCapacityChange: Int64? {
        guard let availableCapacityBefore, let availableCapacityAfter else {
            return nil
        }
        return availableCapacityAfter - availableCapacityBefore
    }
}
