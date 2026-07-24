import Foundation

actor CleanupAnalysisService {
    func suggestions(for snapshot: ScanSnapshot) -> [CleanupSuggestion] {
        CleanupAdvisor.suggestions(for: snapshot)
    }
}
