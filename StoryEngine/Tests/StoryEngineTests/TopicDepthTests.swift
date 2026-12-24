import XCTest
@testable import StoryEngine

/// Hep aynı konuyu seçen çocuk ne kadar tekrar okuyor (24 Aralık 2026,
/// `docs/superpowers/specs/2026-12-24-masal-havuzu-design.md`).
///
/// Tavanlar ölçülen değer + 0,05. İçerik turu tekrarı artırırsa kırılır;
/// azaltırsa geçer ve tavan aşağı çekilir.
final class TopicDepthTests: XCTestCase {

    private static let shared = Result {
        TopicDepthReport.measure(catalog: try ContentCatalogLoader().load().catalog)
    }

    /// "yaş konu" → 10-20. masallarda tanıdık satır oranı en çok.
    private static let ceilings: [String: Double] = [
        "5-6 topic_learning_jobs": 0.59, "7-8 topic_learning_jobs": 0.77, "9-10 topic_learning_jobs": 0.84,
        "3-4 topic_learning_sports": 0.62, "5-6 topic_learning_sports": 0.71, "7-8 topic_learning_sports": 0.72, "9-10 topic_learning_sports": 0.84,
        "3-4 topic_learning_animals": 0.40, "5-6 topic_learning_animals": 0.43, "7-8 topic_learning_animals": 0.57, "9-10 topic_learning_animals": 0.56,
        "5-6 topic_learning_science": 0.53, "7-8 topic_learning_science": 0.69, "9-10 topic_learning_science": 0.77,
        "3-4 topic_learning_history": 0.50, "5-6 topic_learning_history": 0.52, "7-8 topic_learning_history": 0.65, "9-10 topic_learning_history": 0.64,
        "3-4 topic_adventure_country": 0.60, "5-6 topic_adventure_country": 0.59, "7-8 topic_adventure_country": 0.60, "9-10 topic_adventure_country": 0.72,
        "3-4 topic_adventure_city": 0.64, "5-6 topic_adventure_city": 0.64, "7-8 topic_adventure_city": 0.66, "9-10 topic_adventure_city": 0.77,
        "3-4 topic_adventure_sea": 0.72, "5-6 topic_adventure_sea": 0.63, "7-8 topic_adventure_sea": 0.70, "9-10 topic_adventure_sea": 0.78,
        "3-4 topic_adventure_sky": 0.63, "5-6 topic_adventure_sky": 0.53, "7-8 topic_adventure_sky": 0.62, "9-10 topic_adventure_sky": 0.72,
        "3-4 topic_adventure_wild": 0.61, "5-6 topic_adventure_wild": 0.51, "7-8 topic_adventure_wild": 0.59, "9-10 topic_adventure_wild": 0.71,
        "3-4 topic_adventure_treasure": 0.50, "5-6 topic_adventure_treasure": 0.53, "7-8 topic_adventure_treasure": 0.55, "9-10 topic_adventure_treasure": 0.71
    ]

    func testTheDefaultsStillMeasureTheOldWay() throws {
        let catalog = try ContentCatalogLoader().load().catalog
        let band = AgeBand(lowerBound: 5, upperBound: 6)
        XCTAssertEqual(
            ReadingSequenceReport.measure(catalog: catalog, band: band, children: 1, stories: 12),
            ReadingSequenceReport.measure(
                catalog: catalog, band: band, children: 1, stories: 12,
                topic: nil, companion: nil, safety: nil))
    }

    func testATopicStaysOnItsTopic() throws {
        let catalog = try ContentCatalogLoader().load().catalog
        let band = AgeBand(lowerBound: 5, upperBound: 6)
        let sky = ReadingSequenceReport.measure(
            catalog: catalog, band: band, children: 1, stories: 12,
            topic: "topic_adventure_sky", safety: .mostProtective)
        XCTAssertEqual(sky.modes, [.adventure])
        XCTAssertEqual(sky.failures, 0)
    }

    func testEveryTopicAndBandHasACell() throws {
        let report = try Self.shared.get()
        print("\n" + report.table + "\n")
        XCTAssertEqual(report.cells.count, 11 * AgeBandResolver.bands.count)
        for cell in report.cells where cell.isOffered {
            XCTAssertGreaterThanOrEqual(cell.mechanisms, CatalogStoryTopic.minimumMechanisms, cell.key)
            XCTAssertEqual(cell.failures, 0, cell.key)
        }
    }

    func testNoTopicRepeatsMoreThanItsCeiling() throws {
        for cell in try Self.shared.get().cells where cell.isOffered {
            let ceiling = try XCTUnwrap(Self.ceilings[cell.key], cell.key)
            XCTAssertLessThanOrEqual(cell.lateFamiliar, ceiling, cell.key)
        }
    }
}
