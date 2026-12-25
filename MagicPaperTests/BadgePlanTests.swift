import XCTest
import StoryEngine
@testable import MagicPaper

/// Rozet planı R1 (15 Kasım 2026, `docs/ROZET_PLANI.md`; 25 Aralık'tan beri 89 rozet): katalog,
/// defterin yeni alanları, eski defterin göçü ve sessiz geriye dönük kazanım.
@MainActor
final class BadgePlanTests: XCTestCase {

    private let calendar: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "Europe/Istanbul")!
        return c
    }()

    private func at(_ month: Int, _ day: Int, _ hour: Int = 15, year: Int = 2026) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour))!
    }

    // MARK: - Katalog

    func testTheCatalogHasEightyNineUniqueBadges() {
        XCTAssertEqual(MPBadgeCatalog.all.count, 89)
        XCTAssertEqual(Set(MPBadgeCatalog.all.map(\.id)).count, 89)
        XCTAssertEqual(MPBadgeCatalog.all.filter(\.isSecret).count, 7)
    }

    /// Her aile beş tepeden yalnızca birinde, üçer üçer durur.
    func testEveryFamilyStandsOnOneHill() {
        let places = BadgeHill.allCases.flatMap(\.places)
        XCTAssertEqual(places.count, MPBadgeFamily.allCases.count)
        XCTAssertEqual(Set(places), Set(MPBadgeFamily.allCases))
        XCTAssertTrue(BadgeHill.allCases.allSatisfy { $0.places.count == 3 })
    }

    /// Kademesiz ailelerin her rozetinin kendi resmi var; yalnızca büyüyen aile ve seri katları yeri gösterir.
    func testSingleBadgesHaveTheirOwnPicture() {
        let drawnAsPlace: Set = ["bigFamily", "hugeFamily", "threeSeries", "fiveSeries"]
        for badge in MPBadgeCatalog.all where !badge.family.isTiered {
            XCTAssertEqual(BadgeIcon(badgeID: badge.id) == nil, drawnAsPlace.contains(badge.id), badge.id)
        }
    }

    /// Çocuk düşmemiş dişini ya da olmayan kardeşini eksik saymasın.
    func testSpecialDaysStayUnseenUntilEarned() {
        XCTAssertEqual(MPBadgeFamily.special.shown(earned: []), [])
        XCTAssertEqual(MPBadgeFamily.special.shown(earned: ["specialNewSibling"]).map(\.id), ["specialNewSibling"])
        XCTAssertEqual(MPBadgeFamily.secret.shown(earned: []).count, 7)
    }

    func testTheEightFaz17BadgesKeepTheirIDs() {
        for id in ["firstStory", "fiveStories", "tenStories", "twentyFiveStories",
                   "sevenBedtime", "firstAdventure", "firstLearning", "firstSeriesCompleted"] {
            XCTAssertNotNil(MPBadgeCatalog.badge(id), id)
        }
    }

    func testTiersRiseWithinEachFamily() {
        for family in MPBadgeFamily.allCases where family.isTiered {
            let thresholds = MPBadgeCatalog.badges(in: family).map(\.threshold)
            XCTAssertEqual(thresholds, thresholds.sorted(), family.rawValue)
            XCTAssertEqual(Set(thresholds).count, thresholds.count, family.rawValue)
        }
    }

    /// Kilitli rozet yalnızca eylem söyler: kalan sayı, "kaldı", "az" yok (ilke 7).
    func testLockedHintsNeverCountDown() {
        for badge in MPBadgeCatalog.all {
            XCTAssertFalse(badge.lockedHint.contains("kaldı"), badge.id)
            XCTAssertFalse(badge.lockedHint.lowercased().contains("az "), badge.id)
            XCTAssertNil(badge.lockedHint.rangeOfCharacter(from: .decimalDigits), badge.id)
        }
    }

    func testASecretBadgeHidesItsNameUntilEarned() {
        let secret = MPBadgeCatalog.badge("morningStory")!
        XCTAssertEqual(secret.displayTitle(unlocked: false), "Gizli rozet")
        XCTAssertEqual(secret.displayTitle(unlocked: true), "Sabah masalı")
        XCTAssertEqual(MPBadge.firstStory.displayTitle(unlocked: false), "İlk masal")
    }

    // MARK: - Ölçüler

    func testReadingDaysCountDistinctDaysNotStreaks() {
        var ledger = MPBadgeLedger()
        for d in [1, 3, 9] { ledger.recordFinished(storyID: "s\(d)", mode: nil, at: at(11, d), calendar: calendar) }
        ledger.recordFinished(storyID: "x", mode: nil, at: at(11, 9, 18), calendar: calendar)
        XCTAssertEqual(ledger.value(of: .readingDays), 3)
        XCTAssertTrue(ledger.earnedIDs.contains("readingDays3"))
    }

    func testRereadingCountsOncePerDay() {
        var ledger = MPBadgeLedger()
        for hour in [15, 16, 17] { ledger.recordFinished(storyID: "a", mode: nil, at: at(11, 2, hour), calendar: calendar) }
        XCTAssertEqual(ledger.value(of: .rereadDays), 1, "aynı gün sayfayı ileri geri çevirmek sayılmaz")
        ledger.recordFinished(storyID: "a", mode: nil, at: at(11, 4), calendar: calendar)
        ledger.recordFinished(storyID: "a", mode: nil, at: at(11, 6), calendar: calendar)
        XCTAssertTrue(ledger.earnedIDs.contains("rereadThree"))
        XCTAssertEqual(ledger.finished.count, 1, "tekrar okuma yeni masal sayılmaz")
    }

    func testAMorningStoryIsBeforeNoon() {
        var ledger = MPBadgeLedger()
        ledger.recordFinished(storyID: "a", mode: nil, at: at(11, 2, 15), calendar: calendar)
        XCTAssertFalse(ledger.earnedIDs.contains("morningStory"))
        ledger.recordFinished(storyID: "n", mode: nil, at: at(11, 2, 0), calendar: calendar)
        XCTAssertFalse(ledger.earnedIDs.contains("morningStory"), "gece yarısından sonrası sabah değil")
        ledger.recordFinished(storyID: "b", mode: nil, at: at(11, 3, 9), calendar: calendar)
        XCTAssertTrue(ledger.earnedIDs.contains("morningStory"))
    }

    func testTheWeekendBadgeNeedsSaturdayAndSunday() {
        var ledger = MPBadgeLedger()
        // 14 Kasım 2026 cumartesi, 15 Kasım pazar.
        ledger.recordFinished(storyID: "a", mode: nil, at: at(11, 14), calendar: calendar)
        XCTAssertEqual(ledger.value(of: .fullWeekend, calendar: calendar), 0)
        ledger.recordFinished(storyID: "b", mode: nil, at: at(11, 16), calendar: calendar)
        XCTAssertEqual(ledger.value(of: .fullWeekend, calendar: calendar), 0, "pazartesi sayılmaz")
        ledger.recordFinished(storyID: "c", mode: nil, at: at(11, 15), calendar: calendar)
        XCTAssertEqual(ledger.value(of: .fullWeekend, calendar: calendar), 1)
    }

    func testTheAnniversaryComesAYearAfterTheFirstStory() {
        var ledger = MPBadgeLedger()
        ledger.recordFinished(storyID: "a", mode: nil, at: at(11, 15), calendar: calendar)
        ledger.recordFinished(storyID: "b", mode: nil, at: at(11, 14, year: 2027), calendar: calendar)
        XCTAssertFalse(ledger.earnedIDs.contains("anniversary"))
        ledger.recordFinished(storyID: "c", mode: nil, at: at(12, 1, year: 2027), calendar: calendar)
        XCTAssertTrue(ledger.earnedIDs.contains("anniversary"), "tarih geçince de ilk masalda kazanılır")
    }

    func testStoryFactsFillTheirFamilies() {
        var ledger = MPBadgeLedger()
        for i in 0..<3 {
            var facts = MPFinishFacts(storyID: "s\(i)", mode: .adventure)
            facts.placeID = "place\(i)"
            facts.companionIDs = ["friend\(i)"]
            facts.familyMemberIDs = ["anne"]
            facts.newWords = ["kelime\(i)"]
            ledger.recordFinished(facts, at: at(11, 2), calendar: calendar)
        }
        XCTAssertTrue(ledger.earnedIDs.isSuperset(of: ["places3", "friends3", "familyInStory", "firstWord"]))
        XCTAssertFalse(ledger.earnedIDs.contains("bigFamily"), "aynı aile üyesi bir kez sayılır")
        XCTAssertTrue(ledger.recordWordCardOpened().contains { $0.id == "wordCard" })
    }

    // MARK: - Tepe dünyasının rozetleri (25 Aralık 2026)

    func testFriendsAndStagesAreCountedOnce() {
        var ledger = MPBadgeLedger()
        for (i, friend) in WorldFriend.allCases.enumerated() {
            XCTAssertFalse(ledger.earnedIDs.contains("allPals"))
            var facts = MPFinishFacts(storyID: "f\(i)", mode: nil)
            facts.companionIDs = [friend.companionID]
            ledger.recordFinished(facts, at: at(11, 2), calendar: calendar)
        }
        XCTAssertTrue(ledger.earnedIDs.isSuperset(of: ["palTarcin", "palYildiz", "palBogurtlen", "palKestane", "palSimit", "allPals"]))
        for (i, stage) in MPTaleStage.allCases.enumerated() {
            XCTAssertFalse(ledger.earnedIDs.contains("allStages"))
            var facts = MPFinishFacts(storyID: "t\(i)", mode: nil)
            facts.stageID = stage.rawValue
            ledger.recordFinished(facts, at: at(11, 3), calendar: calendar)
        }
        XCTAssertTrue(ledger.earnedIDs.isSuperset(of: ["stageHoca", "stageKaragoz", "stageFable", "stageGrimm", "stageAndersen", "allStages"]))
    }

    /// Masallar'da beş sahnenin de oynayacak masalı var (Hoca ve Karagöz seri bölümü).
    func testEveryStageHasATaleInTheCatalog() {
        let stages = Set(ClassicsCatalog.bundled.tales.compactMap { MPTaleStage(origin: $0.origin, byline: $0.byline) })
        XCTAssertEqual(stages, Set(MPTaleStage.allCases))
    }

    func testSeasonsAndWeekdaysComeFromReadingDays() {
        var seasons = MPBadgeLedger()
        for (month, year) in [(1, 2027), (4, 2027), (7, 2027)] {
            seasons.recordFinished(storyID: "m\(month)", mode: nil, at: at(month, 5, year: year), calendar: calendar)
        }
        XCTAssertFalse(seasons.earnedIDs.contains("fourSeasons"))
        seasons.recordFinished(storyID: "m10", mode: nil, at: at(10, 5, year: 2027), calendar: calendar)
        XCTAssertTrue(seasons.earnedIDs.contains("fourSeasons"))

        // Yedi gün ayrı haftalardan da gelebilir.
        var week = MPBadgeLedger()
        for i in 0..<7 {
            XCTAssertEqual(week.value(of: .allWeekdays, calendar: calendar), i)
            week.recordFinished(storyID: "d\(i)", mode: nil, at: at(11, 1 + i * 4), calendar: calendar)
        }
        XCTAssertTrue(week.earnedIDs.contains("allWeekdays"))
    }

    func testComingBackAfterALongBreakIsWelcomed() {
        var ledger = MPBadgeLedger()
        ledger.recordFinished(storyID: "a", mode: nil, at: at(10, 1), calendar: calendar)
        ledger.recordFinished(storyID: "b", mode: nil, at: at(10, 30), calendar: calendar)
        XCTAssertFalse(ledger.earnedIDs.contains("comeback"))
        ledger.recordFinished(storyID: "c", mode: nil, at: at(11, 29), calendar: calendar)
        XCTAssertTrue(ledger.earnedIDs.contains("comeback"))
    }

    func testASpecialDayStoryLeavesItsBadge() {
        var ledger = MPBadgeLedger()
        var facts = MPFinishFacts(storyID: "a", mode: nil)
        facts.occasionID = SpecialDayKind.firstLostTooth.occasionID
        ledger.recordFinished(facts, at: at(11, 2), calendar: calendar)
        XCTAssertTrue(ledger.earnedIDs.contains("specialFirstLostTooth"))
        XCTAssertFalse(ledger.earnedIDs.contains("specialBirthday"))
    }

    /// Rozetin arkasındaki masal: kaydı varsa o, yoksa o gün biten tek masal, belirsizse boş.
    func testABadgeRemembersItsStory() {
        var ledger = MPBadgeLedger()
        ledger.recordFinished(storyID: "a", mode: .bedtime, at: at(11, 2), calendar: calendar)
        ledger.recordFinished(storyID: "b", mode: .adventure, at: at(11, 2), calendar: calendar)
        XCTAssertEqual(ledger.storyID(for: "firstBedtime", calendar: calendar), "a")
        XCTAssertEqual(ledger.storyID(for: "firstAdventure", calendar: calendar), "b")
        XCTAssertNil(ledger.storyID(for: "firstLearning", calendar: calendar))
        ledger.earnedWith = [:]
        XCTAssertNil(ledger.storyID(for: "firstBedtime", calendar: calendar), "o gün iki masal bitti")
        ledger.recordFinished(storyID: "c", mode: .learning, at: at(11, 3), calendar: calendar)
        ledger.earnedWith = [:]
        XCTAssertEqual(ledger.storyID(for: "firstLearning", calendar: calendar), "c")
    }

    func testMergingKeepsTheStoryOfTheEarlierBadge() {
        var a = MPBadgeLedger(); a.earned = ["firstStory": at(11, 5)]; a.earnedWith = ["firstStory": "geç"]; a.stages = ["hoca"]
        var b = MPBadgeLedger(); b.earned = ["firstStory": at(11, 3)]; b.earnedWith = ["firstStory": "erken"]; b.stages = ["grimm"]
        for merged in [a.merged(with: b), b.merged(with: a)] {
            XCTAssertEqual(merged.earnedWith["firstStory"], "erken")
            XCTAssertEqual(merged.stages, ["hoca", "grimm"])
        }
    }

    // MARK: - Göç ve birleşme

    /// FAZ 17'nin defteri (yeni alanlar yok) okunur, rozet tarihleri kalır.
    func testAFaz17LedgerStillDecodes() throws {
        let date = Date(timeIntervalSinceReferenceDate: 800_000_000)
        let json = """
        {"finished":["a"],"finishedBedtime":["a"],"finishedAdventure":[],"finishedLearning":[],
         "completedSeries":[],"earned":{"firstStory":\(date.timeIntervalSinceReferenceDate)}}
        """
        let ledger = try JSONDecoder().decode(MPBadgeLedger.self, from: Data(json.utf8))
        XCTAssertEqual(ledger.earned[MPBadge.firstStory.id], date)
        XCTAssertEqual(ledger.finishedBedtime, ["a"])
        XCTAssertEqual(ledger.catalogVersion, 0)
        XCTAssertNil(ledger.morningRuleSince)
    }

    func testANewLedgerRoundTrips() throws {
        var ledger = MPBadgeLedger()
        var facts = MPFinishFacts(storyID: "a", mode: .learning)
        facts.placeID = "orman"
        ledger.recordFinished(facts, at: at(11, 2), calendar: calendar)
        ledger.morningRuleSince = at(11, 1)
        ledger.awardStarLevels(score: 30)
        let decoded = try JSONDecoder().decode(MPBadgeLedger.self, from: JSONEncoder().encode(ledger))
        XCTAssertEqual(decoded, ledger)
    }

    func testMergingNeverLowersTheScoreOrLosesALevel() {
        var a = MPBadgeLedger(); a.morningRuleSince = at(11, 1); a.starLevels = ["starLevel1": at(11, 5)]
        var b = MPBadgeLedger(); b.morningRuleSince = at(11, 9); b.starLevels = ["starLevel1": at(11, 3)]
        b.wordCardOpened = true
        let merged = a.merged(with: b)
        XCTAssertEqual(merged.morningRuleSince, at(11, 9), "en geç geçiş: eski sabahlar azalmaz")
        XCTAssertEqual(merged.starLevels["starLevel1"], at(11, 3))
        XCTAssertTrue(merged.wordCardOpened)
    }

    /// Güncellemeden sonra ilk açılış: eski defter kitaplıktan doldurulur, yeni
    /// eşiklere ulaşan rozetler sessizce verilir (kutlama yok), eskiler kalır.
    func testUpgradingAwardsNewBadgesSilently() {
        let defaults = UserDefaults(suiteName: "BadgePlanTests-\(UUID().uuidString)")!
        let store = MPBadgeStore(defaults: defaults)
        let profile = UserProfile(name: "Ada", age: 6)
        let oldDate = Date(timeIntervalSinceReferenceDate: 700_000_000)
        var old = MPBadgeLedger()
        old.finished = ["x", "y", "z"]
        old.earned = [MPBadge.firstStory.id: oldDate]
        store.save(old, for: profile.id)

        let ledger = store.ledger(for: profile, stories: [], now: at(11, 16))
        XCTAssertEqual(ledger.earned[MPBadge.firstStory.id], oldDate, "eski rozetin tarihi kalır")
        XCTAssertTrue(ledger.earnedIDs.contains("threeStories"))
        XCTAssertTrue(ledger.seen.contains("threeStories"), "geriye dönük rozet kutlanmaz")
        XCTAssertEqual(ledger.catalogVersion, MPBadgeCatalog.version)
        XCTAssertNotNil(ledger.morningRuleSince)
        XCTAssertEqual(store.ledger(for: profile, stories: [], now: at(11, 17)), ledger, "bir kez göç eder")
    }

    func testAFreshFinishIsNotMarkedSeen() {
        let defaults = UserDefaults(suiteName: "BadgePlanTests-\(UUID().uuidString)")!
        let store = MPBadgeStore(defaults: defaults)
        let profile = UserProfile(name: "Ada", age: 6)
        var story = ReaderFixtures.textStory(pages: 2)
        story.childProfileID = profile.id
        let awards = store.recordFinished(story, profile: profile, stories: [], now: at(11, 16))
        XCTAssertTrue(awards.badges.contains(.firstStory))
        XCTAssertFalse(store.storedLedger(for: profile.id)!.seen.contains(MPBadge.firstStory.id),
                       "masal sonu anı kutlayacak (R4)")
    }

    // MARK: - R2: masalın bilgisi

    private func engineStory(strategy: String = "direct", family: String? = nil) -> MagicPaper.Story {
        var story = MagicPaper.Story(title: "Bir", childName: "Ada", theme: .fantasy, language: .turkish,
                                     status: .completed,
                                     pages: [MagicPaper.StoryPage(title: "", text: "a", imagePrompt: ""),
                                             MagicPaper.StoryPage(title: "", text: "b", imagePrompt: "")])
        story.origin = StoryOrigin(seed: "s", storyIdeaID: nil, blueprintID: "bp", settingID: "orman",
                                   companionID: "baykus", discoveryID: "d", fingerprint: "f",
                                   catalogVersion: "c", worldID: nil, modeID: "adventure",
                                   selectionStrategy: strategy, ageBand: "5-6")
        story.origin?.familyCharacterID = family
        story.pages[0].words = [StoryWord(id: "w1", term: "fener", meaning: "m", surface: "fener")]
        story.pages[1].words = [StoryWord(id: "w1", term: "fener", meaning: "m", surface: "fener"),
                                StoryWord(id: "w2", term: "patika", meaning: "m", surface: "patika")]
        return story
    }

    func testFactsComeFromTheStoryOrigin() {
        let facts = MPBadgeStore.facts(for: engineStory(family: "anneanne"))
        XCTAssertEqual(facts.placeID, "orman")
        XCTAssertEqual(facts.companionIDs, ["baykus"])
        XCTAssertEqual(facts.familyMemberIDs, ["anneanne"])
        XCTAssertEqual(Set(facts.newWords), ["w1", "w2"], "aynı kelime bir kez")
        XCTAssertFalse(facts.isSurprise)
        XCTAssertFalse(facts.heardFamilyVoice)
        XCTAssertNil(facts.classicID)
        XCTAssertNil(facts.originalID)
    }

    func testASurpriseStoryAndTheFamilyVoiceAreRecorded() {
        let facts = MPBadgeStore.facts(for: engineStory(strategy: "surprise"), heardFamilyVoice: true)
        XCTAssertTrue(facts.isSurprise)
        XCTAssertTrue(facts.heardFamilyVoice)
        XCTAssertTrue(facts.familyMemberIDs.isEmpty)
    }

    func testAStoryWithoutOriginGivesOnlyItsWords() {
        var story = ReaderFixtures.textStory(pages: 2)
        story.origin = nil
        let facts = MPBadgeStore.facts(for: story)
        XCTAssertNil(facts.placeID)
        XCTAssertTrue(facts.companionIDs.isEmpty)
        XCTAssertFalse(facts.isSurprise)
    }

    func testFinishingARealStoryFillsTheNewFamilies() {
        let defaults = UserDefaults(suiteName: "BadgePlanTests-\(UUID().uuidString)")!
        let store = MPBadgeStore(defaults: defaults)
        let profile = UserProfile(name: "Ada", age: 6)
        var story = engineStory(strategy: "surprise", family: "dede")
        story.childProfileID = profile.id
        let awards = store.recordFinished(story, profile: profile, stories: [], heardFamilyVoice: true,
                                          now: at(11, 16))
        let ids = Set(awards.badges.map(\.id))
        XCTAssertTrue(ids.isSuperset(of: ["firstStory", "firstAdventure", "firstWord", "surprise",
                                         "familyInStory", "familiarVoice"]))
        let ledger = store.storedLedger(for: profile.id)!
        XCTAssertEqual(ledger.places, ["orman"])
        XCTAssertEqual(ledger.companions, ["baykus"])
    }

    func testTheWordCardFlagWaitsForTheStoryEnding() {
        let defaults = UserDefaults(suiteName: "BadgePlanTests-\(UUID().uuidString)")!
        let store = MPBadgeStore(defaults: defaults)
        let profile = UserProfile(name: "Ada", age: 6)
        store.markWordCardOpened(for: profile, stories: [], now: at(11, 16))
        XCTAssertNil(store.storedLedger(for: profile.id)?.earned["wordCard"], "masal ortasında kutlama yok")
        var story = ReaderFixtures.textStory(pages: 2)
        story.childProfileID = profile.id
        let awards = store.recordFinished(story, profile: profile, stories: [], now: at(11, 16))
        XCTAssertTrue(awards.badges.contains { $0.id == "wordCard" })
    }

    // MARK: - R3: Masal anıları

    func testMemoriesNameTheStoryPlaceAndFriendNotACount() {
        var a = engineStory(); a.title = "Orman Feneri"
        var b = engineStory(); b.title = "Deniz Kabuğu"
        var ledger = MPBadgeLedger()
        ledger.recordFinished(MPBadgeStore.facts(for: a), at: at(11, 1), calendar: calendar)
        ledger.recordFinished(MPBadgeStore.facts(for: b), at: at(11, 2), calendar: calendar)
        ledger.recordFinished(MPBadgeStore.facts(for: b), at: at(11, 5), calendar: calendar)
        let memories = MPBadgeMemories.build(ledger: ledger, stories: [a, b],
                                             placeName: { $0 == "orman" ? "Fısıltı Ormanı" : nil },
                                             companionName: { $0 == "baykus" ? "Baykuş" : nil })
        let byKind = Dictionary(uniqueKeysWithValues: memories.map { ($0.kind, $0.value) })
        XCTAssertEqual(byKind[.firstStory], "Orman Feneri")
        XCTAssertEqual(byKind[.mostRead], "Deniz Kabuğu")
        XCTAssertEqual(byKind[.favoritePlace], "Fısıltı Ormanı")
        XCTAssertEqual(byKind[.closestFriend], "Baykuş")
        XCTAssertFalse(memories.contains { $0.value.contains { $0.isNumber } })
    }

    func testAStoryReadOnceIsNotTheMostRead() {
        let a = engineStory()
        var ledger = MPBadgeLedger()
        ledger.recordFinished(MPBadgeStore.facts(for: a), at: at(11, 1), calendar: calendar)
        let memories = MPBadgeMemories.build(ledger: ledger, stories: [a], placeName: { _ in nil },
                                             companionName: { _ in nil })
        XCTAssertEqual(memories.map(\.kind), [.firstStory], "adı bilinmeyen yer ve dost da çıkmaz")
    }

    func testMostFrequentIsStableOnATie() {
        XCTAssertEqual(MPBadgeMemories.mostFrequent(["b", "a", "b", "a"]), "a")
        XCTAssertNil(MPBadgeMemories.mostFrequent(["", ""]))
    }

    // MARK: - R4: masal sonu anı ve haberler

    func testNewsLeaveOneDotAndOneHomeNote() {
        let news = MPBadgeNews(defaults: UserDefaults(suiteName: "BadgePlanTests-\(UUID().uuidString)")!)
        let child = UUID()
        news.announce(MPBadgeAwards(badges: [.firstStory], starLevels: []), for: child)
        XCTAssertTrue(news.hasDot(child))
        XCTAssertEqual(news.homeNote(for: child), "Yeni bir rozet buldun,")
        news.consumeHomeNote(child)
        XCTAssertNil(news.homeNote(for: child), "not bir kez söylenir")
        news.clearDot(child)
        XCTAssertFalse(news.hasDot(child))
    }

    func testARereadWithoutAwardsLeavesNoNews() {
        let news = MPBadgeNews(defaults: UserDefaults(suiteName: "BadgePlanTests-\(UUID().uuidString)")!)
        let child = UUID()
        news.announce(MPBadgeAwards(), for: child)
        XCTAssertFalse(news.hasDot(child))
        XCTAssertNil(news.homeNote(for: child))
        XCTAssertTrue(news.fresh.isEmpty)
    }

    func testAStarLevelLeadsTheMomentAndTheHomeNote() {
        let level = MPStarLevel.all[4]
        let awards = MPBadgeAwards(badges: [.tenStories], starLevels: [level])
        XCTAssertEqual(MPBadgeCopy.homeNote(awards), "Yıldızın Parlak yıldız oldu,")
        XCTAssertEqual(MPBadgeCopy.momentHeadline(badge: .tenStories, level: level), "Yıldızın Parlak yıldız oldu!")
        XCTAssertEqual(MPBadgeCopy.momentDetail(badge: .tenStories, level: level), "Yeni rozet: 10 masal")
    }

    func testATierThatGrowsSaysSoAndAFirstBadgeSaysItsName() {
        XCTAssertEqual(MPBadgeCopy.momentHeadline(badge: .sevenBedtime, level: nil), "Ay arkadaşı rozetin büyüdü!")
        XCTAssertEqual(MPBadgeCopy.momentDetail(badge: .sevenBedtime, level: nil), "7 uyku masalı")
        XCTAssertEqual(MPBadgeCopy.momentHeadline(badge: .firstStory, level: nil), "Yeni rozet: İlk masal!")
        XCTAssertNil(MPBadgeCopy.momentDetail(badge: .firstStory, level: nil))
    }
}
