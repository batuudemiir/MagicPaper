import XCTest
@testable import MagicPaper

/// Tepe dünyasındaki sayfaların kararları (26 Aralık 2026).
@MainActor
final class HillPagesTests: XCTestCase {

    private func place(_ id: String, visitedAt: TimeInterval?) -> StoryMapPlace {
        StoryMapPlace(id: id, name: id, world: nil, storyCount: visitedAt == nil ? 0 : 1, friends: [],
                      lastVisit: visitedAt.map { Date(timeIntervalSince1970: $0) }, lastStoryID: nil)
    }

    func testTheNewestPlacesStandAtTheEndOfTheRoad() {
        let places = [place("a", visitedAt: 10), place("b", visitedAt: 40), place("c", visitedAt: nil),
                      place("d", visitedAt: 20), place("e", visitedAt: 30)]
        XCTAssertEqual(StoryMapModel.signs(places).map { $0?.id }, ["d", "e", "b"])
    }

    func testSignsWithoutAPlaceStayEmpty() {
        XCTAssertEqual(StoryMapModel.signs([place("a", visitedAt: 10)]).map { $0?.id }, ["a", nil, nil])
        XCTAssertEqual(StoryMapModel.signs([]).count, 3)
    }

    private func word(_ term: String, at time: TimeInterval) -> MPVocabulary.CollectedWord {
        MPVocabulary.CollectedWord(word: StoryWord(id: term, term: term, meaning: "", surface: term),
                                   storyTitle: "", storyID: UUID(), date: Date(timeIntervalSince1970: time))
    }

    func testTheTreeCarriesTheLastSixWordsOnSeparateLeaves() {
        let words = ["fener", "yankı", "sepet", "ırmak", "midye", "kelebek", "eskiden"].enumerated()
            .map { word($1, at: TimeInterval(100 - $0)) }
        let leaves = WordTreeScene.arrange(words)
        XCTAssertEqual(leaves.count, 6)
        XCTAssertEqual(Set(leaves.map(\.spot)).count, 6)
        XCTAssertFalse(leaves.contains { $0.word.id == "eskiden" })
        XCTAssertTrue(WordTreeScene.arrange([]).isEmpty)
    }

    func testTheFamilyStandsCentredOnTheHill() {
        XCTAssertEqual(FamilyHillScene.offset(0, of: 1), 0)
        for count in 2...FamilyCharacter.maxPerChild {
            let first = FamilyHillScene.offset(0, of: count), last = FamilyHillScene.offset(count - 1, of: count)
            XCTAssertEqual(first, -last, accuracy: 0.001)
            XCTAssertLessThan(last, 120)
        }
    }

    func testNamesTakeTheRightEnding() {
        XCTAssertEqual(FamilyCharacterCopy.together("Pamuk"), "Pamuk'la")
        XCTAssertEqual(FamilyCharacterCopy.together("Defne"), "Defne'yle")
        XCTAssertEqual(FamilyCharacterCopy.together("Elif"), "Elif'le")
        XCTAssertEqual(FamilyCharacterCopy.together("Ada"), "Ada'yla")
        XCTAssertEqual(FamilyCharacterCopy.yours(.animal(kindID: "family_animal_cat")), "kedin")
    }

    func testTheAlbumPageKeepsTheNewestStickersInOrder() {
        let stickers = (0..<10).map {
            MPSticker(id: "\($0)", title: "", art: .image("", focus: .center), date: Date(timeIntervalSince1970: Double(100 - $0)))
        }
        let page = StickerAlbumScene.page(stickers)
        XCTAssertEqual(page.map(\.id), ["7", "6", "5", "4", "3", "2", "1", "0"])
    }

    func testTheStreetSpeaksCalmly() {
        let calendar = Calendar(identifier: .gregorian)
        let now = Date(timeIntervalSince1970: 1_795_600_000)
        let week = (0..<7).map { (date: now.addingTimeInterval(Double($0 - 3) * 86_400), read: $0 == 2) }
        let reads = [ReadingJourney.Read(title: "İlk", date: week[2].date),
                     ReadingJourney.Read(title: "Son", date: week[2].date.addingTimeInterval(60))]
        let journey = ReadingJourney.make(week: week, streak: 1, stars: 3, words: [], wordCount: 0, lastBadge: nil,
                                          reads: reads, now: now, calendar: calendar)
        XCTAssertEqual(journey.streetTitle, "Bu hafta 1 akşam okudun")
        XCTAssertEqual(journey.days[2].story, "Son")
        XCTAssertEqual(journey.days[1].talk.note, "O gece ev uyudu")
        XCTAssertFalse(journey.hasReadToday)
        let first = ReadingJourney.make(week: week.map { (date: $0.date, read: false) }, streak: 0, stars: 0,
                                        words: [], wordCount: 0, lastBadge: nil, now: now, calendar: calendar)
        XCTAssertTrue(first.isBeforeFirstStory)
        XCTAssertEqual(first.streetTitle, "Evlerin hazır")
    }
}
