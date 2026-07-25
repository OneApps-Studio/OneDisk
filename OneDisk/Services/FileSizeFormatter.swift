//
//  FileSizeFormatter.swift
//  OneDisk
//
//  Created by Codex on 4/2/26.
//

import Foundation

nonisolated enum OneDiskFormatters {
    private static let formatterCache = FormatterCache()

    static func size(_ bytes: Int64) -> String {
        formatterCache.size(bytes)
    }

    static func roundedSize(_ bytes: Int64, compactUnit: Bool = false) -> String {
        let magnitude = bytes.magnitude
        let units: [(divisor: UInt64, standard: String, compact: String)] = [
            (1_000_000_000_000, "TB", "T"),
            (1_000_000_000, "GB", "G"),
            (1_000_000, "MB", "M"),
            (1_000, "KB", "K"),
            (1, "B", "B"),
        ]
        let unit = units.first { magnitude >= $0.divisor } ?? units[units.count - 1]
        let value = (Double(bytes) / Double(unit.divisor)).rounded()
        let number = value.formatted(.number.precision(.fractionLength(0)))
        return compactUnit
            ? "\(number)\(unit.compact)"
            : "\(number) \(unit.standard)"
    }

    static func date(_ date: Date?) -> String {
        guard let date else {
            return "Unknown"
        }
        return formatterCache.date(date)
    }

    static func percentage(part: Int64, total: Int64) -> String? {
        guard total > 0 else { return nil }
        return (Double(part) / Double(total))
            .formatted(.percent.precision(.fractionLength(1)))
    }

    static func roundedPercentage(part: Int64, total: Int64) -> String? {
        guard total > 0 else { return nil }
        let value = (Double(part) / Double(total) * 100).rounded()
        return "\(value.formatted(.number.precision(.fractionLength(0))))%"
    }
}

private nonisolated final class FormatterCache: @unchecked Sendable {
    private let lock = NSLock()
    private let byteFormatter: ByteCountFormatter
    private let dateFormatter: DateFormatter
    init() {
        let byteFormatter = ByteCountFormatter()
        byteFormatter.allowedUnits = [.useBytes, .useKB, .useMB, .useGB, .useTB]
        byteFormatter.countStyle = .file
        byteFormatter.includesActualByteCount = false
        byteFormatter.isAdaptive = true
        self.byteFormatter = byteFormatter

        let dateFormatter = DateFormatter()
        dateFormatter.dateStyle = .medium
        dateFormatter.timeStyle = .short
        self.dateFormatter = dateFormatter
    }

    func size(_ bytes: Int64) -> String {
        lock.lock()
        defer { lock.unlock() }
        return byteFormatter.string(fromByteCount: bytes)
    }

    func date(_ date: Date) -> String {
        lock.lock()
        defer { lock.unlock() }
        return dateFormatter.string(from: date)
    }
}
