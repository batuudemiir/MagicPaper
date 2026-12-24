import XCTest
@testable import MagicPaper

/// Tepenin içindeki odanın hareket hesapları (`RoomMotion.swift`).
final class RoomMotionTests: XCTestCase {

    func testDoorStartsShutAndEndsInTheLight() {
        XCTAssertEqual(DoorMotion.opening(at: 0, entersRoom: true), DoorFrame())
        let end = DoorMotion.opening(at: MP.M.DoorBeat.total, entersRoom: true)
        XCTAssertEqual(end.open, 1, accuracy: 0.001)
        XCTAssertEqual(end.veil, 1, accuracy: 0.001)
        XCTAssertEqual(end.zoom, DoorMotion.deepest, accuracy: 0.001)
        XCTAssertEqual(end.lockAlpha, 0, accuracy: 0.001)
    }

    func testDoorOpensWithoutEnteringForOtherWork() {
        let end = DoorMotion.opening(at: MP.M.DoorBeat.opened, entersRoom: false)
        XCTAssertEqual(end.open, 1, accuracy: 0.001)
        XCTAssertEqual(end.zoom, 1)
        XCTAssertEqual(end.veil, 0)
    }

    func testDoorClosesBeforeItShrinks() {
        let covered = DoorMotion.closing(at: MP.M.DoorShutBeat.cover)
        XCTAssertEqual(covered.veil, 1, accuracy: 0.001)
        let shut = DoorMotion.closing(at: MP.M.DoorShutBeat.shrink)
        XCTAssertEqual(shut.open, 0, accuracy: 0.001)
        XCTAssertEqual(shut.veil, 0, accuracy: 0.001)
        XCTAssertEqual(shut.shrink, 0, accuracy: 0.001)
        XCTAssertEqual(DoorMotion.closing(at: MP.M.DoorShutBeat.total).shrink, 1, accuracy: 0.001)
    }

    func testStreetNeverGrowsPastSevenFloors() {
        let short = WeekStreet(minutes: [12, 0, 18, 9, 14, 0, 16])
        XCTAssertEqual(short.minutesPerWindow, 5)
        XCTAssertEqual((0..<7).map(short.windows(day:)), [3, 0, 4, 2, 3, 0, 4])
        let long = WeekStreet(minutes: [90, 1, 0, 0, 0, 0, 0])
        XCTAssertEqual(long.minutesPerWindow, 15)
        XCTAssertEqual(long.windows(day: 0), 6)
        XCTAssertEqual(long.windows(day: 1), 1)
        XCTAssertEqual(WeekStreet(minutes: [900]).windows(day: 0), 7)
        XCTAssertEqual(WeekStreet(minutes: []).windows(day: 3), 0)
    }

    func testMoonSnapsToQuarterHours() {
        XCTAssertEqual(BedtimeSky.snapped(x: 0).clock.hour, 18)
        XCTAssertEqual(BedtimeSky.snapped(x: 0).clock.minute, 30)
        XCTAssertEqual(BedtimeSky.snapped(x: 500).clock.hour, 22)
        for hour in stride(from: BedtimeSky.first, through: BedtimeSky.last, by: BedtimeSky.step) {
            let sky = BedtimeSky(hour: hour)
            XCTAssertEqual(BedtimeSky.snapped(x: BedtimeSky.position(travel: sky.travel).x), sky)
        }
        XCTAssertEqual(BedtimeSky(hour: 20, minute: 30).stepped(1).clock.minute, 45)
        XCTAssertEqual(BedtimeSky(hour: 22, minute: 0).stepped(1).clock.hour, 22)
        XCTAssertEqual(BedtimeSky(hour: 0, minute: 15).hour, BedtimeSky.last)
    }

    func testCandleGrowsWithTheDailyTime() {
        let heights = MPReadingBudget.choices.map(CandleMotion.height(minutes:))
        XCTAssertEqual(heights, heights.sorted())
    }
}
