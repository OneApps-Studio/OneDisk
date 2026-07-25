import Foundation
import XCTest

final class GrowthOverviewLayoutContractTests: XCTestCase {
    func testTimelineAreaStaysInsideVisibleChartDomain() throws {
        let source = try String(
            contentsOf: repositoryRoot
                .appendingPathComponent("OneDisk")
                .appendingPathComponent("Features")
                .appendingPathComponent("Growth")
                .appendingPathComponent("GrowthOverviewWorkspaceView.swift"),
            encoding: .utf8
        )

        XCTAssertTrue(
            source.contains(#"yStart: .value("Used Space", chartDomain.lowerBound)"#),
            "The timeline area must start at the visible Y-axis lower bound, not the implicit zero baseline."
        )
        XCTAssertTrue(
            source.contains(
                """
                .chartPlotStyle { plotArea in
                                plotArea.clipped()
                """
            ),
            "The timeline plot must clip marks so a future scale change cannot tint content below the chart."
        )
    }

    private var repositoryRoot: URL {
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
    }
}
