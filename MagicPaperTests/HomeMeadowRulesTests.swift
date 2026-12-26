import SwiftUI
import XCTest
@testable import MagicPaper

/// Yeni ana sayfanın kararları (26 Aralık 2026).
final class HomeMeadowRulesTests: XCTestCase {

    private var calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/Istanbul")!
        return calendar
    }()

    private func day(_ day: Int, hour: Int = 12) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 12, day: day, hour: hour))!
    }

    private func guest(_ friends: [WorldFriend] = WorldFriend.allCases, child: UUID? = nil, on date: Date) -> WorldFriend? {
        HomeGuest.ofTheDay(friends, childID: child, on: date, calendar: calendar)
    }

    // MARK: - Günün konuğu

    func testTheGuestStaysAllDayAndChangesTheNextDay() {
        XCTAssertEqual(guest(on: day(26, hour: 0)), guest(on: day(26, hour: 23)))
        XCTAssertNotEqual(guest(on: day(26)), guest(on: day(27)))
    }

    func testFiveDaysBringAllFiveFriends() {
        XCTAssertEqual(Set((1...5).compactMap { guest(on: day($0)) }), Set(WorldFriend.allCases))
    }

    func testOnlyFriendsWhoCanBeWrittenVisit() {
        for d in 1...10 { XCTAssertTrue([.kestane, .yildiz].contains(guest([.kestane, .yildiz], on: day(d)))) }
        XCTAssertNil(guest([], on: day(26)))
    }

    func testTheGuestExistsBeforeTheReferenceDate() {
        XCTAssertNotNil(guest(child: UUID(), on: Date(timeIntervalSinceReferenceDate: -864_000)))
    }

    // MARK: - Devam et

    func testAReadyEpisodeIsNeverPushedOut() {
        let a = UUID(), b = UUID()
        XCTAssertEqual(HomeContinue.rows(books: [a, b], seriesReady: true), [.book(a), .series])
        XCTAssertEqual(HomeContinue.rows(books: [], seriesReady: true), [.series])
    }

    func testAWaitingSeriesOnlyFillsAnEmptyPlace() {
        let a = UUID(), b = UUID()
        XCTAssertEqual(HomeContinue.rows(books: [a, b], seriesReady: false), [.book(a), .book(b)])
        XCTAssertEqual(HomeContinue.rows(books: [a], seriesReady: false), [.book(a), .series])
    }

    func testNothingToContinueMeansNoSection() {
        XCTAssertTrue(HomeContinue.rows(books: [], seriesReady: nil).isEmpty)
    }

    // MARK: - Bir masal seç

    private struct Book: Identifiable, Equatable { let id: Int }

    func testTheShelfAlternatesWithoutRepeats() {
        let shelf = HomeShelf.mix([1, 2, 3].map(Book.init), [4, 2, 5, 6].map(Book.init), hiding: [3])
        XCTAssertEqual(shelf.map(\.id), [1, 4, 2, 5, 6])
    }

    func testTheShelfIsShort() {
        XCTAssertEqual(HomeShelf.mix((0..<20).map(Book.init), (20..<40).map(Book.init)).count, HomeShelf.limit)
    }

    // MARK: - Çayır

    func testTheBookFallsLandsAndRests() {
        XCTAssertLessThan(HomeBookDrop.pose(at: 0).lift, -200)
        XCTAssertEqual(HomeBookDrop.pose(at: 0.34).lift, 0)
        XCTAssertEqual(HomeBookDrop.pose(at: HomeBookDrop.total).stretch, 0)
    }

    /// Kısa telefonda (SE) tepe yükselir ki düğme alt çubuğun altında kalmasın.
    func testTheHillRisesOnShortScreens() {
        let tall = HomeStage.make(width: 393, screenHeight: 852, compact: false)
        let short = HomeStage.make(width: 375, screenHeight: 667, compact: false)
        XCTAssertEqual(tall.scene, 312, accuracy: 0.5)
        XCTAssertLessThan(short.crest, 667 * 0.52)
    }

    func testReadTodayOffersNoNewStory() {
        let story = HomeMeadowStory(.readToday(canWrite: true), cover: nil, bookID: nil)
        XCTAssertEqual(story.mood, .finished)
        XCTAssertEqual(story.button, "Kitaplığına bak")
    }

    func testAHalfReadBookKeepsItsRibbon() {
        XCTAssertTrue(HomeMeadowStory(.resume(progress: 0.4, title: "Ay Köprüsü", meta: ""), cover: nil, bookID: nil).isHalfRead)
        XCTAssertFalse(HomeMeadowStory(.unread(title: "Ay Köprüsü", meta: ""), cover: nil, bookID: nil).isHalfRead)
    }

    /// Kapağı olmayan masalın da kitabı vardır: çocuk dokunacak bir şey bulur.
    func testAStoryWithoutACoverStillHasABook() {
        XCTAssertNotNil(HomeMeadowStory(.unread(title: "Ay Köprüsü", meta: ""), cover: nil, bookID: nil).art)
        XCTAssertNil(HomeMeadowStory(.bedtime(time: "20.30"), cover: nil, bookID: nil).art)
    }

    // MARK: - Okunurluk

    func testTextIsReadableAtEveryTimeOfDay() {
        typealias M = MP.C.Meadow
        for phase in HomeScenePhase.allCases {
            let night = phase == .gece, i = phase.index
            let ink = night ? M.inkNight : M.ink
            let pairs: [(Color, Color, String)] = [
                (ink, M.sky[i], "başlık, gök"), (ink, M.grass[i], "masal adı, çayır"),
                (night ? M.accentNight : M.accent, M.grass[i], "küçük yazı, çayır"),
                (ink, M.paper[i], "bölüm adı, kâğıt"),
                (night ? M.mutedNight : M.muted, night ? M.cardNight : M.card, "ikinci satır, kart"),
            ]
            for (text, ground, name) in pairs {
                XCTAssertGreaterThanOrEqual(Self.contrast(text, ground), 4.5, "\(phase.rawValue): \(name)")
            }
        }
    }

    private static func contrast(_ a: Color, _ b: Color) -> Double {
        let (x, y) = (luminance(a), luminance(b))
        return (max(x, y) + 0.05) / (min(x, y) + 0.05)
    }

    private static func luminance(_ color: Color) -> Double {
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        UIColor(color).getRed(&r, green: &g, blue: &b, alpha: &a)
        func lin(_ v: CGFloat) -> Double { v <= 0.03928 ? Double(v) / 12.92 : pow((Double(v) + 0.055) / 1.055, 2.4) }
        return 0.2126 * lin(r) + 0.7152 * lin(g) + 0.0722 * lin(b)
    }
}
