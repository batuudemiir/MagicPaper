import XCTest
import UIKit
@testable import MagicPaper

/// Masal sonu sahnelerinin saf hareketleri (`EndingMotion`, `docs/HAREKET_SETI.md`).
/// Zamandan değere; çizim yok.
final class EndingMotionTests: XCTestCase {

    private typealias M = EndingMotion

    /// Bir sahnenin kareleri arasında hiçbir şey ışınlanmaz.
    private func assertSmooth(_ name: String, to end: Double, limit: Double = 26,
                              _ pose: (Double) -> EndingPose, file: StaticString = #filePath, line: UInt = #line) {
        var last = pose(0)
        for step in 1...Int(end * 120) {
            let t = Double(step) / 120, p = pose(t)
            if last.shown && p.shown {
                XCTAssertLessThan(hypot(p.spot.x - last.spot.x, p.spot.y - last.spot.y), limit,
                                  "\(name) \(t) sn", file: file, line: line)
            }
            XCTAssertTrue(p.stretch > 0.4 && p.stretch < 1.6, "\(name) \(t) sn", file: file, line: line)
            last = p
        }
    }

    // MARK: - Kitap kapanır

    func testHeroComesOutOfTheBookNeverOffThePage() {
        XCTAssertFalse(M.closingHero(0).shown, "sayfa çekilirken kahraman yok")
        let first = M.closingHero(MP.M.EndingCloseBeat.hero + 0.02)
        XCTAssertTrue(first.shown)
        XCTAssertTrue(first.inBook, "kitabın içinden çıkar")
        XCTAssertGreaterThan(first.spot.y, 0)
    }

    func testShutBookThrowsTheHeroAndTheHeroLandsOnIt() {
        let hit = MP.M.EndingCloseBeat.shut
        XCTAssertFalse(M.closingBook(hit - 0.01).isShut)
        XCTAssertTrue(M.closingBook(hit).isShut)
        XCTAssertLessThan(M.closingHero(hit + 0.3).spot.y, M.onBook.y - 60)
        let end = M.closingHero(MP.M.EndingCloseBeat.total)
        XCTAssertEqual(end.spot, M.onBook)
        XCTAssertEqual(end.stretch, 1, accuracy: 0.01)
        XCTAssertEqual(end.spin, 0)
        assertSmooth("kapanış", to: MP.M.EndingCloseBeat.total, M.closingHero)
    }

    // MARK: - Büyük anlar

    func testTheBadgeIsSewnBeforeItsPictureComes() {
        typealias Beat = MP.M.EndingBadgeBeat
        XCTAssertEqual(M.sewing(0), EndingSewing(thread: 0, fabric: 0, picture: 0, shine: M.sewing(0).shine))
        XCTAssertEqual(M.sewing(Beat.hit).thread, 1, accuracy: 0.001)
        XCTAssertEqual(M.sewing(Beat.hit).fabric, 0, accuracy: 0.001, "dikiş kapanmadan kumaş çıkmaz")
        XCTAssertEqual(M.sewing(Beat.picture).picture, 0, accuracy: 0.001)
        XCTAssertEqual(M.sewing(Beat.total).picture, 1, accuracy: 0.02)
        XCTAssertEqual(M.badgeHero(Beat.total).spot, M.underBadge)
        assertSmooth("rozet kahramanı", to: Beat.total, M.badgeHero)
    }

    func testTheBadgeFliesToItsPlaceAndThePlaceGrows() {
        typealias Beat = MP.M.EndingPlacingBeat
        XCTAssertEqual(M.flyingBadge(0, target: -90).spot.y, M.badgeSky, "dikildiği yerden kalkar")
        XCTAssertEqual(M.flyingBadge(0, target: -90).size, M.badgeScale)
        XCTAssertEqual(M.flyingBadge(Beat.hit - 0.001, target: -90).spot.y, -90, accuracy: 1)
        XCTAssertFalse(M.flyingBadge(Beat.hit, target: -90).shown)
        XCTAssertEqual(M.growing(Beat.hit).part, 0, accuracy: 0.001, "yer rozet konmadan büyümez")
        XCTAssertEqual(M.growing(Beat.total).part, 1)
        XCTAssertEqual(M.placingHero(Beat.total).spot, M.besidePlace)
        assertSmooth("yerine koyan kahraman", to: Beat.total, M.placingHero)
        assertSmooth("uçan rozet", to: Beat.hit) { M.flyingBadge($0, target: -90) }
    }

    /// Tepeyi çevirince yer o rozetin kazanıldığı hâline döner; kilitli rozet yer büyütmez.
    func testTurningTheHillBackShrinksThePlace() {
        let earned = [true, true, true, false, false]
        XCTAssertEqual(BadgeWheelGeometry.growth(earned, position: 0).count, 1)
        XCTAssertEqual(BadgeWheelGeometry.growth(earned, position: 1.5).count, 2.5)
        XCTAssertEqual(BadgeWheelGeometry.growth(earned, position: 4).count, 3)
        XCTAssertEqual(BadgeWheelGeometry.growth([false, true, false], position: 2).parts, [0, 1, 0])
    }

    func testTheFrontBadgeWinsTheTap() {
        for size in [CGSize(width: 375, height: 667), CGSize(width: 393, height: 852), CGSize(width: 440, height: 956), CGSize(width: 1024, height: 1366)] {
            let wheel = BadgeWheelGeometry(size: size, large: false, bottom: 128)
            let front = wheel.medal(at: 0)
            let point = CGPoint(x: size.width / 2, y: front.y * wheel.unit)
            XCTAssertEqual(wheel.target(at: point, position: 2, count: 5), .badge(2))
            let next = wheel.medal(at: 1)
            XCTAssertEqual(wheel.target(at: CGPoint(x: size.width / 2 + next.x * wheel.unit, y: next.y * wheel.unit), position: 2, count: 5), .badge(3))
            XCTAssertEqual(wheel.target(at: CGPoint(x: size.width / 2, y: (wheel.crest - 60) * wheel.unit), position: 2, count: 5), .place)
            XCTAssertLessThanOrEqual(wheel.wordsTop + BadgeWheelGeometry.words, size.height - 128 + 0.5, "başlık ve iki satır sekme çubuğuna girmez")
        }
    }

    func testSeriesGathersIntoOneVolume() {
        for count in 1...5 {
            let hit = MP.M.EndingSeriesBeat.hit
            for i in 0..<count {
                XCTAssertTrue(M.episode(i, of: count, at: 0.5).shown)
                XCTAssertFalse(M.episode(i, of: count, at: hit).shown)
            }
            XCTAssertTrue(M.volume(hit).shown)
            XCTAssertEqual(M.volume(hit).spot.y, 0, accuracy: 0.001)
            XCTAssertEqual(M.seriesHero(MP.M.EndingSeriesBeat.total, of: count).spot, M.onVolume)
            assertSmooth("seri \(count)", to: MP.M.EndingSeriesBeat.total) { M.seriesHero($0, of: count) }
        }
    }

    func testCounterRollsFromFortyFiveToFifty() {
        XCTAssertEqual(M.counter(0).number, 45)
        var last = 45
        for step in 0...300 {
            let n = M.counter(Double(step) / 100).number
            XCTAssertGreaterThanOrEqual(n, last)
            last = n
        }
        XCTAssertEqual(M.counter(MP.M.EndingFiftyBeat.hit).number, 50)
        XCTAssertEqual(M.fiftyHero(MP.M.EndingFiftyBeat.total).spot, M.onFifty)
        assertSmooth("ellinci", to: MP.M.EndingFiftyBeat.total, M.fiftyHero)
    }

    func testHeroCatchesTheBigStar() {
        let height = 136.0, end = MP.M.EndingStarBeat.total
        XCTAssertFalse(M.bigStar(1, heroHeight: height).shown)
        XCTAssertLessThan(M.bigStar(end, heroHeight: height).spot.y, M.starHero(end).spot.y - height * 0.9,
                          "yıldız kahramanın başının üstünde")
        assertSmooth("yıldız kahramanı", to: end, M.starHero)
        assertSmooth("büyük yıldız", to: end, limit: 40) { M.bigStar($0, heroHeight: height) }
    }

    // MARK: - Kazanılanlar ve dönüş

    func testEverythingEarnedLeavesTheBookAndLandsInOrder() {
        XCTAssertNil(M.flight(0, at: M.leaves(0) - 0.01))
        XCTAssertNotNil(M.flight(0, at: M.leaves(0) + 0.2))
        XCTAssertNil(M.flight(0, at: M.lands(0)))
        XCTAssertLessThan(M.lands(0), M.lands(1))
        XCTAssertEqual(M.allLanded(3), M.lands(2))
        XCTAssertGreaterThan(M.allLanded(0), 0, "yeni bir şey yoksa da akış sürer")
        for from in [M.onBook, M.underBadge, M.besidePlace, M.onVolume, M.onFifty] {
            XCTAssertEqual(M.earnedHero(2, from: from).spot, M.earnedHero)
            assertSmooth("kazanılanlar", to: 2) { M.earnedHero($0, from: from) }
        }
    }

    func testHomeStartsWhereTheEarnedSceneStopped() {
        XCTAssertEqual(M.homeHero(0).spot, M.earnedHero)
        XCTAssertFalse(M.homeHero(MP.M.EndingHomeBeat.fly).shown, "kahraman kitabın içinde")
        XCTAssertEqual(M.homeFlight(0).iris, 1, accuracy: 0.001)
        XCTAssertEqual(M.homeFlight(MP.M.EndingHomeBeat.land).iris, 0, accuracy: 0.001)
        XCTAssertEqual(M.homeFlight(MP.M.EndingHomeBeat.land).path, 1, accuracy: 0.001)
    }

    // MARK: - Sakin sonlar

    func testCalmEndingsDoNotJumpOrSpin() {
        for step in 0...600 {
            let t = Double(step) / 100
            XCTAssertEqual(M.nightHero(t, height: 120).stretch, 1)
            XCTAssertLessThan(abs(M.nightHero(t, height: 120).spin), 0.06)
            XCTAssertEqual(M.timeUpHeroPose(t).spin, 0)
        }
        XCTAssertEqual(M.blanket(MP.M.EndingNightBeat.total), 1)
        XCTAssertEqual(M.timeUpClose(MP.M.EndingTimeUpBeat.total), 1)
    }

    /// Yorganı ört oyunu kapalıysa yorgan bugünkü gibi kendiliğinden örtülür.
    func testWithoutAGameTheBlanketStillCoversItself() {
        XCTAssertEqual(M.blanket(MP.M.EndingNightBeat.blanket), 0)
        for t in stride(from: 0.0, through: MP.M.EndingNightBeat.total, by: 0.2) {
            XCTAssertEqual(M.nightHero(t, height: 120).spin, 0.05 * M.blanket(t), accuracy: 0.0001)
            XCTAssertEqual(M.nightHero(t, height: 120, covered: 0).spin, 0)
        }
    }

    // MARK: - Sayfanın çekilmesi

    func testThePageStartsAsThePageItself() {
        let rows = PagePull.cloth(at: 0, time: 3, size: CGSize(width: 390, height: 844), mouth: CGPoint(x: 195, y: 540), calm: false)
        XCTAssertEqual(rows.first?.y ?? -1, 0, accuracy: 0.001)
        XCTAssertEqual(rows.last?.y ?? -1, 844, accuracy: 0.001)
        for row in rows {
            XCTAssertEqual(row.left, 0, accuracy: 0.001)
            XCTAssertEqual(row.right, 390, accuracy: 0.001)
        }
    }

    /// Batuhan, 23 Aralık 2026: sayfa küçülürken dikdörtgen görünmesin.
    func testThePageNeverShrinksAsARectangle() {
        for calm in [false, true] {
            for step in 30...95 {
                let p = Double(step) / 100
                let rows = PagePull.cloth(at: p, time: p, size: CGSize(width: 390, height: 844),
                                          mouth: CGPoint(x: 195, y: 540), calm: calm)
                let above = rows.filter { $0.source < 540 }
                let widest = above.map { $0.right - $0.left }.max() ?? 0
                let narrowest = above.map { $0.right - $0.left }.min() ?? 0
                XCTAssertLessThan(narrowest, widest * 0.8, "\(p): kenarlar paralel")
            }
        }
    }

    func testEverythingEndsInTheMouthOfTheBook() {
        let mouth = CGPoint(x: 195, y: 540)
        let rows = PagePull.cloth(at: 1, time: 1, size: CGSize(width: 390, height: 844), mouth: mouth, calm: false)
        for row in rows { XCTAssertEqual(row.y, 540, accuracy: 0.5) }
        for i in 0..<40 {
            let word = PagePull.word(i, of: 40, at: 1, from: CGPoint(x: 40 + i * 5, y: 300), mouth: mouth, unit: 1.4, calm: false)
            XCTAssertEqual(word.opacity, 0, accuracy: 0.001)
            XCTAssertEqual(word.spot.x, 195, accuracy: 0.5)
        }
        let art = PagePull.art(at: 1, from: CGPoint(x: 195, y: 260), mouth: mouth, unit: 1.4, calm: false)
        XCTAssertGreaterThan(art.spot.y, 540)
        XCTAssertLessThan(art.scale, 0.3)
    }

    func testCalmPullHasNoSomersault() {
        for step in 0...100 {
            let art = PagePull.art(at: Double(step) / 100, from: CGPoint(x: 195, y: 260),
                                   mouth: CGPoint(x: 195, y: 540), unit: 1.4, calm: true)
            XCTAssertLessThan(abs(art.spin), 0.06)
        }
    }

    /// Uyuyan arkadaş hep kendi çizimidir ve açık kitabın içine sığar.
    func testEveryFriendHasASleepingDrawingThatFitsTheBook() throws {
        for friend in WorldFriend.allCases {
            let url = try XCTUnwrap(EndingSleeper.resource(friend), friend.name)
            let image = try XCTUnwrap(UIImage(contentsOfFile: url.path), friend.name)
            let art = EndingSleeper.of(friend)
            XCTAssertEqual(image.size.width / image.size.height, art.aspect, accuracy: 0.01, friend.name)
            let width = art.height * art.aspect * art.box.width / art.box.height
            XCTAssertLessThan(width, 236, friend.name)
        }
    }

    /// Kurulumu uzayan sahne baştan oynar: saat ilk kareden sonra başlar, sayfa onunla çekilir.
    @MainActor
    func testTheClockStartsAfterTheFirstFrame() async throws {
        let player = EndingPlayer(.closing)
        player.play(.night, rolls: false, pulls: true, cues: [])
        XCTAssertNil(player.start)
        XCTAssertNil(player.pull)
        // Yavaş makinede ilk kare saniyeler sürebilir: sabit süre değil, başlangıç beklenir.
        let limit = Date().addingTimeInterval(15)
        while player.start == nil, Date() < limit { try await Task.sleep(for: .milliseconds(20)) }
        XCTAssertNotNil(player.start)
        XCTAssertEqual(player.start, player.pull)
        player.stop()
    }

    @MainActor
    func testSkippingBeforeTheFirstFrameStillEndsTheScene() {
        let player = EndingPlayer(.closing)
        player.play(.night, rolls: false, pulls: true, cues: [.init(at: 1, step: 2)])
        player.skip()
        XCTAssertTrue(player.settled)
        XCTAssertEqual(player.step, 2)
        XCTAssertNotNil(player.start)
    }
}
