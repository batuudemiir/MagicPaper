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

    func testTheAlbumRunsFromTheOldestMonthToTheNewest() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/Istanbul")!
        func date(_ month: Int, _ day: Int) -> Date {
            calendar.date(from: DateComponents(year: 2026, month: month, day: day, hour: 12))!
        }
        func sticker(_ id: String, _ date: Date) -> MPSticker {
            MPSticker(id: id, title: "", art: .image("", focus: .center), date: date)
        }
        // Yeniden eskiye gelir: Aralık'ta 14, Kasım'da 1.
        let stickers = (1...14).reversed().map { sticker("a\($0)", date(12, $0)) } + [sticker("k", date(11, 3))]
        let spreads = MPStickerAlbum.spreads(stickers, calendar: calendar)
        XCTAssertEqual(spreads.map(\.title), ["Kasım 2026", "Aralık 2026", "Aralık 2026"])
        XCTAssertEqual(spreads.map(\.stickers.count), [1, 12, 2])
        XCTAssertEqual(spreads[1].stickers.first?.id, "a1")
        XCTAssertEqual(spreads.last?.stickers.last?.id, "a14")
        XCTAssertTrue(MPStickerAlbum.spreads([]).isEmpty)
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
