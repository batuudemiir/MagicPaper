import StoryEngine
import XCTest
@testable import MagicPaper

/// Her masalın sonunda bir oyun vardır (karar: 25 Aralık 2026, Batuhan) ve aynı oyun üst
/// üste gelmez.
final class StoryGamePickTests: XCTestCase {

    private func next(_ history: inout StoryGameHistory, own: StoryGame? = nil, book: Bool = false,
                      pool: [StoryGame] = StoryGame.pool(age: 7), story: UUID = UUID()) -> StoryGame {
        let game = StoryGame.day(own: own, keepsOwn: book, pool: pool, story: story, history: history)
        history.add(game, story: story)
        return game
    }

    func testFiveFriendsTable() {
        let table: [String: StoryGame?] = ["A1": .steps, "A2": .sign, "A3": .retrace, "L1": .bells, "L2": .twoSides,
                                           "L3": .drop, "U1": nil, "U2": nil, "U3": nil]
        for (structure, game) in table {
            XCTAssertEqual(StoryGame.own(blueprintID: structure, family: nil), game, structure)
            XCTAssertEqual(StoryGame.isFriendsBook(structure), game != nil)
        }
    }

    func testFamilyTable() {
        let table: [NarrativeFamily: StoryGame] = [.appeal: .sign, .charge: .drop, .unexplained: .shadow,
                                                   .misreading: .twoSides, .threshold: .steps, .absence: .retrace]
        XCTAssertEqual(table.count, NarrativeFamily.allCases.count)
        for (family, game) in table {
            XCTAssertEqual(StoryGame.own(blueprintID: "bp_x", family: family), game, family.rawValue)
        }
    }

    func testThePoolNeverIsEmptyAndHoldsNoOwnOnlyOrNightGame() {
        for age in [nil, 0, 3, 4, 5, 7, 8, 10, 40] as [Int?] {
            for pictures in [0, 2, 3] {
                for word in [false, true] {
                    let pool = StoryGame.pool(age: age, pictures: pictures, hasWord: word)
                    XCTAssertTrue(pool.contains(.paperStage))
                    XCTAssertEqual(Set(pool).count, pool.count)
                    XCTAssertFalse(pool.contains(where: \.isNight))
                }
            }
        }
        XCTAssertFalse(StoryGame.pool(age: nil).contains(.shadow))
        XCTAssertFalse(StoryGame.pool(age: 4).contains(.shadow))
        XCTAssertTrue(StoryGame.pool(age: 5).contains(.shadow))
        XCTAssertFalse(StoryGame.pool(age: 3).contains(.bells))
    }

    func testStoriesWithoutTheirOwnGameNeverRepeatInARow() {
        var history = StoryGameHistory()
        let games = (0..<20).map { _ in next(&history) }
        for (a, b) in zip(games, games.dropFirst()) { XCTAssertNotEqual(a, b) }
        XCTAssertEqual(Set(games), Set(StoryGame.pool(age: 7)), "havuzdaki her oyun gelir")
    }

    func testTheSameStoryKeepsItsGame() {
        var history = StoryGameHistory()
        let story = UUID(), game = next(&history, story: story)
        for _ in 0..<5 { _ = next(&history) }
        XCTAssertEqual(next(&history, story: story), game)
    }

    func testAnEngineGameRestsForThreeStories() {
        var history = StoryGameHistory()
        XCTAssertEqual(next(&history, own: .drop), .drop)
        for _ in 0..<3 { XCTAssertNotEqual(next(&history, own: .drop), .drop) }
        XCTAssertEqual(next(&history, own: .drop), .drop)
    }

    func testAFriendsBookOpensWithItsOwnGameEveryTime() {
        var history = StoryGameHistory()
        for _ in 0..<4 { XCTAssertEqual(next(&history, own: .steps, book: true), .steps) }
    }

    func testARereadFriendsBookAlternatesWithItsPictures() {
        var history = StoryGameHistory()
        let story = UUID()
        let games = (0..<4).map { _ in next(&history, own: .steps, book: true, pool: [.order, .paperStage], story: story) }
        XCTAssertEqual(games, [.steps, .order, .steps, .order])
        var without = StoryGameHistory()
        for _ in 0..<3 { XCTAssertEqual(next(&without, own: .steps, book: true, pool: [.paperStage], story: story), .steps) }
    }

    func testNightsDoNotCountAsDays() {
        var history = StoryGameHistory()
        XCTAssertEqual(StoryGame.night(history: history), .blanket)
        _ = next(&history, own: .drop)
        for _ in 0..<3 {
            let night = StoryGame.night(history: history)
            XCTAssertTrue(night.isNight)
            history.add(night, story: UUID())
        }
        XCTAssertNotEqual(next(&history, own: .drop), .drop, "geceler dinlenmeden sayılmaz")
        XCTAssertEqual(history.nights.map(\.game), [.blanket, .stars, .blanket])
    }

    func testAnOldOrBrokenHistoryStillGivesAGame() throws {
        let id = UUID().uuidString
        let old = Data(#"{"entries":[{"story":"\#(id)","game":"knock"},{"game":"sign"},{"story":"\#(id)","game":"sign"}]}"#.utf8)
        XCTAssertEqual(try JSONDecoder().decode(StoryGameHistory.self, from: old).entries.map(\.game), [.sign])

        let folder = "GamesTest-\(UUID().uuidString)", store = StoryGameHistoryStore(subdirectory: folder), child = UUID()
        let url = try XCTUnwrap(StoryEngineStorage.directory(folder))
        defer { try? FileManager.default.removeItem(at: url) }
        try Data("bozuk".utf8).write(to: url.appendingPathComponent("\(child.uuidString).json"))
        XCTAssertEqual(store.history(for: child), StoryGameHistory())
        store.record(.bells, story: UUID(), for: child)
        XCTAssertEqual(store.history(for: child).days.map(\.game), [.bells])
        XCTAssertTrue(store.history(for: UUID()).entries.isEmpty, "kardeşin geçmişi ayrı")
        store.delete(for: child)
        XCTAssertTrue(store.history(for: child).entries.isEmpty)
    }

    func testTheHistoryStaysSmall() {
        var history = StoryGameHistory()
        for _ in 0..<(StoryGameHistory.limit + 20) { history.add(.sign, story: UUID()) }
        XCTAssertEqual(history.entries.count, StoryGameHistory.limit)
    }

    func testEveryShippedStoryGetsAGame() throws {
        let payload = try XCTUnwrap(JSONSerialization.jsonObject(with: P56BundledSource.bundledBytes()) as? [String: Any])
        let books = try XCTUnwrap(payload["books"] as? [[String: Any]])
        XCTAssertEqual(books.count, 90)
        for book in books {
            let structure = try XCTUnwrap(book["structureID"] as? String)
            XCTAssertEqual(StoryGame.own(blueprintID: structure, family: nil) != nil, !structure.hasPrefix("U"), structure)
        }
        for blueprint in try ContentCatalogLoader().load().catalog.blueprints {
            let family = try XCTUnwrap(blueprint.family, "\(blueprint.id)")
            XCTAssertNotNil(StoryGame.own(blueprintID: "\(blueprint.id)", family: family), "\(blueprint.id)")
        }
    }

    func testFamilyComesFromTheCatalogNotTheName() throws {
        let catalog = try ContentCatalogLoader().load().catalog
        XCTAssertEqual(OfflineStoryService.family(of: "bp_charge_tending_001", in: catalog), .charge)
        // Uyku yayındaki masallar gündüz havuzdan oyun alır.
        for blueprint in catalog.blueprints where blueprint.arc == .bedtime {
            XCTAssertNil(OfflineStoryService.family(of: "\(blueprint.id)", in: catalog), "\(blueprint.id)")
        }
        XCTAssertTrue(catalog.blueprints.contains { $0.arc == .bedtime })
        XCTAssertNil(OfflineStoryService.family(of: "bp_yeni_001", in: catalog))
    }

    // MARK: - Masaldan oyuna geçenler

    /// Masallar'ın her masalında, metninde geçen ve hecelenebilen tek bir kelime var.
    func testEveryTaleHasItsOwnWord() throws {
        let url = try XCTUnwrap(Bundle.main.url(forResource: "classics_catalog", withExtension: "json"))
        let tales = try JSONDecoder().decode(ClassicsCatalogFile.self, from: Data(contentsOf: url)).tales
        let words = StoryGameWords.all, turkish = Locale(identifier: "tr_TR")
        // Kelimesi hazır masal kataloga sonra girebilir; kelimesiz masal giremez.
        XCTAssertEqual(Set(tales.map(\.id)).subtracting(words.map(\.id)), [])
        XCTAssertEqual(Set(words.map(\.term)).count, words.count)
        for word in words {
            guard let tale = tales.first(where: { $0.id == word.id }) else { continue }
            XCTAssertEqual(tale.slug, word.tale)
            XCTAssertTrue(TurkishSyllables.fits(word.term), word.term)
            XCTAssertFalse(word.meaning.isEmpty, word.term)
            for narration in [ClassicNarration.soft, .classic] {
                let text = tale.text(narration).pages.joined(separator: " ").lowercased(with: turkish)
                XCTAssertTrue(text.split { !$0.isLetter }.contains(Substring(word.surface)), "\(word.tale): \(word.surface)")
            }
            let story = ClassicReading.story(for: tale, narration: .soft, childID: nil, childName: "Elif", savedPage: nil)
            XCTAssertEqual(StoryGameTale(story: story, spells: true).words.map(\.term), [word.term])
            XCTAssertTrue(StoryGameTale(story: story, spells: false).words.isEmpty)
        }
    }

    func testAStoryKeepsItsOwnWordsAndPictures() {
        var pages = (0..<5).map { StoryPage(title: "", text: "Sayfa \($0). Devamı var.", imagePrompt: "", imageFileName: $0 == 1 ? nil : "resim\($0)") }
        pages[2].words = [StoryWord(id: "a", term: "siper etmek", meaning: "Korumak", surface: "siper"),
                          StoryWord(id: "b", term: "fener", meaning: "Işık", surface: "fener"),
                          StoryWord(id: "b", term: "fener", meaning: "Işık", surface: "feneri")]
        let story = Story(title: "Deneme", childName: "Elif", theme: .fantasy, language: .turkish, status: .completed, pages: pages)
        let tale = StoryGameTale(story: story, spells: true)
        XCTAssertEqual(tale.words, [.init(term: "fener", meaning: "Işık")])
        XCTAssertEqual(tale.pictures.map(\.sentence), ["Sayfa 0.", "Sayfa 3.", "Sayfa 4."])
    }
}
