import XCTest
@testable import MagicPaper

/// Deneme bitiş hatırlatması (3 Aralık 2026): Paywall'un deneme takvimindeki söz.
final class TrialReminderTests: XCTestCase {

    private var calendar: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "Europe/Istanbul")!
        return c
    }()

    private func date(_ day: Int, _ hour: Int, _ minute: Int = 0) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 12, day: day, hour: hour, minute: minute))!
    }

    func testSevenDayTrialRemindsTwoDaysBeforeInTheEvening() {
        // 3 Aralık 21.00'de başlayan 7 günlük deneme, 10 Aralık 21.00'de biter.
        let fire = MPTrialReminderPlan.fireDate(trialEnd: date(10, 21), now: date(3, 21), calendar: calendar)
        XCTAssertEqual(fire, date(8, 19))
    }

    func testFallsBackToTheDayBeforeWhenTwoDaysBeforeHasPassed() {
        let fire = MPTrialReminderPlan.fireDate(trialEnd: date(10, 21), now: date(8, 20), calendar: calendar)
        XCTAssertEqual(fire, date(9, 19))
    }

    func testNoReminderWhenTooLate() {
        XCTAssertNil(MPTrialReminderPlan.fireDate(trialEnd: date(10, 21), now: date(9, 20), calendar: calendar))
    }

    func testReminderNeverFiresAfterTheTrialEnds() {
        // Sabah biten deneme: bir gün önceki 19.00 bitişten önce, o seçilir.
        let fire = MPTrialReminderPlan.fireDate(trialEnd: date(10, 8), now: date(3, 8), calendar: calendar)
        XCTAssertEqual(fire, date(8, 19))
        XCTAssertLessThan(fire!, date(10, 8))
    }

    @MainActor
    func testBodyNamesTheEndDateAndHowToCancel() {
        let body = MPTrialReminder.body(trialEnd: date(10, 21))
        XCTAssertTrue(body.contains("10 Aralık"), body)
        XCTAssertTrue(body.contains("iptal"), body)
    }
}
