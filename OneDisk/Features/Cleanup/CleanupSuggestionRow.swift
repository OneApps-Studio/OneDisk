import SwiftUI

struct CleanupSuggestionRow: View {
    let suggestion: CleanupSuggestion
    let select: () -> Void
    let add: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: suggestion.risk.systemImageName)
                .foregroundStyle(riskColor)
                .frame(width: 24)

            Button(action: select) {
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text(suggestion.title)
                            .bold()
                        Text(suggestion.risk.title)
                            .font(.caption)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(riskColor.opacity(0.12), in: Capsule())
                    }
                    Text(suggestion.path)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                    Text(suggestion.explanation)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                    if !suggestion.blockedProcessNames.isEmpty {
                        let names = suggestion.blockedProcessNames.joined(separator: ", ")
                        Text(
                            String(
                                localized: "Close \(names) before cleaning.",
                                comment: "Cleanup row note listing related processes that must be closed."
                            )
                        )
                        .font(.caption)
                        .foregroundStyle(.orange)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .buttonStyle(.plain)

            VStack(alignment: .trailing, spacing: 8) {
                Text(OneDiskFormatters.size(suggestion.allocatedSize))
                    .monospacedDigit()
                    .bold()
                Button("Add to Cleanup", systemImage: "plus") {
                    add()
                }
                .disabled(!suggestion.canAddToCleanup)
            }
        }
        .padding(.vertical, 6)
        .accessibilityElement(children: .contain)
    }

    private var riskColor: Color {
        switch suggestion.risk {
        case .regenerable:
            return .green
        case .reviewRequired:
            return .orange
        case .protected:
            return .secondary
        }
    }
}
