import XCTest
@testable import MagicPaper

/// Masal oluşturma dünyasının saf hareketleri (`CreationMotion`,
/// `docs/HAREKET_SETI.md`). Zamandan değere; çizim yok.
final class CreationMotionTests: XCTestCase {

    // MARK: - Arkadaş çarkı

    /// Koltuk eklenince yüz sırası ile tepe aynı kişiyi gösterir (23 Aralık 2026, simülatörde görüldü).
    func testNewSeatsKeepTheWheelAndTheFacesTogether() {
        let old = ["a", "b", "c", "surprise"], new = ["a", "b", "c", "family", "surprise"]
        var wheel = SeatWheel(count: 4).reseated(from: old, to: new, startSeat: 0)
        XCTAssertEqual(wheel.count, 5)
        wheel.go(to: 3)
        XCTAssertEqual(SeatWheel.offset(of: 3, at: wheel.position, count: new.count), 0)
        XCTAssertEqual(SeatWheel(count: 4, seat: 3).reseated(from: old, to: new, startSeat: 0).seat, 4)
        XCTAssertEqual(SeatWheel(count: 4).reseated(from: old, to: new, startSeat: 3).seat, 3)
        XCTAssertEqual(SeatWheel(count: 5, seat: 3).reseated(from: new, to: old, startSeat: 0).seat, 0)
    }

    func testTheWheelTakesTheShortWayAround() {
        var wheel = SeatWheel(count: 6)
        wheel.go(to: 5)
        XCTAssertEqual(wheel.turn, -1, "Kestane'den Sürpriz'e geriye tek adım")
        XCTAssertEqual(wheel.seat, 5)
        wheel.go(to: 1)
        XCTAssertEqual(wheel.turn, 1)
        XCTAssertEqual(wheel.seat, 1)
    }

    func testGoingToTheSeatInFrontDoesNotTurn() {
        var wheel = SeatWheel(count: 6, seat: 2)
        wheel.go(to: 2)
        XCTAssertEqual(wheel.turn, 2)
    }

    func testASeatThatDoesNotExistIsIgnored() {
        var wheel = SeatWheel(count: 3, seat: 1)
        wheel.go(to: 9)
        XCTAssertEqual(wheel.seat, 1)
    }

    /// Arkadaş seçilirken yarıda kalan kaydırma: çark seçilene oturur, başkasına kaymaz.
    func testWheelSettlesOnTheChosenSeatWhenADragIsCutOff() {
        var wheel = SeatWheel(count: 6, seat: 2)
        wheel.drag = 0.9
        wheel.go(to: 2)
        XCTAssertEqual(wheel.seat, 2)
        XCTAssertEqual(wheel.position, 2)
    }

    func testAShortDragSpringsBackAndALongOneTurns() {
        var wheel = SeatWheel(count: 6)
        wheel.drag = 0.1
        wheel.release()
        XCTAssertEqual(wheel.turn, 0)
        XCTAssertEqual(wheel.drag, 0)
        wheel.drag = 0.3
        wheel.release()
        XCTAssertEqual(wheel.turn, 1)
        wheel.drag = -0.3
        wheel.release()
        XCTAssertEqual(wheel.turn, 0)
        wheel.drag = 1.6
        wheel.release()
        XCTAssertEqual(wheel.turn, 2)
    }

    func testDraggingTurnsAgainstTheFingerAndIsBounded() {
        XCTAssertGreaterThan(SeatWheel.seats(dragged: -120, width: 390), 0, "sola çekince sonraki gelir")
        XCTAssertEqual(SeatWheel.seats(dragged: -5000, width: 390), 1.6)
        XCTAssertEqual(SeatWheel.seats(dragged: 5000, width: 390), -1.6)
        XCTAssertEqual(SeatWheel.seats(dragged: 40, width: 0), 0)
    }

    func testOffsetsWrapSoTheWheelIsEndless() {
        XCTAssertEqual(SeatWheel.offset(of: 5, at: 0, count: 6), -1)
        XCTAssertEqual(SeatWheel.offset(of: 0, at: 6, count: 6), 0)
        XCTAssertEqual(SeatWheel.offset(of: 1, at: -6.5, count: 6), 1.5, accuracy: 1e-9)
        // Tek arkadaş ve Sürpriz: aynı yüz iki yerde görünmez.
        XCTAssertEqual(abs(SeatWheel.offset(of: 1, at: 0, count: 2)), 1)
        XCTAssertEqual(SeatWheel.offset(of: 0, at: 3, count: 1), 0)
    }

    func testOnlyTheFrontSeatIsNear() {
        XCTAssertEqual(SeatWheel.nearness(0), 1)
        XCTAssertEqual(SeatWheel.nearness(1), 0)
        XCTAssertEqual(SeatWheel.nearness(-3), 0)
        XCTAssertEqual(SeatWheel.nearness(0.5), 0.5)
    }

    // MARK: - Uçan resim ve çıkartma

    func testTheFlightStartsAtTheCardAndEndsOnTheBook() {
        let b = MP.M.CreationBeat.self
        XCTAssertEqual(CreationFlight.frame(at: 0), CreationFlight(path: 0, arc: 0, shown: false))
        XCTAssertTrue(CreationFlight.frame(at: (b.lift + b.stick) / 2).shown)
        let end = CreationFlight.frame(at: b.stick)
        XCTAssertEqual(end.path, 1)
        XCTAssertEqual(end.arc, 0, accuracy: 1e-9)
        XCTAssertFalse(end.shown, "varınca kapağın kendisi görünür")
    }

    func testTheFlightRisesInTheMiddle() {
        let b = MP.M.CreationBeat.self
        XCTAssertGreaterThan(CreationFlight.frame(at: (b.lift + b.stick) / 2).arc, 0.9)
    }

    func testBedtimeStaysLongerBeforeTheNextStep() {
        XCTAssertGreaterThan(MP.M.CreationBeat.modeNight, MP.M.CreationBeat.mode)
    }

    // MARK: - Masal yazılıyor

    func testTheBookMovesToTheMiddleOnce() {
        XCTAssertEqual(WritingMotion.book(at: 0), 0)
        XCTAssertEqual(WritingMotion.book(at: 10), 1)
    }

    func testTheFriendWaitsUntilTheStoryExists() {
        let waiting = WritingMotion.leap(at: nil, calm: false)
        XCTAssertEqual(waiting.path, 0)
        XCTAssertTrue(waiting.outside)
        XCTAssertEqual(waiting.inCover, 0)
        let landed = WritingMotion.leap(at: 5, calm: false)
        XCTAssertFalse(landed.outside)
        XCTAssertEqual(landed.inCover, 1, accuracy: 0.01)
    }

    func testTheFriendIsNeverInTwoPlaces() {
        for calm in [true, false] {
            for i in 0...300 {
                let f = WritingMotion.leap(at: Double(i) / 100, calm: calm)
                XCTAssertFalse(f.outside && f.inCover > 0, "\(i)")
            }
        }
    }

    func testTheBedtimeLeapIsLower() {
        let middle = MP.M.WritingBeat.crouch + MP.M.WritingBeat.air / 2
        XCTAssertLessThan(WritingMotion.leap(at: middle, calm: true).lift,
                          WritingMotion.leap(at: middle, calm: false).lift)
    }

    func testLettersKeepComingForAsLongAsTheStoryTakes() {
        for t in [1.0, 6, 40] {
            let letters = WritingMotion.letters(at: t, calm: false, until: nil)
            XCTAssertFalse(letters.isEmpty, "\(t)")
            XCTAssertLessThan(letters.count, 16)
            XCTAssertTrue(letters.allSatisfy { (0..<1).contains($0.life) })
        }
        XCTAssertTrue(WritingMotion.letters(at: 0, calm: false, until: nil).isEmpty)
    }

    func testLettersStopWhenWritingEnds() {
        XCTAssertFalse(WritingMotion.letters(at: 3.1, calm: false, until: 3).isEmpty, "havadakiler varır")
        XCTAssertTrue(WritingMotion.letters(at: 6, calm: false, until: 3).isEmpty)
    }

    func testBedtimeLettersAreFewerAndSlower() {
        let day = WritingMotion.letters(at: 6, calm: false, until: nil)
        let night = WritingMotion.letters(at: 6, calm: true, until: nil)
        XCTAssertLessThan(night.count, day.count)
    }

    // MARK: - Masal hazır

    func testTheReadyBookBeginsClosedAndEndsAsThePage() {
        for calm in [true, false] {
            let first = StoryReadyMotion.frame(at: 0, calm: calm)
            XCTAssertEqual(first.open, 0)
            XCTAssertEqual(first.drop, 0)
            XCTAssertEqual(first.friend, 0)
            XCTAssertEqual(first.page, 0)
            let last = StoryReadyMotion.frame(at: StoryReadyMotion.seconds(calm: calm), calm: calm)
            XCTAssertEqual(last.open, 1)
            XCTAssertEqual(last.drop, 1)
            XCTAssertEqual(last.friend, 1)
            XCTAssertEqual(last.page, 1)
        }
    }

    func testTheBookShakesThreeTimesEachStronger() {
        let b = MP.M.StoryReadyBeat.self
        let third = (b.leap - b.shake) / 3
        func peak(_ n: Int) -> Double {
            var highest = 0.0
            for i in 0...60 {
                let into = Double(n) + Double(i) / 61
                let frame = StoryReadyMotion.frame(at: b.shake + third * into, calm: false)
                highest = max(highest, abs(Double(frame.shake)))
            }
            return highest
        }
        let peaks = [peak(0), peak(1), peak(2)]
        XCTAssertGreaterThan(peaks[0], 0)
        XCTAssertGreaterThan(peaks[1], peaks[0])
        XCTAssertGreaterThan(peaks[2], peaks[1])
    }

    func testTheBookOpensOnlyAfterItLands() {
        let b = MP.M.StoryReadyBeat.self
        XCTAssertEqual(StoryReadyMotion.frame(at: b.hit, calm: false).open, 0)
        XCTAssertEqual(StoryReadyMotion.frame(at: b.hit, calm: false).drop, 1)
        XCTAssertLessThan(b.hit, b.open)
        XCTAssertLessThan(b.open, b.friend)
        XCTAssertLessThan(b.friend, b.page)
    }

    func testBedtimeNeitherShakesNorJumps() {
        for i in 0...450 {
            let f = StoryReadyMotion.frame(at: Double(i) / 100, calm: true)
            XCTAssertEqual(f.shake, 0)
            XCTAssertEqual(f.air, 0)
            XCTAssertEqual(f.friendLift, 0)
            XCTAssertFalse(f.paper)
        }
    }

    func testEveryValueStaysDrawable() {
        for calm in [true, false] {
            for i in 0...500 {
                let f = StoryReadyMotion.frame(at: Double(i) / 100, calm: calm)
                XCTAssertGreaterThan(f.scaleX, 0.5)
                XCTAssertGreaterThan(f.scaleY, 0.5)
                XCTAssertLessThan(f.scaleY, 1.5)
                XCTAssertGreaterThan(f.friendScaleY, 0.5)
            }
        }
    }

    // MARK: - Masal yaz düğmesi

    func testTheCreateButtonLeavesFromItsPlaceAndSpreadsWhereItLands() {
        let b = MP.M.CreateLeapBeat.self
        XCTAssertEqual(CreateLeap.frame(at: 0), CreateLeap())
        XCTAssertLessThan(CreateLeap.frame(at: b.press / 2).scaleY, 1)
        XCTAssertEqual(CreateLeap.frame(at: b.press / 2).lift, 0)
        XCTAssertGreaterThan(CreateLeap.frame(at: (b.press + b.land) / 2).lift, 0.9)
        XCTAssertEqual(CreateLeap.frame(at: b.land).lift, 0, accuracy: 0.001)
        XCTAssertEqual(CreateLeap.frame(at: b.land).spread, 0, accuracy: 0.001)
        XCTAssertEqual(CreateLeap.frame(at: b.total).spread, 1, accuracy: 0.001)
    }
}
