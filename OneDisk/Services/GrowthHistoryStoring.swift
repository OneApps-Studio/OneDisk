import Foundation

protocol GrowthHistoryStoring: Sendable {
    func save(_ snapshot: ScanSnapshot) async throws -> [GrowthSnapshotRecord]
    func records(for targetPath: String) async throws -> [GrowthSnapshotRecord]
    func allRecords() async throws -> [GrowthSnapshotRecord]
}
