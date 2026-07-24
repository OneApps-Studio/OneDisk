import SwiftUI

struct GrowthListView: View {
    let nodes: [FileNodeRecord]
    let deltaByPath: [String: Int64]
    let select: (FileNodeRecord.ID) -> Void
    let enter: (FileNodeRecord.ID) -> Void

    var body: some View {
        List(nodes) { node in
            HStack(spacing: 10) {
                Button {
                    select(node.id)
                } label: {
                    HStack(spacing: 10) {
                        Image(systemName: node.systemImageName)
                            .foregroundStyle(node.isDirectory ? Color.accentColor : Color.secondary)

                        VStack(alignment: .leading, spacing: 2) {
                            Text(node.name)
                                .lineLimit(1)
                            Text(signedSize(deltaByPath[node.url.standardizedFileURL.path] ?? 0))
                                .font(.caption)
                                .foregroundStyle(.green)
                        }

                        Spacer()
                    }
                    .contentShape(Rectangle())
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .buttonStyle(.plain)

                if node.isDirectory {
                    Button("Enter Folder", systemImage: "chevron.right") {
                        enter(node.id)
                    }
                    .labelStyle(.iconOnly)
                    .buttonStyle(.plain)
                }
            }
            .accessibilityElement(children: .contain)
        }
        .listStyle(.inset)
    }

    private func signedSize(_ bytes: Int64) -> String {
        bytes > 0 ? "+\(OneDiskFormatters.size(bytes))" : OneDiskFormatters.size(bytes)
    }
}
