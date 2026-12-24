import XCTest
import StoryEngine
@testable import MagicPaper

/// Masal yazma adımlarının cevapları bir kez hesaplanır (23 Aralık 2026,
/// donma analizi): ısınmış bellek kataloğu bir daha taramaz ve motorun
/// kendisiyle aynı cevabı verir.
final class StoryChoiceMemoTests: XCTestCase {
    private static let catalog = Result { try ContentCatalogLoader().load().catalog }
    private let child = StoryChoiceMemo.Child(band: AgeBandResolver.band(forAge: 5), safety: .mostProtective)

    /// Bir çocuğun üç adımda sorduğu her şey.
    private func askEverything(_ memo: StoryChoiceMemo, _ catalog: ContentCatalog) {
        for mode in memo.modes(for: child, in: catalog) {
            _ = memo.relations(for: child, mode: mode, in: catalog)
            _ = memo.occasions(for: child, mode: mode, in: catalog)
            _ = memo.companions(for: child, mode: mode, topicID: nil, in: catalog)
            for topic in memo.topics(for: child, mode: mode, in: catalog) {
                _ = memo.companions(for: child, mode: mode, topicID: topic.id.rawValue, in: catalog)
            }
        }
    }

    func testWarmedAnswersNeedNoFurtherScan() throws {
        let catalog = try Self.catalog.get()
        let memo = StoryChoiceMemo()
        memo.warm(child, in: catalog)
        let scans = memo.scanCount
        XCTAssertGreaterThan(scans, 0)
        askEverything(memo, catalog)
        memo.warm(child, in: catalog)
        XCTAssertEqual(memo.scanCount, scans)
    }

    func testAnswersMatchTheEngine() throws {
        let catalog = try Self.catalog.get()
        let memo = StoryChoiceMemo()
        memo.warm(child, in: catalog)
        let selector = BlueprintSelector()
        XCTAssertEqual(memo.modes(for: child, in: catalog),
                       selector.availableModes(catalog: catalog, ageBand: child.band, safety: child.safety))
        let mode = StoryMode.adventure
        let topics = memo.topics(for: child, mode: mode, in: catalog)
        XCTAssertFalse(topics.isEmpty)
        for topic in topics {
            let direct = selector.companionCandidates(catalog: catalog, intent: OfflineStoryIntent(
                childName: "", seed: "candidates", mode: mode, ageBand: child.band,
                subOption: topic.id.rawValue, safety: child.safety), idea: nil)
            XCTAssertEqual(memo.companions(for: child, mode: mode, topicID: topic.id.rawValue, in: catalog), direct)
        }
    }

    /// Yaş ya da güvenlik ayarı değişince eski cevap verilmez.
    func testAnotherChildIsAskedAgain() throws {
        let catalog = try Self.catalog.get()
        let memo = StoryChoiceMemo()
        _ = memo.modes(for: child, in: catalog)
        _ = memo.modes(for: .init(band: AgeBandResolver.band(forAge: 8), safety: .mostProtective), in: catalog)
        _ = memo.modes(for: .init(band: child.band, safety: nil), in: catalog)
        XCTAssertEqual(memo.scanCount, 3)
    }
}
