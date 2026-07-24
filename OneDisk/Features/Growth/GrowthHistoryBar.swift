import Charts
import SwiftUI

struct GrowthHistoryBar: View {
    let records: [GrowthSnapshotRecord]
    let selectedID: UUID?
    let select: (UUID) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            if chartRecords.count > 1 {
                Chart(chartRecords) { record in
                    AreaMark(
                        x: .value("Date", record.scannedAt),
                        y: .value("Scanned Size", record.rootAllocatedSize)
                    )
                    .foregroundStyle(
                        .linearGradient(
                            colors: [
                                Color.accentColor.opacity(0.28),
                                Color.accentColor.opacity(0.02),
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )

                    LineMark(
                        x: .value("Date", record.scannedAt),
                        y: .value("Scanned Size", record.rootAllocatedSize)
                    )
                    .lineStyle(.init(lineWidth: 2))
                    .foregroundStyle(Color.accentColor)

                    PointMark(
                        x: .value("Date", record.scannedAt),
                        y: .value("Scanned Size", record.rootAllocatedSize)
                    )
                    .foregroundStyle(Color.accentColor)
                }
                .chartXAxis {
                    AxisMarks(values: .stride(by: .day)) {
                        AxisValueLabel(format: .dateTime.weekday(.abbreviated))
                        AxisGridLine()
                    }
                }
                .chartYAxis {
                    AxisMarks(position: .leading) { value in
                        AxisGridLine()
                        AxisValueLabel {
                            if let bytes = value.as(Int64.self) {
                                Text(OneDiskFormatters.size(bytes))
                            }
                        }
                    }
                }
                .frame(height: 112)
                .padding(.horizontal, 14)
                .padding(.top, 8)
            }

            ScrollView(.horizontal) {
                HStack(spacing: 8) {
                    ForEach(baselineRecords) { record in
                    Button {
                        select(record.id)
                    } label: {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(record.scannedAt, format: .dateTime.weekday(.abbreviated))
                                .font(.caption)
                            Text(record.scannedAt, format: .dateTime.month().day())
                                .font(.subheadline)
                                .bold()
                            Text(OneDiskFormatters.size(record.rootAllocatedSize))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            if let delta = delta(for: record) {
                                Text(signedSize(delta))
                                    .font(.caption2.monospacedDigit())
                                    .foregroundStyle(delta > 0 ? .green : .secondary)
                            }
                        }
                        .frame(minWidth: 76, alignment: .leading)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 7)
                        .background(
                            selectedID == record.id
                                ? Color.accentColor.opacity(0.14)
                                : Color(nsColor: .controlBackgroundColor),
                            in: .rect(cornerRadius: 9)
                        )
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(record.scannedAt.formatted(date: .complete, time: .omitted))
                }
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 9)
            }
            .scrollIndicators(.hidden)
        }
    }

    private var chartRecords: [GrowthSnapshotRecord] {
        Array(records.suffix(7))
    }

    private var baselineRecords: [GrowthSnapshotRecord] {
        Array(records.dropLast().suffix(7).reversed())
    }

    private func delta(for record: GrowthSnapshotRecord) -> Int64? {
        guard let index = records.firstIndex(where: { $0.id == record.id }),
              index > records.startIndex else {
            return nil
        }
        return record.rootAllocatedSize - records[records.index(before: index)].rootAllocatedSize
    }

    private func signedSize(_ bytes: Int64) -> String {
        if bytes > 0 { return "+\(OneDiskFormatters.size(bytes))" }
        if bytes < 0 { return "−\(OneDiskFormatters.size(abs(bytes)))" }
        return OneDiskFormatters.size(0)
    }
}
