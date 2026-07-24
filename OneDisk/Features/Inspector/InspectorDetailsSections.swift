import SwiftUI

struct InspectorDetailsSections: View {
    let node: FileNodeRecord
    let growthDelta: Int64?
    let activeTarget: ScanTarget?
    @State private var showsMoreDetails = false

    var body: some View {
        Section("Details") {
            LabeledContent("Allocated") {
                Text(OneDiskFormatters.size(node.allocatedSize))
                    .fontWeight(.semibold)
                    .monospacedDigit()
            }

            if let growthDelta {
                LabeledContent("Change") {
                    Text(signedSize(growthDelta))
                        .foregroundStyle(growthDelta > 0 ? .green : .secondary)
                        .fontWeight(.semibold)
                        .monospacedDigit()
                }
            }

            LabeledContent("Kind") {
                Text(node.itemKind(activeTarget: activeTarget))
            }

            DisclosureGroup("More Details", isExpanded: $showsMoreDetails) {
                LabeledContent("Logical Size") {
                    Text(OneDiskFormatters.size(node.logicalSize))
                }

                LabeledContent("Modified") {
                    Text(OneDiskFormatters.date(node.lastModified))
                }

                LabeledContent("Access") {
                    Text(node.accessDescription)
                }
            }
        }
    }

    private func signedSize(_ bytes: Int64) -> String {
        if bytes > 0 { return "+\(OneDiskFormatters.size(bytes))" }
        if bytes < 0 { return "−\(OneDiskFormatters.size(abs(bytes)))" }
        return OneDiskFormatters.size(0)
    }
}
