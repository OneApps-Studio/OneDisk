import SwiftUI

struct BreadcrumbBar: View {
    let segments: [WorkspaceBreadcrumbSegment]
    let onSelect: (WorkspaceBreadcrumbSegment) -> Void

    var body: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 6) {
                ForEach(segments.indices, id: \.self) { index in
                    breadcrumbButton(
                        segment: segments[index],
                        isCurrent: index == segments.count - 1
                    )

                    if index < segments.count - 1 {
                        Image(systemName: "chevron.right")
                            .font(.caption)
                            .foregroundStyle(.tertiary)
                            .accessibilityHidden(true)
                    }
                }
            }
            .padding(.vertical, 2)
        }
        .scrollIndicators(.hidden)
    }

    private func breadcrumbButton(
        segment: WorkspaceBreadcrumbSegment,
        isCurrent: Bool
    ) -> some View {
        Button(segment.title) {
            onSelect(segment)
        }
        .buttonStyle(.plain)
        .font(.subheadline.weight(isCurrent ? .semibold : .regular))
        .foregroundStyle(isCurrent ? Color.primary : Color.secondary)
        .lineLimit(1)
        .accessibilityLabel(isCurrent ? "Current location, \(segment.title)" : "Show \(segment.title)")
        .accessibilityHint(isCurrent ? "Current focus in the filesystem hierarchy." : "Navigates to this location.")
        .help(segment.url.path)
    }
}
