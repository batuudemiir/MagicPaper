import XCTest
@testable import StoryEngine

/// Hep aynı konuyu seçen çocuk ne kadar tekrar okuyor (24 Aralık 2026,
/// `docs/superpowers/specs/2026-12-24-masal-havuzu-design.md`).
///
/// Tavanlar ölçülen değer + 0,05; en çok 0,60 (3-4) ya da 0,55 (öbür
/// yaşlar). İçerik turu tekrarı artırırsa kırılır;
/// azaltırsa geçer ve tavan aşağı çekilir.
final class TopicDepthTests: XCTestCase {

    private static let shared = Result {
        TopicDepthReport.measure(catalog: try ContentCatalogLoader().load().catalog)
    }

    /// "yaş konu" → 10-20. masallarda tanıdık satır oranı en çok.
    private static let ceilings: [String: Double] = [
        "3-4 topic_learning_jobs": 0.59, "5-6 topic_learning_jobs": 0.47, "7-8 topic_learning_jobs": 0.52, "9-10 topic_learning_jobs": 0.55,
        "3-4 topic_learning_sports": 0.29, "5-6 topic_learning_sports": 0.32, "7-8 topic_learning_sports": 0.34, "9-10 topic_learning_sports": 0.43,
        "3-4 topic_learning_animals": 0.14, "5-6 topic_learning_animals": 0.14, "7-8 topic_learning_animals": 0.25, "9-10 topic_learning_animals": 0.21,
        "3-4 topic_learning_science": 0.30, "5-6 topic_learning_science": 0.17, "7-8 topic_learning_science": 0.22, "9-10 topic_learning_science": 0.27,
        "3-4 topic_learning_history": 0.46, "5-6 topic_learning_history": 0.37, "7-8 topic_learning_history": 0.42, "9-10 topic_learning_history": 0.39,
        "3-4 topic_adventure_country": 0.57, "5-6 topic_adventure_country": 0.44, "7-8 topic_adventure_country": 0.47, "9-10 topic_adventure_country": 0.50,
        "3-4 topic_adventure_city": 0.57, "5-6 topic_adventure_city": 0.44, "7-8 topic_adventure_city": 0.48, "9-10 topic_adventure_city": 0.49,
        "3-4 topic_adventure_sea": 0.54, "5-6 topic_adventure_sea": 0.41, "7-8 topic_adventure_sea": 0.44, "9-10 topic_adventure_sea": 0.50,
        "3-4 topic_adventure_sky": 0.60, "5-6 topic_adventure_sky": 0.45, "7-8 topic_adventure_sky": 0.48, "9-10 topic_adventure_sky": 0.51,
        "3-4 topic_adventure_wild": 0.49, "5-6 topic_adventure_wild": 0.33, "7-8 topic_adventure_wild": 0.40, "9-10 topic_adventure_wild": 0.45,
        "3-4 topic_adventure_treasure": 0.16, "5-6 topic_adventure_treasure": 0.27, "7-8 topic_adventure_treasure": 0.25, "9-10 topic_adventure_treasure": 0.31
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

    /// Dünyası olan bir konuda ilk okunan masalın en az beş sayfası o
    /// dünyayı anlatıyor. Vahşi doğa 4,5: mağara ve karlı vadi bu satırların
    /// (ot, karınca, toprak) dışında kalıyor, kendi satırları henüz yok.
    /// 3-4 Sporlar da 4,5: o yaşta masal altı sayfa, antrenörün pazarda geçen
    /// masalı oyun satırı almıyor.
    func testAFinishedWorldFillsFivePages() throws {
        let worlds: Set<ContentID> = [
            "topic_adventure_sky", "topic_adventure_sea", "topic_adventure_wild", "topic_adventure_city",
            "topic_adventure_country", "topic_learning_sports", "topic_learning_history"]
        for cell in try Self.shared.get().cells where worlds.contains(cell.topic) {
            let isShort = cell.topic == "topic_learning_sports" && cell.key.hasPrefix("3-4")
            let floor = cell.topic == "topic_adventure_wild" || isShort ? 4.5 : 5.0
            XCTAssertGreaterThanOrEqual(cell.worldPages, floor, cell.key)
        }
    }
}
