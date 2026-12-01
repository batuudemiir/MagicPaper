import XCTest
import StoryEngine
@testable import MagicPaper

/// A device clock a test can move, with the time zone it shows.
final class TestClock {
    var now: Date
    var zone: TimeZone
    init(_ text: String, zone: String = "Europe/Istanbul") {
        self.zone = TimeZone(identifier: zone)!
        self.now = Self.date(text, zone: self.zone)
    }
    /// `"2026-10-06 10:00"` in `zone`.
    static func date(_ text: String, zone: TimeZone) -> Date {
        let format = DateFormatter()
        format.locale = Locale(identifier: "en_US_POSIX")
        format.timeZone = zone
        format.dateFormat = "yyyy-MM-dd HH:mm"
        return format.date(from: text)!
    }
    func set(_ text: String) { now = Self.date(text, zone: zone) }
}

/// The day rule (FAZ 13, karar: 6 Ekim 2026), on its own.
final class SeriesClockTests: XCTestCase {

    private var defaults: UserDefaults!
    private var suite = ""

    override func setUp() {
        super.setUp()
        suite = "SeriesClockTests-\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suite)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suite)
        super.tearDown()
    }

    private func clock(_ test: TestClock) -> SeriesClock {
        SeriesClock(wallClock: { test.now }, timeZone: { test.zone }, defaults: defaults)
    }

    func testTheSameDayDoesNotCount() {
        let test = TestClock("2026-10-06 09:00")
        let mark = clock(test).mark()
        test.set("2026-10-06 23:59")
        XCTAssertFalse(clock(test).dayHasPassed(since: mark))
    }

    func testTheNextDayCounts() {
        let test = TestClock("2026-10-06 09:00")
        let mark = clock(test).mark()
        test.set("2026-10-07 08:00")
        XCTAssertTrue(clock(test).dayHasPassed(since: mark))
    }

    func testTenMinutesAcrossMidnightIsTheNextDay() {
        let test = TestClock("2026-10-06 23:50")
        let mark = clock(test).mark()
        test.set("2026-10-07 00:00")
        XCTAssertTrue(clock(test).dayHasPassed(since: mark))
    }

    func testTurningTheClockBackDatesNothingEarlier() {
        let test = TestClock("2026-10-06 10:00")
        _ = clock(test).now()
        // Clock set back two days, then the story is read.
        test.set("2026-10-04 10:00")
        let mark = clock(test).mark()
        XCTAssertEqual(mark.day, "2026-10-06", "the reading is not dated before a moment already seen")
        // Put back: still the same day, so nothing opens.
        test.set("2026-10-06 18:00")
        XCTAssertFalse(clock(test).dayHasPassed(since: mark))
    }

    func testTurningTheClockBackAfterReadingDoesNotOpen() {
        let test = TestClock("2026-10-06 10:00")
        let mark = clock(test).mark()
        test.set("2026-10-05 10:00")
        XCTAssertFalse(clock(test).dayHasPassed(since: mark))
    }

    /// Accepted gap (karar 5): the clock moved forward opens early.
    func testTurningTheClockForwardIsTheAcceptedGap() {
        let test = TestClock("2026-10-06 10:00")
        let mark = clock(test).mark()
        test.set("2026-10-07 10:00")
        XCTAssertTrue(clock(test).dayHasPassed(since: mark))
    }

    func testTheDayIsCountedWhereTheStoryWasRead() {
        // Read at 22:00 in Istanbul; the device moves to Tokyo, where it is
        // already 04:00 the next day.
        let test = TestClock("2026-10-06 22:00")
        let mark = clock(test).mark()
        test.now = test.now.addingTimeInterval(10 * 60)
        test.zone = TimeZone(identifier: "Asia/Tokyo")!
        XCTAssertFalse(clock(test).dayHasPassed(since: mark), "still 6 October in Istanbul")
        test.now = TestClock.date("2026-10-07 00:30", zone: TimeZone(identifier: "Europe/Istanbul")!)
        XCTAssertTrue(clock(test).dayHasPassed(since: mark))
    }

    /// Karar 2: the latest time seen leads the device clock by two days at most.
    func testTheLatestTimeSeenLeadsByAtMostTwoDays() {
        let test = TestClock("2026-10-06 10:00")
        test.set("2027-10-06 10:00")
        _ = clock(test).now()
        test.set("2026-10-06 10:00")
        let now = clock(test).now()
        XCTAssertEqual(now, TestClock.date("2026-10-08 10:00", zone: test.zone))
        XCTAssertEqual(defaults.object(forKey: SeriesClock.highWaterKey) as? Date, now,
                       "the stored value is capped too")
        // Within the lead it still holds: turning back a day changes nothing.
        test.set("2026-10-07 10:00")
        XCTAssertEqual(clock(test).now(), TestClock.date("2026-10-08 10:00", zone: test.zone))
    }

    func testTheDayIsGregorianWhateverTheCalendar() {
        let zone = TimeZone(identifier: "Europe/Istanbul")!
        XCTAssertEqual(SeriesClock.day(of: TestClock.date("2026-01-02 03:04", zone: zone), in: zone), "2026-01-02")
    }
}

/// The series in the app (FAZ 13): who may continue, one episode a day, the
/// end, and what deleting takes with it.
///
/// Each test has its own series and Masal ailem folders and its own clock.
/// The library is the real one; what a test adds to it, it removes.
@MainActor
final class SeriesManagerTests: XCTestCase {

    private var seriesFolder = ""
    private var familyFolder = ""
    private var suite = ""
    private var defaults: UserDefaults!
    private var libraryBefore: Set<UUID> = []
    private var clock = TestClock("2026-10-06 10:00")

    override func setUp() {
        super.setUp()
        seriesFolder = "SeriesTest-\(UUID().uuidString)"
        familyFolder = "FamilyTest-\(UUID().uuidString)"
        suite = "SeriesManagerTests-\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suite)
        clock = TestClock("2026-10-06 10:00")
        libraryBefore = Set(StoryGenerationManager.shared.stories.map(\.id))
    }

    override func tearDown() {
        StorySeriesStore(subdirectory: seriesFolder).eraseAll()
        FamilyCharacterStore(subdirectory: familyFolder).eraseAll()
        defaults.removePersistentDomain(forName: suite)
        let added = Set(StoryGenerationManager.shared.stories.map(\.id)).subtracting(libraryBefore)
        StoryGenerationManager.shared.deleteStories(ids: added)
        super.tearDown()
    }

    private var store: StorySeriesStore { StorySeriesStore(subdirectory: seriesFolder) }
    private var family: FamilyCharacterStore { FamilyCharacterStore(subdirectory: familyFolder) }

    private func manager() -> SeriesManager {
        let test = clock
        return SeriesManager(
            store: store,
            clock: SeriesClock(wallClock: { test.now }, timeZone: { test.zone }, defaults: defaults),
            familyStore: family,
            // Yetki bu testlerin konusu değil: bütün bölümler açılabilir.
            episodeAllowed: { _ in true })
    }

    /// A finished first story, as `createStory` saves it.
    private func firstStory(
        child: UUID = UUID(), age: Int = 3, mode: StoryMode = .bedtime,
        strategy: StorySelectionStrategy = .direct, seed: String = "s1",
        character: FamilyCharacter? = nil, finished: Bool = true
    ) throws -> MagicPaper.Story {
        let service = OfflineStoryService.shared
        let composed = try service.compose(
            childName: "Yeliz", ideaID: nil, companionID: nil, mode: mode, age: age, seed: seed,
            family: character)
        var story = OfflineStoryMapper.appStory(
            from: composed.story, childName: "Yeliz", childProfileID: child, storyIdeaID: nil,
            catalogVersion: composed.catalogVersion, contentSource: composed.contentSource, mode: mode, selectionStrategy: strategy,
            ageBand: service.servedBand(forAge: age), familyCharacter: character)
        // Read to its last page, unless a test says otherwise.
        if finished { story.lastReadPage = story.pages.count - 1 }
        return story
    }

    private func libraryStory(_ id: UUID?) -> MagicPaper.Story? {
        id.flatMap { StoryGenerationManager.shared.getStory(id: $0) }
    }

    // MARK: - Who may continue

    func testADirectStoryMayBeContinued() throws {
        XCTAssertEqual(manager().eligibility(for: try firstStory()), .available)
    }

    func testSeriesKeepsItsLanguageAndLegacySeriesDefaultsToTurkish() throws {
        let series = try manager().startSeries(from: firstStory())
        let data = try JSONEncoder().encode(series)
        var fields = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
        fields.removeValue(forKey: "storedLanguage")
        let legacy = try JSONSerialization.data(withJSONObject: fields)
        let decoded = try JSONDecoder().decode(StorySeries.self, from: legacy)
        XCTAssertEqual(decoded.language, .turkish)
        XCTAssertEqual(decoded.id, series.id)
        XCTAssertEqual(decoded.episodes, series.episodes)

        fields["storedLanguage"] = "en"
        let english = try JSONDecoder().decode(
            StorySeries.self, from: JSONSerialization.data(withJSONObject: fields)
        )
        let episode = try XCTUnwrap(english.episodes.first)
        XCTAssertEqual(SeriesManager.story(for: episode, of: english, id: UUID()).language, .english)
    }

    func testEnglishStoryCannotStartASeriesWithTheTurkishComposer() throws {
        var story = try firstStory()
        story.language = .english
        XCTAssertEqual(manager().eligibility(for: story), .unavailable)
    }

    func testASurpriseStoryMayNot() throws {
        XCTAssertEqual(manager().eligibility(for: try firstStory(strategy: .surprise)), .unavailable)
    }

    func testAStoryWithoutAnOriginMayNot() throws {
        var story = try firstStory()
        story.origin = nil
        XCTAssertEqual(manager().eligibility(for: story), .unavailable)
    }

    func testAModeNoContinuationServesMayNot() throws {
        // 5-6 learning is served. Since H4 (19 Kasım 2026, docs/HAVUZ_PLANI.md)
        // 9-10 is served too, so the same story claiming 9-10 stays available;
        // an origin whose band the engine does not serve at all may not.
        var story = try firstStory(age: 5, mode: .learning)
        XCTAssertEqual(manager().eligibility(for: story), .available)
        story.origin?.ageBand = "9-10"
        XCTAssertEqual(manager().eligibility(for: story), .available)
        story.origin?.ageBand = "11-12"
        XCTAssertEqual(manager().eligibility(for: story), .unavailable)
    }

    func testOneOpenSeriesPerChild() throws {
        let child = UUID()
        let first = try firstStory(child: child, seed: "a")
        let second = try firstStory(child: child, seed: "b")
        let manager = manager()
        try manager.startSeries(from: first)
        XCTAssertEqual(manager.eligibility(for: second), .blockedByOpenSeries)
        XCTAssertEqual(manager.eligibility(for: first), .unavailable, "a story continues once")
        XCTAssertEqual(manager.eligibility(for: try firstStory(child: UUID(), seed: "c")), .available,
                       "another child is not blocked")
        XCTAssertThrowsError(try manager.startSeries(from: second))
    }

    func testSavedSpotPinsSurviveSeriesReloadAndUnlock() throws {
        var story = try firstStory(age: 5, mode: .learning)
        let child = try XCTUnwrap(story.childProfileID)
        let controller = manager()
        let pin = StoryPageArt(role: "spot", altText: "Yırtık harita", sourceID: "spot.torn-map",
            schemaVersion: 1, assetRevision: 5, assetDigest: String(repeating: "a", count: 64),
            styleRevision: "gouache-v1", bundledFileName: "mp-story-spot-torn-map-r5.png",
            subjectID: "object_torn_map_001", subjectState: ["torn"], variantIDs: ["na_neutral_01"],
            authoredSourceFingerprint: "saved-source", bindingPolicyVersion: 1, catalogVersion: "saved-version")
        story.pages[0].art = pin
        StoryGenerationManager.shared.addStoryToLibrary(story)
        var prepared = try controller.startSeries(from: story)
        XCTAssertEqual(libraryStory(prepared.firstStoryID)?.pages[0].art, pin)
        // Deliberately inject a historical saved decision: unlock must copy it,
        // even when today's matching rules would reject its provenance.
        let reading = StoryPageReading(role: "resolution", refrain: "Saved authored refrain.")
        for index in prepared.episodes.indices {
            prepared.episodes[index].pages[0].art = pin
            prepared.episodes[index].pages[0].reading = reading
        }
        try store.save(prepared)
        let restored = try XCTUnwrap(store.openSeries(for: child))
        XCTAssertEqual(restored.episodes.map { $0.pages[0].art }, Array(repeating: pin, count: 4))
        XCTAssertEqual(restored.episodes.map { $0.pages[0].reading }, Array(repeating: reading, count: 4))
        var legacy = try XCTUnwrap(restored.episodes.first)
        for index in legacy.pages.indices { legacy.pages[index].reading = nil }
        let legacySaved = try JSONEncoder().encode(legacy)
        XCTAssertTrue(try JSONDecoder().decode(SeriesEpisode.self, from: legacySaved).pages.allSatisfy { $0.reading == nil })
        for day in 7...10 {
            clock.set("2026-10-\(day) 09:00")
            let fresh = manager()
            fresh.refreshUnlocks(for: child)
            let current = try XCTUnwrap(fresh.allSeries(for: child).first)
            let opened = try XCTUnwrap(current.episodes.last(where: \.isUnlocked))
            let book = try XCTUnwrap(libraryStory(opened.storyID))
            XCTAssertEqual(book.pages[0].art, pin)
            XCTAssertEqual(book.pages[0].reading, reading)
            XCTAssertEqual(book.pages[0].art?.assetRevision, 5)
            XCTAssertEqual(book.pages[0].art?.catalogVersion, "saved-version")
            _ = fresh.markRead(book)
        }
        XCTAssertEqual(libraryStory(story.id)?.pages[0].art, pin)
    }

    // MARK: - One a day

    func testEpisodesOpenOneADayAndWaitWhenUnread() throws {
        let story = try firstStory()
        let child = try XCTUnwrap(story.childProfileID)
        let manager = manager()
        let series = try manager.startSeries(from: story)
        XCTAssertEqual(series.episodes.map(\.number), [2, 3, 4, 5])
        XCTAssertTrue(series.episodes.allSatisfy { $0.storyID == nil })

        // The same day: nothing.
        clock.set("2026-10-06 21:00")
        manager.refreshUnlocks(for: child)
        XCTAssertEqual(store.openSeries(for: child)?.episodes.filter(\.isUnlocked).count, 0)

        // The next day: episode 2 is on the shelf, an episode of this series.
        clock.set("2026-10-07 08:00")
        manager.refreshUnlocks(for: child)
        var current = try XCTUnwrap(store.openSeries(for: child))
        XCTAssertEqual(current.episodes.filter(\.isUnlocked).map(\.number), [2])
        let two = try XCTUnwrap(libraryStory(current.episodes[0].storyID))
        XCTAssertEqual(two.origin?.seriesEpisode, 2)
        XCTAssertEqual(two.origin?.seriesID, current.id.uuidString)
        XCTAssertEqual(manager.eligibility(for: two), .unavailable, "an episode does not start a series")

        // Unread for two days: episode 3 waits; nothing piles up.
        clock.set("2026-10-09 08:00")
        manager.refreshUnlocks(for: child)
        current = try XCTUnwrap(store.openSeries(for: child))
        XCTAssertEqual(current.episodes.filter(\.isUnlocked).map(\.number), [2])

        // Read today; tomorrow episode 3.
        XCTAssertEqual(manager.markRead(two), .episodeRead)
        manager.refreshUnlocks(for: child)
        XCTAssertEqual(store.openSeries(for: child)?.episodes.filter(\.isUnlocked).map(\.number), [2])
        clock.set("2026-10-10 07:00")
        manager.refreshUnlocks(for: child)
        XCTAssertEqual(store.openSeries(for: child)?.episodes.filter(\.isUnlocked).map(\.number), [2, 3])
    }

    func testTenMinutesBeforeMidnightOpensAtMidnight() throws {
        clock.set("2026-10-06 23:50")
        let story = try firstStory()
        let manager = manager()
        try manager.startSeries(from: story)
        clock.set("2026-10-07 00:00")
        manager.refreshUnlocks(for: story.childProfileID!)
        XCTAssertEqual(store.openSeries(for: story.childProfileID!)?.episodes.filter(\.isUnlocked).count, 1)
    }

    func testTurningTheClockBackOpensNothing() throws {
        let story = try firstStory()
        let manager = manager()
        try manager.startSeries(from: story)
        clock.set("2026-10-01 10:00")
        manager.refreshUnlocks(for: story.childProfileID!)
        clock.set("2026-10-06 23:00")
        manager.refreshUnlocks(for: story.childProfileID!)
        XCTAssertEqual(store.openSeries(for: story.childProfileID!)?.episodes.filter(\.isUnlocked).count, 0)
    }

    func testChangingTimeZoneDoesNotOpenEarly() throws {
        clock.set("2026-10-06 22:00")
        let story = try firstStory()
        let manager = manager()
        try manager.startSeries(from: story)
        clock.now = clock.now.addingTimeInterval(30 * 60)
        clock.zone = TimeZone(identifier: "Asia/Tokyo")!
        manager.refreshUnlocks(for: story.childProfileID!)
        XCTAssertEqual(store.openSeries(for: story.childProfileID!)?.episodes.filter(\.isUnlocked).count, 0)
    }

    // MARK: - The end

    func testTheFifthEpisodeCompletesTheSeries() throws {
        let story = try firstStory()
        let child = story.childProfileID!
        let manager = manager()
        try manager.startSeries(from: story)
        var outcomes: [SeriesManager.ReadOutcome] = []
        for day in 7...10 {
            clock.set("2026-10-\(String(format: "%02d", day)) 09:00")
            manager.refreshUnlocks(for: child)
            let series = try XCTUnwrap(manager.allSeries(for: child).first)
            let opened = try XCTUnwrap(series.episodes.last(where: \.isUnlocked))
            outcomes.append(manager.markRead(try XCTUnwrap(libraryStory(opened.storyID))))
        }
        XCTAssertEqual(outcomes, [.episodeRead, .episodeRead, .episodeRead, .seriesCompleted])
        let finished = try XCTUnwrap(manager.allSeries(for: child).first)
        XCTAssertEqual(finished.status, .completed)
        XCTAssertNil(store.openSeries(for: child))
        clock.set("2026-10-20 09:00")
        manager.refreshUnlocks(for: child)
        XCTAssertEqual(manager.allSeries(for: child).first?.episodes.filter(\.isUnlocked).count, 4)
        XCTAssertEqual(manager.eligibility(for: try firstStory(child: child, seed: "next")), .available,
                       "a finished series frees the child for another")
    }

    func testAnUnreadEpisodeDeletedFromTheLibraryComesBack() throws {
        let story = try firstStory()
        let child = story.childProfileID!
        let manager = manager()
        try manager.startSeries(from: story)
        clock.set("2026-10-07 09:00")
        manager.refreshUnlocks(for: child)
        let id = try XCTUnwrap(store.openSeries(for: child)?.episodes.first?.storyID)
        StoryGenerationManager.shared.deleteStory(id: id)
        manager.refreshUnlocks(for: child)
        XCTAssertNotNil(libraryStory(id))
    }

    // MARK: - What the screens show

    func testTheLastPageShowsWhatTheStoryAllows() throws {
        let child = UUID()
        let story = try firstStory(child: child, seed: "a")
        let other = try firstStory(child: child, seed: "b")
        let manager = manager()
        XCTAssertEqual(manager.endingState(for: story), .offer)
        XCTAssertEqual(manager.endingState(for: try firstStory(strategy: .surprise)), .none,
                       "no button on a surprise story")
        try manager.startSeries(from: story)
        XCTAssertEqual(manager.endingState(for: story), .started)
        XCTAssertEqual(manager.endingState(for: other), .blocked)

        clock.set("2026-10-07 09:00")
        manager.refreshUnlocks(for: child)
        let two = try XCTUnwrap(libraryStory(store.openSeries(for: child)?.episodes.first?.storyID))
        XCTAssertEqual(manager.endingState(for: two), .episode(2))
    }

    func testTheCardSaysReadyThenWaiting() throws {
        let story = try firstStory()
        let child = story.childProfileID!
        let manager = manager()
        XCTAssertNil(manager.cardState(for: child))
        let series = try manager.startSeries(from: story)
        XCTAssertEqual(manager.cardState(for: child), .waiting(episode: 2, title: series.firstStoryTitle))
        clock.set("2026-10-07 09:00")
        manager.refreshUnlocks(for: child)
        guard case .ready(let id, 2, _) = manager.cardState(for: child) else {
            return XCTFail("episode 2 should be ready")
        }
        manager.markRead(try XCTUnwrap(libraryStory(id)))
        XCTAssertEqual(manager.cardState(for: child), .waiting(episode: 3, title: series.firstStoryTitle))
    }

    func testTheCalmLineFollowsTheName() {
        XCTAssertTrue(SeriesCopy.blocked(child: "Yeliz").hasPrefix("Yeliz'in bir serisi"))
        XCTAssertTrue(SeriesCopy.blocked(child: "Can").hasPrefix("Can'ın bir serisi"))
        XCTAssertTrue(SeriesCopy.blocked(child: "Nuri").hasPrefix("Nuri'nin bir serisi"))
    }

    // MARK: - Decisions of 6 October (faz-13-takip)

    /// Karar 3: "Devam ettir" only for a story read to the end.
    func testAStoryNotReadToTheEndOffersNothingInItsActions() throws {
        let story = try firstStory(finished: false)
        let manager = manager()
        XCTAssertEqual(manager.eligibility(for: story), .unavailable)
        XCTAssertEqual(manager.endingState(for: story), .none, "the actions sheet shows nothing")
        XCTAssertThrowsError(try manager.startSeries(from: story))
        // On its last leaf it has just been read to the end.
        XCTAssertEqual(manager.endingState(for: story, atEnd: true), .offer)
        XCTAssertNoThrow(try manager.startSeries(from: story, readToEnd: true))
    }

    /// Karar 1: a finished series' first story is read again, not continued.
    func testAFinishedSeriesFirstStoryIsNotContinuedAgain() throws {
        let story = try firstStory()
        let child = story.childProfileID!
        let manager = manager()
        try manager.startSeries(from: story)
        for day in 7...10 {
            clock.set("2026-10-\(String(format: "%02d", day)) 09:00")
            manager.refreshUnlocks(for: child)
            let opened = try XCTUnwrap(manager.allSeries(for: child).first?.episodes.last(where: \.isUnlocked))
            manager.markRead(try XCTUnwrap(libraryStory(opened.storyID)))
        }
        XCTAssertEqual(manager.allSeries(for: child).first?.status, .completed)
        XCTAssertEqual(manager.eligibility(for: story), .unavailable)
        XCTAssertEqual(manager.endingState(for: story), .none)
        XCTAssertEqual(manager.endingState(for: story, atEnd: true), .none)
        let episodes = try XCTUnwrap(manager.allSeries(for: child).first?.episodes)
        XCTAssertTrue(episodes.allSatisfy { libraryStory($0.storyID) != nil }, "the episodes stay on the shelf")
    }

    /// Karar 2: the app opened once under a clock a year ahead, then the
    /// clock was corrected. The series is not held back for a year.
    func testAClockAYearAheadAndBackDoesNotHoldTheSeries() throws {
        let story = try firstStory()
        let child = story.childProfileID!
        let manager = manager()
        try manager.startSeries(from: story)
        clock.set("2027-10-06 10:00")
        manager.refreshUnlocks(for: child)       // episode 2 opens: the accepted gap
        clock.set("2026-10-07 09:00")           // corrected
        let two = try XCTUnwrap(libraryStory(store.openSeries(for: child)?.episodes.first?.storyID))
        manager.markRead(two)                    // read today, under the right clock
        // "Now" still leads the corrected clock by up to two days, so the
        // reading is dated two days ahead and episode 3 waits for that.
        clock.set("2026-10-09 09:00")
        manager.refreshUnlocks(for: child)
        XCTAssertEqual(store.openSeries(for: child)?.episodes.filter(\.isUnlocked).count, 1)
        clock.set("2026-10-10 09:00")
        manager.refreshUnlocks(for: child)
        XCTAssertEqual(store.openSeries(for: child)?.episodes.filter(\.isUnlocked).count, 2,
                       "within three days, not a year later")
    }

    // MARK: - Review fixes

    /// A series that closed early stays closed when what opened is read.
    func testAClosedSeriesNeverTurnsCompleted() throws {
        let story = try firstStory()
        let child = story.childProfileID!
        let manager = manager()
        var series = try manager.startSeries(from: story)
        clock.set("2026-10-07 09:00")
        manager.refreshUnlocks(for: child)
        series = try XCTUnwrap(store.openSeries(for: child))
        series.episodes.removeAll { !$0.isUnlocked }
        series.status = .closed
        try store.save(series)
        let two = try XCTUnwrap(libraryStory(series.episodes.first?.storyID))
        XCTAssertEqual(manager.markRead(two), .episodeRead)
        XCTAssertEqual(manager.allSeries(for: child).first?.status, .closed)
    }

    /// A file the app cannot read whole is set aside, never written over.
    func testAnUnreadableFileIsSetAsideNotOverwritten() throws {
        let story = try firstStory()
        let child = story.childProfileID!
        let directory = try XCTUnwrap(StoryEngineStorage.directory(seriesFolder))
        let file = directory.appendingPathComponent("\(child.uuidString).json")
        try Data("not json".utf8).write(to: file)
        try manager().startSeries(from: story)
        let names = try FileManager.default.contentsOfDirectory(atPath: directory.path)
        XCTAssertTrue(names.contains { $0.hasPrefix(child.uuidString) && $0.contains("unreadable") })
        XCTAssertEqual(store.series(for: child).count, 1)
        store.delete(for: child)
        XCTAssertTrue(try FileManager.default.contentsOfDirectory(atPath: directory.path)
            .filter { $0.hasPrefix(child.uuidString) }.isEmpty, "profile deletion takes the set-aside copy too")
    }

    // MARK: - Masal ailem

    func testDeletingTheCharacterRewritesOnlyUnopenedEpisodes() throws {
        let child = UUID()
        let ela = FamilyCharacter(childID: child, name: "Ela", relation: .sibling)
        try family.save(ela)
        let story = try firstStory(child: child, age: 5, mode: .learning, character: ela)
        let manager = manager()
        var started = try manager.startSeries(from: story)
        let historical = StoryPageArt(role: "spot", altText: "Eski karar", sourceID: "historical-pin")
        for index in started.episodes.indices { started.episodes[index].pages[0].art = historical }
        try store.save(started)
        XCTAssertNotNil(started.plan.family)
        XCTAssertTrue(started.episodes.allSatisfy { $0.pages.contains { $0.text.contains("Ela") } })

        clock.set("2026-10-07 09:00")
        manager.refreshUnlocks(for: child)
        try family.delete(id: ela.id, childID: child)
        manager.familyCharacterRemoved(id: ela.id, childID: child)

        let after = try XCTUnwrap(store.openSeries(for: child))
        XCTAssertNil(after.plan.family)
        XCTAssertEqual(after.episodes[0].pages, started.episodes[0].pages, "an opened episode stays as written")
        XCTAssertEqual(after.episodes[0].pages.map(\.art), started.episodes[0].pages.map(\.art))
        for episode in after.episodes.dropFirst() {
            XCTAssertFalse(episode.pages.contains { $0.text.contains("Ela") })
            XCTAssertNil(episode.origin.familyCharacterID)
            XCTAssertFalse(episode.pages.contains { $0.art?.sourceID == "historical-pin" })
        }
        XCTAssertEqual(after.status, .open)
    }

    // MARK: - Deletion and older data

    func testDeletingAProfileDeletesItsSeries() throws {
        let manager = ProfileManager.shared
        let savedProfiles = manager.profiles
        let savedCurrent = manager.currentProfile
        let savedData = UserDefaults.standard.data(forKey: "user_profiles")
        let savedCurrentID = UserDefaults.standard.string(forKey: "current_profile_id")
        let realStore = StorySeriesStore()
        let leaving = UserProfile(name: "Test Gider", age: 3, profileType: .child)
        let staying = UserProfile(name: "Test Kalır", age: 3, profileType: .child)
        defer {
            realStore.delete(for: leaving.id)
            realStore.delete(for: staying.id)
            manager.profiles = savedProfiles
            manager.currentProfile = savedCurrent
            UserDefaults.standard.set(savedData, forKey: "user_profiles")
            UserDefaults.standard.set(savedCurrentID, forKey: "current_profile_id")
        }
        manager.profiles = savedProfiles + [leaving, staying]
        let test = clock
        let series = SeriesManager(
            store: realStore,
            clock: SeriesClock(wallClock: { test.now }, timeZone: { test.zone }, defaults: defaults),
            familyStore: family,
            // Yetki bu testlerin konusu değil: bütün bölümler açılabilir.
            episodeAllowed: { _ in true })
        try series.startSeries(from: try firstStory(child: leaving.id, seed: "x"))
        try series.startSeries(from: try firstStory(child: staying.id, seed: "y"))

        if case .failure = manager.deleteProfile(leaving) { return XCTFail("deleteProfile refused") }
        XCTAssertEqual(realStore.series(for: leaving.id), [])
        XCTAssertEqual(realStore.series(for: staying.id).count, 1)
    }

    func testAStoryWrittenBeforeFaz13StillOpens() throws {
        let json = """
        {"seed":"s","blueprintID":"b","settingID":"st","companionID":"c","discoveryID":"d",
         "fingerprint":"f","catalogVersion":"2.0.0","modeID":"growth","selectionStrategy":"direct",
         "ageBand":"5-6","familyCharacterID":null}
        """
        let origin = try JSONDecoder().decode(StoryOrigin.self, from: Data(json.utf8))
        XCTAssertNil(origin.seriesID)
        XCTAssertNil(origin.seriesEpisode)
        XCTAssertEqual(origin.mode, .learning)
    }

    func testASeriesNeverDescribesTheChildOrTheText() throws {
        let series = try manager().startSeries(from: try firstStory())
        for text in [series.description, series.debugDescription, String(describing: series),
                     String(reflecting: series), "\(Mirror(reflecting: series).children.map { "\($0.value)" })"] {
            XCTAssertFalse(text.contains("Yeliz"), text)
            XCTAssertFalse(text.contains(series.firstStoryTitle), text)
        }
    }

    func testASeriesSurvivesAReload() throws {
        let story = try firstStory()
        let started = try manager().startSeries(from: story)
        XCTAssertEqual(store.series(for: story.childProfileID!), [started])
    }
}
