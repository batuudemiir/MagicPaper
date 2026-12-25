import XCTest
@testable import StoryEngine

/// Beş arkadaş kendi evleri olmayan dünyalara konuk gider (`CatalogCompanion.visits`).
///
/// Çocuk hem arkadaşı hem dünyayı seçtiyse ikisi de verilir. Konuk, orada
/// yaşıyormuş gibi konuşmaz: "ben buralıyım" diyen satır ona verilmez.
final class VisitingFriendTests: XCTestCase {

    private static let friends = ["companion_bear_001", "companion_fox_pilot_001", "companion_hedgehog_pilot_001",
                                  "companion_owl_pilot_001", "companion_city_cat_001"]
    private static let worlds: [(topic: String, mode: StoryMode)] = [
        ("topic_adventure_city", .adventure), ("topic_adventure_country", .adventure),
        ("topic_adventure_sky", .adventure), ("topic_learning_history", .learning)]

    private static let catalog = Result { try ContentCatalogLoader().load().catalog }
    private let selector = BlueprintSelector()
    private let binder = OfflineContentBinder()

    private func intent(_ mode: StoryMode, _ band: AgeBand, topic: String?, companion: String?,
                        seed: String = "konuk") -> OfflineStoryIntent {
        OfflineStoryIntent(childName: "Ada", companionID: companion.map { ContentID($0) }, seed: seed, mode: mode,
                           ageBand: band, subOption: topic, safety: .mostProtective)
    }

    private func mechanisms(_ world: (topic: String, mode: StoryMode), _ band: AgeBand, _ companion: String) throws -> Set<String> {
        let catalog = try Self.catalog.get()
        let probe = intent(world.mode, band, topic: world.topic, companion: companion)
        let (candidates, _) = selector.admissible(catalog: catalog, intent: probe)
        return Set(candidates.filter { (try? binder.bind(blueprint: $0, catalog: catalog, intent: probe)) != nil }
            .map { $0.mechanism ?? $0.id.rawValue })
    }

    func testThreeFriendsCanVisitEveryWorld() throws {
        for world in Self.worlds {
            for band in AgeBandResolver.bands {
                let able = try Self.friends.filter { try mechanisms(world, band, $0).count >= 2 }
                XCTAssertGreaterThanOrEqual(able.count, 3, "\(world.topic) \(band): \(able)")
            }
        }
    }

    func testAVisitorNeverSpeaksAsALocal() throws {
        let catalog = try Self.catalog.get()
        let local = Set(catalog.templates.flatMap(\.variants).filter(\.localCompanionOnly).map(\.id))
        XCTAssertFalse(local.isEmpty)
        var visits = 0
        for world in Self.worlds {
            for band in AgeBandResolver.bands {
                for friend in Self.friends where try !mechanisms(world, band, friend).isEmpty {
                    for index in 0..<5 {
                        let story = try OfflineStoryComposer().compose(catalog: catalog, intent: intent(
                            world.mode, band, topic: world.topic, companion: friend, seed: "konuk-\(index)"))
                        guard story.content.companion.isVisiting(story.content.setting) else { continue }
                        visits += 1
                        XCTAssertTrue(story.isClean, story.title)
                        XCTAssertTrue(local.isDisjoint(with: story.pages.flatMap(\.variantIDs)), story.title)
                    }
                }
            }
        }
        XCTAssertGreaterThan(visits, 100)
    }

    func testAVisitorComesOnlyWhenAskedFor() throws {
        let catalog = try Self.catalog.get()
        for world in Self.worlds {
            for band in AgeBandResolver.bands {
                for index in 0..<10 {
                    let story = try OfflineStoryComposer().compose(catalog: catalog, intent: intent(
                        world.mode, band, topic: world.topic, companion: nil, seed: "yerli-\(index)"))
                    XCTAssertFalse(story.content.companion.isVisiting(story.content.setting), story.title)
                }
            }
        }
    }

    /// Yalnız arkadaş seçildiyse masal onun kendi yerinde geçer: eski
    /// masallar yerinden oynamaz.
    func testAFriendAloneStaysAtHome() throws {
        let catalog = try Self.catalog.get()
        for friend in Self.friends {
            for band in AgeBandResolver.bands {
                for index in 0..<10 {
                    guard let story = try? OfflineStoryComposer().compose(catalog: catalog, intent: intent(
                        .adventure, band, topic: nil, companion: friend, seed: "ev-\(index)")) else { continue }
                    XCTAssertFalse(story.content.companion.isVisiting(story.content.setting), story.title)
                }
            }
        }
    }

    /// Her hücrede konuğa kalan satır, aynı cümleyi hep duymayacak kadar çok.
    func testVisitorsHaveEnoughLinesToMeetWith() throws {
        let catalog = try Self.catalog.get()
        var cells: [String: Int] = [:]
        for template in catalog.templates where template.arc == .standard && template.ageBand != nil {
            guard let beat = template.realizesBeat, beat == .meetCompanion || beat == .companionOffers else { continue }
            for line in template.variants where line.suits(nature: .animal) && line.settingTags.isEmpty {
                guard let length = line.lengthClass else { continue }
                for role in line.castRoles.isEmpty ? Set(CompanionRole.allCases) : line.castRoles {
                    let key = "\(template.ageBand!) \(beat.rawValue) \(length.rawValue) \(role.rawValue)"
                    cells[key, default: 0] += line.localCompanionOnly ? 0 : 1
                }
            }
        }
        XCTAssertFalse(cells.isEmpty)
        for (cell, count) in cells.sorted(by: { $0.key < $1.key }) {
            XCTAssertGreaterThanOrEqual(count, 6, cell)
        }
    }

    /// Oralı gibi konuşan satır işaretli olmalı; işaretsizse konuk da söyler.
    func testALineSpokenByALocalIsMarked() throws {
        let phrases = ["burada böyle", "buranın selam", "buranın kuş", "buranın şarkı", "senin ülken", "uzaktan gelmiş"]
        let lines = try Self.catalog.get().templates
            .filter { $0.realizesBeat == .meetCompanion || $0.realizesBeat == .companionOffers }
            .flatMap(\.variants).filter { !$0.settingTags.isEmpty && !$0.localCompanionOnly }
        for line in lines {
            let text = line.text.lowercased(with: Locale(identifier: "tr_TR"))
            XCTAssertNil(phrases.first(where: text.contains), "\(line.id): \(line.text)")
        }
    }
}
