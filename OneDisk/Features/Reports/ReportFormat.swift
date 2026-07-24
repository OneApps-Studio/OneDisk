import Foundation

enum ReportFormat: String, Sendable {
    case markdown = "md"
    case text = "txt"

    var displayName: String {
        switch self {
        case .markdown:
            return "Markdown"
        case .text:
            return "Text"
        }
    }
}
