import Foundation

actor InMemoryGrowthHistoryStore: GrowthHistoryStoring {
    private var recordsByTarget: [String: [GrowthSnapshotRecord]] = [:]

    func save(_ snapshot: ScanSnapshot) async throws -> [GrowthSnapshotRecord] {
        let path = snapshot.target.url.standardizedFileURL.path
        guard snapshot.isComplete, snapshot.source.allowsFileMutation else {
            return recordsByTarget[path, default: []]
        }
        var records = recordsByTarget[path, default: []]
        records.append(GrowthSnapshotRecord(snapshot: snapshot))
        records = Array(records.suffix(30))
        recordsByTarget[path] = records
        return records
    }

    func records(for targetPath: String) async throws -> [GrowthSnapshotRecord] {
        recordsByTarget[URL(filePath: targetPath).standardizedFileURL.path, default: []]
    }

    func allRecords() async throws -> [GrowthSnapshotRecord] {
        recordsByTarget.values
            .flatMap { $0 }
            .sorted { $0.scannedAt < $1.scannedAt }
    }
}
