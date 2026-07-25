import XCTest
@testable import OneDiskCore

final class FileSizeFormatterTests: XCTestCase {
    func testSmallSizesUseByteUnits() {
        let reference = ByteCountFormatter()
        reference.allowedUnits = [.useBytes, .useKB, .useMB, .useGB, .useTB]
        reference.countStyle = .file
        reference.includesActualByteCount = false
        reference.isAdaptive = true

        for bytes: Int64 in [0, 1, 512, 1_024] {
            XCTAssertEqual(
                OneDiskFormatters.size(bytes),
                reference.string(fromByteCount: bytes)
            )
        }
    }

    func testPercentageReturnsNilForNonPositiveTotal() {
        XCTAssertNil(OneDiskFormatters.percentage(part: 1, total: 0))
        XCTAssertNil(OneDiskFormatters.percentage(part: 1, total: -10))
    }

    func testPercentageFormatsRatioWithOneFractionDigit() {
        XCTAssertEqual(OneDiskFormatters.percentage(part: 0, total: 10), "0.0%")
        XCTAssertEqual(OneDiskFormatters.percentage(part: 1, total: 4), "25.0%")
        XCTAssertEqual(OneDiskFormatters.percentage(part: 1, total: 3), "33.3%")
        XCTAssertEqual(OneDiskFormatters.percentage(part: 1, total: 1), "100.0%")
    }

    func testPercentageDoesNotClampAboveOneHundredPercent() {
        // A child can exceed its container (e.g. hard-link dedup or
        // allocated-vs-logical accounting); the formatter reports the raw ratio.
        XCTAssertEqual(OneDiskFormatters.percentage(part: 3, total: 2), "150.0%")
    }

    func testRoundedSizeUsesWholeDecimalUnits() {
        XCTAssertEqual(OneDiskFormatters.roundedSize(19_170_000_000), "19 GB")
        XCTAssertEqual(
            OneDiskFormatters.roundedSize(19_500_000_000, compactUnit: true),
            "20G"
        )
        XCTAssertEqual(OneDiskFormatters.roundedSize(842_000_000), "842 MB")
    }

    func testRoundedPercentageUsesWholePercent() {
        XCTAssertEqual(
            OneDiskFormatters.roundedPercentage(
                part: 19_170_000_000,
                total: 494_380_000_000
            ),
            "4%"
        )
        XCTAssertNil(OneDiskFormatters.roundedPercentage(part: 1, total: 0))
    }

    func testMenuBarDisplayStylesStayCompactAndExplicit() {
        let available: Int64 = 19_170_000_000
        let total: Int64 = 494_380_000_000

        XCTAssertEqual(
            MenuBarDisplayStyle.compact.text(available: available, total: total),
            "19G"
        )
        XCTAssertEqual(
            MenuBarDisplayStyle.percentage.text(available: available, total: total),
            "4%"
        )
        XCTAssertEqual(
            MenuBarDisplayStyle.detailed.text(available: available, total: total),
            OneDiskFormatters.size(available)
        )
        XCTAssertNil(MenuBarDisplayStyle.iconOnly.text(available: available, total: total))
    }
}
