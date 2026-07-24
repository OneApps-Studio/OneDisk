import Foundation

actor GrowthHistoryStore: GrowthHistoryStoring {
    enum StoreError: LocalizedError {
        case applicationSupportUnavailable

        var errorDescription: String? {
            switch self {
            case .applicationSupportUnavailable:
                return "OneDisk could not locate Application Support."
            }
        }
    }

    private let rootDirectory: URL
    private let retentionDays: Int

    init(
        rootDirectory: URL? = nil,
        retentionDays: Int = 30
    ) {
        self.retentionDays = max(retentionDays, 2)
        if let rootDirectory {
            self.rootDirectory = rootDirectory
        } else if let applicationSupport = FileManager.default.urls(
            for: .applicationSupportDirectory,
            in: .userDomainMask
        ).first {
            self.rootDirectory = applicationSupport
                .appending(path: "OneDisk", directoryHint: .isDirectory)
                .appending(path: "History", directoryHint: .isDirectory)
        } else {
            self.rootDirectory = URL(filePath: "/tmp/OneDisk-History", directoryHint: .isDirectory)
        }
    }

    func save(_ snapshot: ScanSnapshot) throws -> [GrowthSnapshotRecord] {
        let fileManager = FileManager.default
        guard snapshot.isComplete, snapshot.source.allowsFileMutation else {
            return try records(for: snapshot.target.url.path)
        }
        try fileManager.createDirectory(
            at: rootDirectory,
            withIntermediateDirectories: true
        )
        let record = GrowthSnapshotRecord(snapshot: snapshot)
        let url = fileURL(targetPath: record.targetPath, date: record.scannedAt)
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.sortedKeys]
        try encoder.encode(record).write(to: url, options: .atomic)
        try prune(targetPath: record.targetPath)
        return try records(for: record.targetPath)
    }

    func records(for targetPath: String) throws -> [GrowthSnapshotRecord] {
        let normalized = URL(filePath: targetPath).standardizedFileURL.path
        return try loadRecords(filenamePrefix: targetKey(normalized) + "-")
            .filter { $0.targetPath == normalized }
    }

    func allRecords() throws -> [GrowthSnapshotRecord] {
        try loadRecords(filenamePrefix: nil)
    }

    private func loadRecords(filenamePrefix: String?) throws -> [GrowthSnapshotRecord] {
        let fileManager = FileManager.default
        guard fileManager.fileExists(atPath: rootDirectory.path) else { return [] }
        let urls = try fileManager.contentsOfDirectory(
            at: rootDirectory,
            includingPropertiesForKeys: nil,
            options: [.skipsHiddenFiles]
        )
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return urls
            .filter { url in
                guard url.pathExtension == "json" else { return false }
                return filenamePrefix.map(url.lastPathComponent.hasPrefix) ?? true
            }
            .compactMap { url in
                guard let data = try? Data(contentsOf: url),
                      let record = try? decoder.decode(GrowthSnapshotRecord.self, from: data) else {
                    return nil
                }
                return record
            }
            .sorted { $0.scannedAt < $1.scannedAt }
    }

    private func prune(targetPath: String) throws {
        let fileManager = FileManager.default
        let records = try records(for: targetPath)
        guard records.count > retentionDays else { return }
        let expiredIDs = Set(records.dropLast(retentionDays).map(\.id))
        let prefix = targetKey(targetPath) + "-"
        let urls = try fileManager.contentsOfDirectory(
            at: rootDirectory,
            includingPropertiesForKeys: nil,
            options: [.skipsHiddenFiles]
        )
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        for url in urls where url.lastPathComponent.hasPrefix(prefix) {
            guard let data = try? Data(contentsOf: url),
                  let record = try? decoder.decode(GrowthSnapshotRecord.self, from: data),
                  expiredIDs.contains(record.id) else {
                continue
            }
            try fileManager.removeItem(at: url)
        }
    }

    private func fileURL(targetPath: String, date: Date) -> URL {
        let components = Calendar(identifier: .gregorian).dateComponents(
            in: TimeZone.current,
            from: date
        )
        let day = String(
            format: "%04d-%02d-%02d",
            components.year ?? 0,
            components.month ?? 0,
            components.day ?? 0
        )
        return rootDirectory.appending(path: "\(targetKey(targetPath))-\(day).json")
    }

    private func targetKey(_ targetPath: String) -> String {
        let normalized = URL(filePath: targetPath).standardizedFileURL.path
        var hash: UInt64 = 14_695_981_039_346_656_037
        for byte in normalized.utf8 {
            hash ^= UInt64(byte)
            hash &*= 1_099_511_628_211
        }
        return String(hash, radix: 16)
    }
}
