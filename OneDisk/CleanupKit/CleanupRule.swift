import Foundation

nonisolated enum CleanupRuleScope: Codable, Sendable {
    case exact
    case children
}

nonisolated struct CleanupRule: Identifiable, Codable, Sendable {
    let id: String
    let title: String
    let pathTemplate: String
    let category: CleanupCategory
    let risk: CleanupRisk
    let scope: CleanupRuleScope
    let minimumAgeDays: Int?
    let explanation: String
    let blockedProcessNames: [String]

    init(
        id: String,
        title: String,
        pathTemplate: String,
        category: CleanupCategory = .developerTools,
        risk: CleanupRisk,
        scope: CleanupRuleScope,
        minimumAgeDays: Int?,
        explanation: String,
        blockedProcessNames: [String]
    ) {
        self.id = id
        self.title = String(localized: String.LocalizationValue(title))
        self.pathTemplate = pathTemplate
        self.category = category
        self.risk = risk
        self.scope = scope
        self.minimumAgeDays = minimumAgeDays
        self.explanation = String(localized: String.LocalizationValue(explanation))
        self.blockedProcessNames = blockedProcessNames
    }

    func resolvedPath(homeDirectory: URL) -> String {
        guard pathTemplate.hasPrefix("~/") else {
            return URL(filePath: pathTemplate).standardizedFileURL.path
        }
        return homeDirectory
            .appending(path: String(pathTemplate.dropFirst(2)))
            .standardizedFileURL
            .path
    }
}
