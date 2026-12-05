import XCTest
@testable import StoryEngine

final class EngineRoadmapBaselineTests: XCTestCase {
    func testPrintMatrix() throws {
        guard ProcessInfo.processInfo.environment["MP_ENGINE_MATRIX"] == "1" else {
            throw XCTSkip("Set MP_ENGINE_MATRIX=1 to measure the 3,600-book sequence matrix.")
        }
        let catalog = try ContentCatalogLoader().load().catalog
        let coverage = CoverageReport(catalog: catalog)
        for band in AgeBandResolver.bands {
            for mode in StoryMode.allCases {
                let sequence = ReadingSequenceReport.measure(
                    catalog: catalog, band: band, modes: [mode], children: 3, stories: 100)
                let variation = VariationReport.measure(
                    catalog: catalog, mode: mode, band: band,
                    seeds: (0..<50).map { "roadmap-v1-\($0)" })
                let rates = [3..<10, 10..<25, 50..<100].map {
                    String(format: "%.1f", 100 * sequence.familiar($0))
                }.joined(separator: "/")
                let cell = try XCTUnwrap(coverage.cell(band: band, mode: mode, safety: .mostProtective))
                let hidden = Set(catalog.storyTopics(for: mode).map(\.id))
                    .subtracting(cell.topics).map(\.rawValue).sorted().joined(separator: ",")
                print("ROADMAP \(band) \(mode.rawValue) failures=\(sequence.failures) duplicates=\(sequence.exactDuplicates) plot=\(sequence.firstPlotRepeat) familiar=\(rates) variation=\(variation.composed)/\(variation.requested) mechanisms=\(variation.mechanisms) setups=\(sequence.distinctSetups) coverage=\(cell.blueprints.count)/\(cell.mechanisms.count) hidden=\(hidden)")
            }
        }
    }
}
