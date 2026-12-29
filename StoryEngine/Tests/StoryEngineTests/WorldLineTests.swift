import XCTest
@testable import StoryEngine

/// Dünya satırları (19 Kasım 2026): bir satır yalnızca belirli bir dünyanın
/// mekânında okunabilir (`settingTags`). Kural esnemiyor: şehir satırı
/// ormanda yanlış bir sayfa değil, başka bir masalın sayfası. O dünyanın
/// mekânındaysa seçici satırı öne alır; havuz sayımı değişmez.
final class WorldLineTests: XCTestCase {

    private func catalog() throws -> ContentCatalog {
        try ContentCatalogLoader().load().catalog
    }

    private func line(_ id: String, world: String? = nil) throws -> CatalogVariant {
        let worldKey = world.map { ",\"settingTags\":[\"\($0)\"]" } ?? ""
        return try JSONDecoder().decode(CatalogVariant.self, from: Data("""
        {"id":"\(id)","text":"{{child.name}} durdu.","lengthClass":"solo"\(worldKey)}
        """.utf8))
    }

    private func content(settingID: String, _ catalog: ContentCatalog) throws -> BoundContent {
        BoundContent(
            setting: try XCTUnwrap(catalog.settings.first { $0.id.rawValue == settingID }),
            companion: try XCTUnwrap(catalog.companions.first { $0.castRoles.contains(.guide) }),
            discovery: try XCTUnwrap(catalog.objects.first { !$0.traits.isEmpty }),
            castRole: .guide)
    }

    func testTheKeyIsReadAndAPlainLineSuitsEveryWorld() throws {
        XCTAssertTrue(CatalogVariant.decodedKeys.contains("settingTags"))
        let catalog = try catalog()
        let square = try XCTUnwrap(catalog.settings.first { $0.id.rawValue == "setting_clock_square_001" })
        let forest = try XCTUnwrap(catalog.settings.first { $0.id.rawValue == "setting_whispering_forest_001" })
        let plain = try line("plain")
        let city = try line("city", world: "city")
        XCTAssertTrue(plain.suits(world: square))
        XCTAssertTrue(plain.suits(world: forest))
        XCTAssertTrue(city.suits(world: square))
        XCTAssertFalse(city.suits(world: forest))
    }

    /// Esnemiyor: havuzda başka satır kalmasa bile şehir satırı ormana gitmez.
    func testAWorldLineNeverReachesAnotherWorld() throws {
        let catalog = try catalog()
        let forest = try content(settingID: "setting_whispering_forest_001", catalog)
        let pool = try OfflineStoryComposer.pool(
            from: [try line("plain"), try line("city", world: "city")],
            realizing: .noticeAnomaly, wanting: .solo, after: nil,
            onPage: 1, content: forest, register: nil)
        XCTAssertEqual(pool.map(\.id.rawValue), ["plain"])
        XCTAssertThrowsError(try OfflineStoryComposer.pool(
            from: [try line("city", world: "city")],
            realizing: .noticeAnomaly, wanting: .solo, after: nil,
            onPage: 1, content: forest, register: nil))
    }

    /// Kendi dünyasında havuz iki satırı da sayar, seçim dünya satırını alır.
    func testInItsOwnWorldTheWorldLineIsPreferredButThePoolIsUnchanged() throws {
        let catalog = try catalog()
        let square = try content(settingID: "setting_clock_square_001", catalog)
        let lines = [try line("plain_a"), try line("plain_b"), try line("city", world: "city")]
        let pool = try OfflineStoryComposer.pool(
            from: lines, realizing: .noticeAnomaly, wanting: .solo, after: nil,
            onPage: 1, content: square, register: nil)
        XCTAssertEqual(pool.count, 3)
        for seed in ["a", "b", "c", "d", "e"] {
            let chosen = try OfflineStoryComposer.chooseVariant(
                from: lines, realizing: .noticeAnomaly, wanting: .solo, after: nil,
                onPage: 1, content: square, register: nil, seed: seed, salt: "t")
            XCTAssertEqual(chosen.id.rawValue, "city")
        }
    }

    private func chosen(_ lines: [CatalogVariant], read: Set<ContentID>) throws -> String {
        let square = try content(settingID: "setting_clock_square_001", catalog())
        return try OfflineStoryComposer.chooseVariant(
            from: lines, realizing: .noticeAnomaly, wanting: .solo, after: nil,
            onPage: 1, content: square, register: nil,
            recentVariants: [read], seed: "a", salt: "t").id.rawValue
    }

    /// 24 Aralık 2026: dünya satırı okunmuşsa öncelik almaz. Az sayıda dünya
    /// satırı olan bir dünyada hep aynı satır dönüyordu.
    func testAReadWorldLineGivesWayToAnUnreadPlainLine() throws {
        XCTAssertEqual(try chosen([line("plain_a"), line("city", world: "city")], read: ["city"]), "plain_a")
    }

    func testAnUnreadWorldLineStillComesFirst() throws {
        XCTAssertEqual(try chosen(
            [line("plain_a"), line("city_1", world: "city"), line("city_2", world: "city")],
            read: ["city_1"]), "city_2")
    }

    func testAReadWorldLineIsStillUsedWhenNothingElseExists() throws {
        XCTAssertEqual(try chosen([line("city", world: "city")], read: ["city"]), "city")
    }

    /// Yeni üç dünya her bantta sayfa 1'i ve kapanışı kendi satırıyla taşıyor.
    func testEveryNewWorldHasItsOwnOpeningAndClosingInEveryBand() throws {
        let catalog = try catalog()
        for world in ["city", "country", "history"] {
            for band in ["3-4", "5-6", "7-8", "9-10"] {
                for beat in [StoryBeat.noticeAnomaly, .warmClose] {
                    let count = catalog.templates
                        .filter { $0.realizesBeat == beat && $0.ageBand.map { "\($0.lowerBound)-\($0.upperBound)" } == band }
                        .flatMap(\.variants)
                        .filter { $0.settingTags.contains(ContentTag(world)) }
                        .count
                    XCTAssertGreaterThanOrEqual(count, 3, "\(world) \(band) \(beat.rawValue)")
                }
            }
        }
    }

    private static let finishedWorlds = ["space", "sea", "sports", "nature", "city", "country", "history",
        "dinosaur", "pirate", "car", "palace"]

    /// Biten dünya orta sayfalarda da konuşuyor: her yaşta, sayfanın her
    /// uzunluğunda en az üç satır (25 Aralık 2026).
    func testEveryFinishedWorldSpeaksOnTheMiddlePages() throws {
        let templates = try catalog().templates.filter { $0.id.rawValue.hasPrefix("corpus_") }
        for band in ["3-4", "5-6", "7-8", "9-10"] {
            for beat in [StoryBeat.meetCompanion, .obstacleRaises, .commit, .firstAttempt, .succeed] {
                let lines = templates
                    .filter { $0.realizesBeat == beat && $0.ageBand.map { "\($0.lowerBound)-\($0.upperBound)" } == band }
                    .flatMap(\.variants)
                XCTAssertFalse(lines.isEmpty, "\(band) \(beat.rawValue)")
                for length in Set(lines.compactMap(\.lengthClass)) {
                    for world in Self.finishedWorlds {
                        let count = lines
                            .filter { $0.lengthClass == length && $0.settingTags.contains(ContentTag(world)) }
                            .count
                        XCTAssertGreaterThanOrEqual(
                            count, 3, "\(world) \(band) \(beat.rawValue) \(length.rawValue)")
                    }
                }
            }
        }
    }

    /// Meslekler masalı işi anlatır. Köyde geçse de orman satırı hiçbir ustaya,
    /// oyun satırı antrenörden başkasına gitmez (25 Aralık 2026: öğretmenle
    /// sabır masalında çocuk çamurda karınca izliyordu).
    func testAStoryAboutAJobKeepsForestAndGameLinesOut() throws {
        let catalog = try catalog()
        let jobs = Set(catalog.companions.compactMap(\.occupation))
        XCTAssertTrue(jobs.contains("coach"))
        let lines = catalog.templates.flatMap(\.variants)
        let forest = lines.filter { $0.settingTags.contains("nature") }
        let game = lines.filter { $0.settingTags.contains("sports") }
        XCTAssertFalse(forest.isEmpty)
        XCTAssertFalse(game.isEmpty)
        for job in jobs {
            XCTAssertEqual(forest.filter { $0.suits(occupation: job) }.map(\.id), [], job.rawValue)
            guard job != "coach" else { continue }
            XCTAssertEqual(game.filter { $0.suits(occupation: job) }.map(\.id), [], job.rawValue)
        }
        XCTAssertTrue(game.allSatisfy { $0.suits(occupation: "coach") && $0.suits(occupation: nil) })
        XCTAssertTrue(forest.allSatisfy { $0.suits(occupation: nil) })
    }

    /// Orman satırı pazara gitmez: orada ot, çamur ve karınca izi yok.
    func testNoForestLineReachesTheMarket() throws {
        let catalog = try catalog()
        let market = try XCTUnwrap(catalog.settings.first { $0.id.rawValue == "setting_market_001" })
        let hamlet = try XCTUnwrap(catalog.settings.first { $0.id.rawValue == "setting_village_001" })
        let forest = catalog.templates.flatMap(\.variants).filter { $0.settingTags.contains("nature") }
        XCTAssertFalse(forest.isEmpty)
        XCTAssertEqual(forest.filter { $0.suits(world: market) }.map(\.id), [])
        XCTAssertFalse(forest.filter { $0.suits(world: hamlet) }.isEmpty)
    }

    private func text(_ id: String, _ text: String, world: String? = nil) throws -> CatalogVariant {
        let worldKey = world.map { ",\"settingTags\":[\"\($0)\"]" } ?? ""
        return try JSONDecoder().decode(CatalogVariant.self, from: Data("""
        {"id":"\(id)","text":"\(text)","lengthClass":"solo"\(worldKey)}
        """.utf8))
    }

    private func pick(
        _ lines: [CatalogVariant], names: [String] = [], used: Set<String> = []
    ) throws -> String {
        let square = try content(settingID: "setting_clock_square_001", catalog())
        return try OfflineStoryComposer.chooseVariant(
            from: lines, realizing: .noticeAnomaly, wanting: .solo, after: nil,
            onPage: 1, content: square, register: nil, usedInStory: used,
            names: names, seed: "a", salt: "t").id.rawValue
    }

    /// Çocuğun adı Yağmur'sa "yağmur başlamıştı" satırı seçilmez: iki Yağmur
    /// birbirine karışır. Başka satır yoksa yine okunur.
    func testALineThatUsesTheChildsNameAsAWordGivesWay() throws {
        let rain = try text("rain", "Yağmurun sesi geldi, {{child.name}} dinledi.", world: "city")
        let plain = try text("plain", "{{child.name}} durdu ve sustu.")
        XCTAssertEqual(try pick([rain, plain], names: ["Can"]), "rain")
        XCTAssertEqual(try pick([rain, plain], names: ["Yağmur"]), "plain")
        XCTAssertEqual(try pick([rain], names: ["Yağmur"]), "rain")
        let soil = try text("soil", "{{child.name}} toprağı kokladı.", world: "city")
        XCTAssertEqual(try pick([soil, plain], names: ["Toprak"]), "plain")
        // Kısa ad: "Su" suyu yakalar, "sustu"yu yakalamaz.
        let water = try text("water", "{{child.name}} suyu gördü.", world: "city")
        XCTAssertEqual(try pick([water, plain], names: ["Su"]), "plain")
        let light = try text("light", "Işık yandı.", world: "city")
        XCTAssertEqual(try pick([light, plain], names: ["Işık"]), "plain")
    }

    /// Dünya satırlarının hepsi bu masalda okunmuş bir cümleyi taşıyorsa genel
    /// havuza dönülür.
    func testARepeatedSentenceInEveryWorldLineFallsBackToThePlainPool() throws {
        let world = try text("city", "Tramvay çan çalarak yavaşça geçti.", world: "city")
        let plain = try text("plain", "{{child.name}} durdu.")
        let used = OfflineStoryComposer.sentenceKeys(world.text)
        XCTAssertEqual(try pick([world, plain], used: used), "plain")
    }

    /// "Kırmızı Tobun" değil "Kırmızı Topun": tek heceli top yumuşamaz.
    func testTheBallKeepsItsLastLetter() throws {
        for id in ["object_ball_001", "object_blinking_ball_001"] {
            let ball = try XCTUnwrap(catalog().objects.first { $0.id.rawValue == id })
            XCTAssertTrue(ball.blocksSoftening, id)
        }
    }
}
