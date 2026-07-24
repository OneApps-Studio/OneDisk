import Foundation

nonisolated struct GrowthAnalysis: Sendable {
    let baseline: GrowthSnapshotRecord
    let currentDate: Date
    let netChange: Int64
    let changes: [GrowthChange]
    let deltaByPath: [String: Int64]
    let growthTreeStore: FileTreeStore

    var positiveChangeTotal: Int64 {
        changes.first(where: { $0.delta > 0 })?.delta ?? 0
    }
}
