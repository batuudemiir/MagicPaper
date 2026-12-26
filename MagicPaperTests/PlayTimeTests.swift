import XCTest
@testable import MagicPaper

/// Oyun süresi günlük sınırdan düşer, okuma sayılmaz (25 Aralık 2026).
final class PlayTimeTests: XCTestCase {

    private let suite = "PlayTimeTests"
    private var defaults: UserDefaults!
    private let start = Date(timeIntervalSince1970: 1_798_000_000)

    override func setUpWithError() throws {
        defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defaults.removePersistentDomain(forName: suite)
    }

    override func tearDown() { defaults.removePersistentDomain(forName: suite) }

    func testPlayTimeLastsOneDayAndBelongsToOneChild() {
        let (child, sibling) = (UUID(), UUID())
        MPPlayTime.add(30, for: child, defaults: defaults, now: start)
        MPPlayTime.add(30, for: child, defaults: defaults, now: start)
        XCTAssertEqual(MPPlayTime.seconds(for: child, defaults: defaults, now: start), 60)
        XCTAssertEqual(MPPlayTime.seconds(for: sibling, defaults: defaults, now: start), 0)
        XCTAssertEqual(MPPlayTime.seconds(for: child, defaults: defaults, now: start.addingTimeInterval(86_400)), 0)
        MPPlayTime.erase(for: child, in: defaults)
        XCTAssertEqual(MPPlayTime.seconds(for: child, defaults: defaults, now: start), 0)
    }

    func testReadingAndPlayingAreNeverCountedTogether() throws {
        var clock = ReaderClock()
        clock.start(.reading, at: start)
        let read = try XCTUnwrap(clock.stop(at: start.addingTimeInterval(100)))
        clock.start(.playing, at: start.addingTimeInterval(100))
        XCTAssertEqual(clock.unsavedReading(at: start.addingTimeInterval(120)), 0)
        let played = try XCTUnwrap(clock.stop(at: start.addingTimeInterval(140)))
        clock.start(.reading, at: start.addingTimeInterval(140))
        XCTAssertEqual(clock.unsavedReading(at: start.addingTimeInterval(150)), 10)
        XCTAssertEqual(read.activity, .reading)
        XCTAssertEqual(read.seconds, 100)
        XCTAssertEqual(played.activity, .playing)
        XCTAssertEqual(played.seconds, 40)
    }

    func testStoppingTwiceCountsOnce() {
        var clock = ReaderClock()
        clock.start(.playing, at: start)
        XCTAssertNotNil(clock.stop(at: start.addingTimeInterval(5)))
        XCTAssertNil(clock.stop(at: start.addingTimeInterval(50)))
    }

    @MainActor
    func testTheLimitIncludesPlayButReadingMinutesDoNot() {
        let child = UUID(), now = start
        let streak = MPStreak(defaults: defaults, now: { now }, profileID: child)
        streak.addReadingTime(10 * 60)
        MPPlayTime.add(6 * 60, for: child, defaults: defaults, now: now)
        let spent = streak.secondsToday + MPPlayTime.seconds(for: child, defaults: defaults, now: now)
        XCTAssertTrue(MPReadingBudget(isEnabled: true, dailyLimitMinutes: 15, secondsBeforeSession: spent)
            .isExhausted(sessionSeconds: 0))
        XCTAssertEqual(streak.minutesToday, 10)
    }

    func testAGameIsNotCutShort() {
        XCTAssertEqual(LimitDuringGame.answer(playing: true, finished: false, overBy: 0), .wait)
        XCTAssertEqual(LimitDuringGame.answer(playing: true, finished: false, overBy: 119), .wait)
        XCTAssertEqual(LimitDuringGame.answer(playing: true, finished: false, overBy: 120), .endNow)
        XCTAssertEqual(LimitDuringGame.answer(playing: true, finished: true, overBy: 500), .letFinish)
        XCTAssertEqual(LimitDuringGame.answer(playing: false, finished: false, overBy: 0), .endNow)
    }
}
