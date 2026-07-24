import Foundation

actor GrowthAnalysisService {
    func analyze(
        snapshot: ScanSnapshot,
        comparedWith baseline: GrowthSnapshotRecord
    ) -> GrowthAnalysis {
        GrowthAnalyzer.analyze(snapshot: snapshot, comparedWith: baseline)
    }
}
