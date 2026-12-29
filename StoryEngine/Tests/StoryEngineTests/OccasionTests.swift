import XCTest
@testable import StoryEngine

/// E6: special days. Their blueprints and lines live in a layer of their own
/// (`occasion_library_v1.json`), are chosen only when a day is asked for, and
/// leave every other book as it was.
final class OccasionTests: XCTestCase {

    private static let b34 = AgeBand(lowerBound: 3, upperBound: 4)
    private static let b56 = AgeBand(lowerBound: 5, upperBound: 6)
    private static let b78 = AgeBand(lowerBound: 7, upperBound: 8)
    private static let b910 = AgeBand(lowerBound: 9, upperBound: 10)

    private static let birthday: ContentID = "occasion_birthday"
    private static let school: ContentID = "occasion_first_school_day"
    private static let sibling: ContentID = "occasion_new_sibling"
    private static let tooth: ContentID = "occasion_first_lost_tooth"
    private static let storyDay: ContentID = "occasion_story_day"
    private static let childrensDay: ContentID = "occasion_childrens_day"
    private static let summer: ContentID = "occasion_summer_holiday"
    private static let backToSchool: ContentID = "occasion_back_to_school"
    private static let calendar: Set<ContentID> = [storyDay, childrensDay, summer, backToSchool]
    private static let bands = [b34, b56, b78, b910]

    private func catalog() throws -> ContentCatalog {
        try ContentCatalogLoader().load().catalog
    }

    private func mode(of blueprint: CatalogBlueprint, in catalog: ContentCatalog) -> StoryMode? {
        catalog.storyModes.first { $0.admits(blueprint) }?.mode
    }

    private func compose(
        _ kind: ContentID, band: AgeBand, mode: StoryMode?, seed: String,
        sibling: FamilyCast? = nil, recall: RecallHistory? = nil, catalog: ContentCatalog
    ) throws -> ComposedStory {
        try OfflineStoryComposer().compose(
            catalog: catalog,
            intent: OfflineStoryIntent(childName: "İrem", seed: seed, mode: mode, ageBand: band,
                                       recall: recall, occasion: OccasionRequest(kind: kind, sibling: sibling)))
    }

    // MARK: - No occasion, no change

    /// Without an occasion nothing joins the seed or the fingerprint, and no
    /// ordinary story ever picks a special-day blueprint or line.
    func testNoOrdinaryStoryEverUsesTheOccasionLayer() throws {
        let catalog = try catalog()
        XCTAssertEqual(OfflineStoryComposer.occasionKey(nil), [])
        let occasionBlueprints = Set(catalog.occasions.blueprints.map(\.blueprint.id))
        let occasionLines = Set(catalog.occasions.templates.flatMap(\.template.variants).map(\.id))
        XCTAssertFalse(occasionBlueprints.isEmpty)
        for band in Self.bands {
            for mode in StoryMode.allCases {
                for seed in (1...30).map({ "ordinary-\($0)" }) {
                    guard let story = try? OfflineStoryComposer().compose(
                        catalog: catalog,
                        intent: OfflineStoryIntent(childName: "İrem", seed: seed, mode: mode, ageBand: band))
                    else { continue }
                    XCTAssertFalse(occasionBlueprints.contains(story.blueprintID), "\(band) \(mode) \(seed)")
                    XCTAssertTrue(occasionLines.isDisjoint(with: story.pages.flatMap(\.variantIDs)), "\(band) \(mode) \(seed)")
                }
            }
        }
    }

    // MARK: - Every day, every band

    func testEveryOccasionWritesACleanStoryInItsBands() throws {
        let catalog = try catalog()
        var failures: [String] = []
        for entry in catalog.occasions.blueprints {
            let blueprint = entry.blueprint
            let mode = mode(of: blueprint, in: catalog)
            XCTAssertNotNil(mode, blueprint.id.rawValue)
            for seed in ["a", "b", "c", "d"] {
                do {
                    let story = try compose(entry.occasion, band: blueprint.ageRange, mode: mode,
                                            seed: "\(blueprint.id.rawValue)-\(seed)", catalog: catalog)
                    let ids = Set(catalog.occasions.blueprints.filter { $0.occasion == entry.occasion }.map(\.blueprint.id))
                    if !ids.contains(story.blueprintID) { failures.append("\(blueprint.id): wrong blueprint") }
                    if !story.isClean { failures.append("\(blueprint.id) \(seed): not clean") }
                    let first = story.pages.first?.variantIDs ?? []
                    let last = story.pages.last?.variantIDs ?? []
                    if !first.contains(where: { $0.rawValue.hasPrefix("occ_") }) { failures.append("\(blueprint.id): no opening line") }
                    if !last.contains(where: { $0.rawValue.hasPrefix("occ_") }) { failures.append("\(blueprint.id): no closing line") }
                    if blueprint.arc == .bedtime, let text = story.pages.last?.text, !CalmEnding.isCalm(text) {
                        failures.append("\(blueprint.id) \(seed): closing not calm")
                    }
                } catch {
                    failures.append("\(blueprint.id) \(seed): \(error)")
                }
            }
        }
        XCTAssertTrue(failures.isEmpty, failures.joined(separator: "\n"))
    }

    /// Where each day is offered. The calendar days are adventures at every
    /// age. A birthday and the first school day are adventures from 5, bedtime
    /// at 3-4. A new sibling is bedtime at every age, and so is the first tooth,
    /// which nobody loses at 9.
    func testWhereEachDayIsOffered() throws {
        let catalog = try catalog()
        func offered(_ mode: StoryMode, _ band: AgeBand) -> Set<ContentID> {
            Set(BlueprintSelector().availableOccasions(
                catalog: catalog,
                intent: OfflineStoryIntent(childName: "İrem", seed: "offer", mode: mode, ageBand: band)).map(\.id))
        }
        XCTAssertEqual(offered(.adventure, Self.b34), Self.calendar)
        XCTAssertEqual(offered(.bedtime, Self.b34), [Self.birthday, Self.school, Self.sibling, Self.tooth])
        for band in [Self.b56, Self.b78, Self.b910] {
            XCTAssertEqual(offered(.adventure, band), Self.calendar.union([Self.birthday, Self.school]), "\(band)")
        }
        XCTAssertEqual(offered(.bedtime, Self.b56), [Self.sibling, Self.tooth])
        XCTAssertEqual(offered(.bedtime, Self.b78), [Self.sibling, Self.tooth])
        XCTAssertEqual(offered(.bedtime, Self.b910), [Self.sibling])
        for band in Self.bands { XCTAssertEqual(offered(.learning, band), [], "\(band)") }
    }

    /// A calendar day is told in the middle of the book too: its own lines open
    /// the story, decide, succeed and close it.
    func testACalendarDayIsPresentThroughTheStory() throws {
        let catalog = try catalog()
        for kind in Self.calendar.sorted(by: { $0.rawValue < $1.rawValue }) {
            for band in Self.bands {
                let story = try compose(kind, band: band, mode: .adventure, seed: "through", catalog: catalog)
                let pages = story.pages.filter { $0.variantIDs.contains { $0.rawValue.hasPrefix("occ_") } }
                XCTAssertEqual(pages.count, 4, "\(kind) \(band)")
            }
        }
    }

    /// Lines that say sun, crickets or a school bag are not set on the moon.
    func testADayWithPlacesOfItsOwnStaysInThem() throws {
        let catalog = try catalog()
        for entry in catalog.occasions.blueprints where !entry.blueprint.settingTags.isEmpty {
            for seed in 1...20 {
                let story = try compose(entry.occasion, band: entry.blueprint.ageRange, mode: .adventure,
                                        seed: "place-\(seed)", catalog: catalog)
                XCTAssertFalse(entry.blueprint.settingTags.isDisjoint(with: story.content.setting.tags),
                               "\(entry.blueprint.id): \(story.content.setting.id)")
            }
        }
        XCTAssertTrue(catalog.blueprints.allSatisfy(\.settingTags.isEmpty), "ordinary stories are set as before")
    }

    /// The default parent setting (calm, every topic avoided) still offers the
    /// days: their shapes have no tense page.
    func testTheMostProtectiveSettingStillOffersTheDays() throws {
        let catalog = try catalog()
        let offered = BlueprintSelector().availableOccasions(
            catalog: catalog,
            intent: OfflineStoryIntent(childName: "İrem", seed: "offer", mode: .adventure,
                                       ageBand: Self.b56, safety: .mostProtective)).map(\.id)
        XCTAssertEqual(Set(offered), Self.calendar.union([Self.birthday, Self.school]))
    }

    // MARK: - When it cannot be written

    func testAnOccasionThatCannotBeWrittenIsATypedError() throws {
        let catalog = try catalog()
        for (kind, band, mode) in [(Self.tooth, Self.b910, StoryMode.bedtime),
                                   (Self.tooth, Self.b56, .adventure),
                                   (ContentID("occasion_unknown"), Self.b56, .bedtime)] {
            XCTAssertThrowsError(try compose(kind, band: band, mode: mode, seed: "x", catalog: catalog)) { error in
                guard case OfflineSelectionError.noOccasionStory = error else {
                    return XCTFail("\(kind) \(band): \(error)")
                }
            }
        }
    }

    // MARK: - The new sibling

    func testTheNewSiblingStoryNamesTheSiblingOrSaysLittleSibling() throws {
        let catalog = try catalog()
        for band in Self.bands {
            for seed in ["k1", "k2", "k3"] {
                let named = try compose(Self.sibling, band: band, mode: .bedtime, seed: seed,
                                        sibling: FamilyCast(name: "Ela", relation: .sibling), catalog: catalog)
                let plain = try compose(Self.sibling, band: band, mode: .bedtime, seed: seed, catalog: catalog)
                let namedText = named.pages.map(\.text).joined(separator: " ")
                let plainText = plain.pages.map(\.text).joined(separator: " ")
                XCTAssertTrue(namedText.contains("Ela"), "\(band) \(seed)")
                XCTAssertFalse(plainText.contains("Ela"))
                XCTAssertTrue(plainText.lowercased(with: Locale(identifier: "tr_TR")).contains("kardeş"), "\(band) \(seed)")
                XCTAssertTrue(named.isClean && plain.isClean)
                XCTAssertNotEqual(named.fingerprint, plain.fingerprint)
            }
        }
    }

    // MARK: - No recall on a special day

    func testASpecialDayGetsNoRecallLine() throws {
        let catalog = try catalog()
        let plain = try compose(Self.birthday, band: Self.b56, mode: .adventure, seed: "r1", catalog: catalog)
        let history = RecallHistory(
            companions: [plain.content.companion.id: .init(storyCount: 3, firstSettingID: plain.content.setting.id)],
            visitedSettings: [plain.content.setting.id])
        let withHistory = try compose(Self.birthday, band: Self.b56, mode: .adventure, seed: "r1",
                                      recall: history, catalog: catalog)
        XCTAssertNil(withHistory.recallLineID)
        XCTAssertEqual(withHistory.fingerprint, plain.fingerprint)
    }

    // MARK: - The catalog

    func testTheShippedLayerPassesItsChecks() throws {
        let catalog = try catalog()
        XCTAssertEqual(catalog.occasions.kinds.count, 8)
        XCTAssertEqual(catalog.occasions.blueprints.count, 31)
        let issues = CatalogIntegrityChecker().checkOccasions(catalog)
        XCTAssertTrue(issues.isEmpty, issues.map(\.message).joined(separator: "\n"))
    }

    func testTheCheckerReportsBrokenLines() throws {
        let catalog = try catalog()
        let variant = try JSONDecoder().decode(
            CatalogVariant.self,
            from: Data(#"{"id": "occ_broken_01", "text": "{{family.name}} yarın gelecek mi?"}"#.utf8))
        let broken = OccasionCatalog(
            kinds: catalog.occasions.kinds,
            blueprints: catalog.occasions.blueprints,
            templates: catalog.occasions.templates + [
                OccasionTemplate(occasion: "occasion_nowhere", template: CatalogTemplate(
                    id: "occ_tpl_broken", role: .emotionalEnding, realizesBeat: .warmClose,
                    variants: [variant],
                    ageBand: Self.b56))
            ])
        let rebuilt = ContentCatalog(version: "test", storyModes: catalog.storyModes, occasions: broken)
        let codes = Set(CatalogIntegrityChecker().checkOccasions(rebuilt).map(\.code))
        XCTAssertTrue(codes.isSuperset(of: ["occasion_unknown", "occasion_unknown_slot", "occasion_open_ending"]), "\(codes)")
    }

    func testTheLinesKeepTheLanguageRules() throws {
        let banned = ["—", "üret", "oluştur", "yapay zeka", "hemen", "anında", "saniyeler içinde",
                      "diş perisi", "doktor", "ilaç"]
        for entry in try catalog().occasions.templates {
            for variant in entry.template.variants {
                // Kelime başında aranır: "yanında" "anında" değildir.
                let text = variant.text.lowercased(with: Locale(identifier: "tr_TR"))
                for word in banned {
                    XCTAssertNil(text.range(of: "(?<![a-zçğıöşü])" + NSRegularExpression.escapedPattern(for: word),
                                            options: .regularExpression),
                                 "\(variant.id): \(word)")
                }
            }
        }
    }
}
