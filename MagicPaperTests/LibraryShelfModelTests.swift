import XCTest
import StoryEngine
import UIKit
@testable import MagicPaper

/// Kitaplığın içeriği (20 Ekim 2026): raflar, süzgeçler, sıralama, arama,
/// rozet önceliği ve Günlük klasikleri.
@MainActor
final class LibraryShelfModelTests: XCTestCase {

    /// Birkaç kitap için arama ve süzgeç gereksiz kalabalık (7 Kasım 2026).
    func testSearchAndFiltersAppearOnlyWithEnoughBooks() {
        XCTAssertFalse(LibraryShelfModel.showsFinding(itemCount: 5))
        XCTAssertTrue(LibraryShelfModel.showsFinding(itemCount: 6))
    }

    // MARK: Zaman çizgisi (21 Ekim)

    private static let now = Date(timeIntervalSince1970: 1792573200) // 21 Ekim 2026 Çarşamba 12:00
    private static var calendar: Calendar {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "Europe/Istanbul")!
        c.firstWeekday = 2
        return c
    }

    private static func daysAgo(_ n: Double) -> Date { now.addingTimeInterval(-n * 86_400) }

    func testRelativeLabelTodayYesterdayDaysAndDates() {
        let t = { (d: Date) in LibraryShelfModel.relativeLabel(for: d, now: Self.now, calendar: Self.calendar) }
        XCTAssertEqual(t(Self.now.addingTimeInterval(-60)), "Bugün")
        XCTAssertEqual(t(Self.daysAgo(1)), "Dün")
        XCTAssertEqual(t(Self.daysAgo(3)), "3 gün önce")
        XCTAssertEqual(t(Self.daysAgo(9)), "12 Ekim")
        XCTAssertEqual(t(Self.daysAgo(400)), "16 Eylül 2025")
    }

    func testRelativeLabelsFollowEnglishInterfaceLocale() {
        let locale = Locale(identifier: "en_GB")
        let label = { (date: Date) in
            LibraryShelfModel.relativeLabel(for: date, now: Self.now, calendar: Self.calendar, locale: locale)
        }
        XCTAssertEqual(label(Self.now), "Today")
        XCTAssertEqual(label(Self.daysAgo(1)), "Yesterday")
        XCTAssertEqual(label(Self.daysAgo(3)), "3 days ago")
        XCTAssertEqual(label(Self.daysAgo(9)), "12 October")
    }

    /// Kapak altı: ne zaman · süre; klasikte "Klasik · ne zaman".
    func testMetaShowsWhenAndMinutes() {
        var story = Self.story("Ay", mode: "bedtime"); story.lastReadAt = Self.daysAgo(1)
        let model = Self.model([story], classics: [Self.classic(1, "Rapunzel", openedAt: Self.daysAgo(3).timeIntervalSince1970)])
        let byTitle = Dictionary(uniqueKeysWithValues: model.items.map { ($0.title, $0) })
        XCTAssertEqual(byTitle["Ay"]?.meta, "Dün")
        XCTAssertEqual(byTitle["Rapunzel"]?.meta, "Klasik · 3 gün önce")
        // Dün açılıp ilk sayfada kalan masal yarım sayılır (MPContinueReading.isResumable).
        XCTAssertEqual(byTitle["Ay"]?.accessibilityStatus, "Uyku öncesi masalı, yarım, okumaya başlandı",
                       "mod VoiceOver'da yazıyla")
    }

    // MARK: - En çok okunan (15 Aralık 2026)

    private static func finished(_ title: String) -> Story {
        var story = Self.story(title, mode: "bedtime")
        story.lastReadAt = Self.daysAgo(1)
        story.lastReadPage = story.pages.count - 1
        return story
    }

    func testTheMostReadStorySaysSoUnderItsCover() {
        let loved = Self.finished("Ay"), other = Self.finished("Yıldız")
        let model = LibraryShelfModel.build(
            stories: [loved, other], isFavorite: { _ in false }, mostRead: loved.id,
            art: { .title($0.title, tone: .lav, modeSymbol: nil, worldSymbol: "book") },
            now: Self.now, calendar: Self.calendar)
        let byTitle = Dictionary(uniqueKeysWithValues: model.items.map { ($0.title, $0) })
        XCTAssertEqual(byTitle["Ay"]?.meta, "En çok okunan · Dün")
        XCTAssertEqual(byTitle["Yıldız"]?.meta, "Dün")
    }

    func testMostReadIsAlsoSpokenToVoiceOver() {
        let loved = Self.finished("Ay")
        let model = LibraryShelfModel.build(
            stories: [loved], isFavorite: { _ in false }, mostRead: loved.id,
            art: { .title($0.title, tone: .lav, modeSymbol: nil, worldSymbol: "book") },
            now: Self.now, calendar: Self.calendar)
        XCTAssertTrue(model.items.first?.accessibilityStatus?.contains("en çok okunan") == true)
    }

    func testTheCoverBadgeIsUnchanged() {
        let loved = Self.finished("Ay")
        let model = LibraryShelfModel.build(
            stories: [loved], isFavorite: { _ in true }, mostRead: loved.id,
            art: { .title($0.title, tone: .lav, modeSymbol: nil, worldSymbol: "book") },
            now: Self.now, calendar: Self.calendar)
        XCTAssertEqual(model.items.first?.badge, .favorite)
    }

    func testEachBookAppearsOnceRecentFirst() {
        var today = Self.story("Bugünkü", mode: "bedtime"); today.lastReadAt = Self.now.addingTimeInterval(-60)
        var yesterday = Self.story("Dünkü", mode: "adventure"); yesterday.createdAt = Self.daysAgo(1)
        var older = Self.story("Eski", mode: "bedtime"); older.createdAt = Self.daysAgo(30)
        let model = Self.model([older, yesterday, today], favorites: [today.id],
                               classics: [Self.classic(1, "Rapunzel", openedAt: Self.daysAgo(1).timeIntervalSince1970 - 60)])
        XCTAssertEqual(model.items(for: .all).map(\.title), ["Bugünkü", "Dünkü", "Rapunzel", "Eski"])
    }

    /// Sıra menüsü: yeni yazılan ve ada göre (Türkçe alfabe).
    func testSortNewestAndByTitle() {
        var a = Self.story("Çilek", mode: "bedtime"); a.createdAt = Self.daysAgo(10); a.lastReadAt = Self.daysAgo(0.01)
        var b = Self.story("Ceviz", mode: "bedtime"); b.createdAt = Self.daysAgo(1)
        var c = Self.story("Dut", mode: "bedtime"); c.createdAt = Self.daysAgo(5)
        let model = Self.model([a, b, c])
        XCTAssertEqual(model.items(for: .all).map(\.title), ["Çilek", "Ceviz", "Dut"], "son okunan")
        XCTAssertEqual(model.items(for: .all, sort: .newest).map(\.title), ["Ceviz", "Dut", "Çilek"])
        XCTAssertEqual(model.items(for: .all, sort: .title).map(\.title), ["Ceviz", "Çilek", "Dut"])
    }

    /// Okunan eski masal en üste çıkar: sıralama son okunmaya göre.
    func testReadingMovesABookToTheTop() {
        var old = Self.story("Eski ama dün okundu", mode: "bedtime")
        old.createdAt = Self.daysAgo(40); old.lastReadAt = Self.daysAgo(1)
        var new = Self.story("Yeni", mode: "bedtime"); new.createdAt = Self.daysAgo(3)
        let model = Self.model([new, old])
        XCTAssertEqual(model.items.map(\.title), ["Eski ama dün okundu", "Yeni"])
    }

    func testStoryWithoutModeIsUnderAllOnly() {
        let model = Self.model([ReaderFixtures.textStory(pages: 2)])
        XCTAssertEqual(model.items(for: .all).count, 1)
        XCTAssertEqual(model.availableFilters, [.all])
        XCTAssertEqual(model.items.first?.kindLabel, "masal")
    }

    /// Eski "growth" kaydı Öğrenelim süzgecinde.
    func testLegacyGrowthStoryIsUnderLearning() {
        let model = Self.model([Self.story("Eski", mode: "growth")])
        XCTAssertEqual(model.items(for: .mode(.learning)).count, 1)
    }

    // MARK: Süzgeçler

    func testFiltersAreOnlyAllStoriesAndClassics() {
        let half = Self.story("Öğren", mode: "learning")
        let model = Self.model([half, Self.story("Ay", mode: "bedtime")], favorites: [half.id],
                               classics: [Self.classic(1, "Rapunzel")])
        XCTAssertEqual(model.availableFilters, [.all, .stories, .classics])
        XCTAssertEqual(Self.model([half]).availableFilters, [.all], "tek tür kitap: çip yok")
    }

    func testModeFilterExcludesClassics() {
        let model = Self.model([Self.story("Ay", mode: "bedtime")], classics: [Self.classic(1, "Rapunzel")])
        XCTAssertEqual(model.items(for: .mode(.bedtime)).map(\.title), ["Ay"])
        XCTAssertEqual(model.items(for: .classics).map(\.title), ["Rapunzel"])
    }

    // MARK: Sıralama ve devam

    func testItemsAreNewestActivityFirst() {
        var old = Self.story("Eski", mode: "bedtime")
        old.createdAt = Date(timeIntervalSince1970: 100)
        var readRecently = Self.story("Dün okunan", mode: "bedtime")
        readRecently.createdAt = Date(timeIntervalSince1970: 50)
        readRecently.lastReadAt = Date(timeIntervalSince1970: 500)
        let model = Self.model([old, readRecently])
        XCTAssertEqual(model.items.map(\.title), ["Dün okunan", "Eski"])
    }

    func testContinueShowsOnlyPartlyReadNewestFirst() {
        var a = Self.story("A", mode: "bedtime", pages: 4)
        a.lastReadPage = 1; a.lastReadAt = Date(timeIntervalSince1970: 10)
        var b = Self.story("B", mode: "bedtime", pages: 4)
        b.lastReadPage = 2; b.lastReadAt = Date(timeIntervalSince1970: 20)
        var done = Self.story("Bitti", mode: "bedtime", pages: 4)
        done.lastReadPage = 3; done.lastReadAt = Date(timeIntervalSince1970: 30)
        let model = Self.model([a, b, done], classics: [Self.classic(1, "Rapunzel", fraction: 0.5, openedAt: 5)])
        XCTAssertEqual(model.continueItems(limit: 2).map(\.title), ["B", "A"])
        XCTAssertEqual(model.continueItems().map(\.title), ["B"], "varsayılan: tek kart")
    }

    func testLargeShelfCountsAndContinuationLimit() {
        let stories = (0..<500).map { index -> Story in
            var story = Self.story("Kitap \(index)", mode: "bedtime", pages: 4)
            if index < 10 {
                story.lastReadPage = 1
                story.lastReadAt = Date(timeIntervalSince1970: Double(index))
            }
            return story
        }
        let model = Self.model(stories)
        XCTAssertEqual(model.storyCount, 500)
        XCTAssertEqual(model.classicCount, 0)
        XCTAssertEqual(model.continueItems(limit: 7).count, 7)
        XCTAssertTrue(model.continueItems(limit: 0).isEmpty)
        XCTAssertTrue(model.continueItems(limit: -1).isEmpty)
    }

    func testStoryOpenedOnFirstPageCanResumeAtZeroPercent() {
        var opened = Self.story("Açılan", mode: "bedtime", pages: 4)
        opened.lastReadPage = 0
        let unopened = Self.story("Yeni", mode: "bedtime", pages: 4)
        let model = Self.model([opened, unopened])

        XCTAssertEqual(model.continueItems().map(\.id), [opened.id])
        XCTAssertEqual(model.continueItems().first?.progress, 0)
    }

    // MARK: Arama

    func testSearchMatchesTitleModeAndWorldWithTurkishFolding() {
        let model = Self.model([Self.story("İrem ve Işık", mode: "bedtime"),
                                Self.story("Dağ", mode: "adventure")])
        XCTAssertEqual(model.items(for: .all, query: "irem").map(\.title), ["İrem ve Işık"])
        XCTAssertEqual(model.items(for: .all, query: "ışık").map(\.title), ["İrem ve Işık"])
        XCTAssertEqual(model.items(for: .all, query: "uyku").map(\.title), ["İrem ve Işık"])
        XCTAssertEqual(model.items(for: .all, query: "orman").count, 2, "dünya adı: Orman Macerası")
        XCTAssertTrue(model.items(for: .all, query: "  ").count == 2, "boş arama süzmez")
    }

    func testFindingOneFavoriteInALibraryWith120Books() {
        let books = (0..<120).map { Self.story("Işık Masalı \($0)", mode: "bedtime") }
        let favorite = books[119]
        let model = Self.model(books, favorites: [favorite.id])

        XCTAssertEqual(model.items.count, 120)
        XCTAssertEqual(model.items(for: .all, query: "ışık masalı 119").map(\.id), [favorite.id])
        XCTAssertEqual(model.items.filter { $0.isFavorite }.map(\.id), [favorite.id])
    }

    func testSearchAndFilterCombine() {
        let model = Self.model([Self.story("Ay", mode: "bedtime"), Self.story("Ay Dede", mode: "adventure")])
        XCTAssertEqual(model.items(for: .mode(.adventure), query: "ay").map(\.title), ["Ay Dede"])
    }

    func testClassicIsFoundByTitleAndWord() {
        let model = Self.model([], classics: [Self.classic(1, "Rapunzel")])
        XCTAssertEqual(model.items(for: .all, query: "rapun").count, 1)
        XCTAssertEqual(model.items(for: .all, query: "klasik").count, 1)
    }

    // MARK: Rozet

    func testBadgePriorityHalfThenEpisodeThenFavorite() {
        var episode = Self.story("Bölüm", mode: "adventure", pages: 4)
        episode.origin?.seriesEpisode = 2
        let fav = Self.story("Favori", mode: "adventure")
        var halfEpisode = Self.story("Yarım bölüm", mode: "adventure", pages: 4)
        halfEpisode.origin?.seriesEpisode = 3
        halfEpisode.lastReadPage = 1
        let model = Self.model([episode, fav, halfEpisode], favorites: [episode.id, fav.id, halfEpisode.id])
        let byID = Dictionary(uniqueKeysWithValues: model.items.map { ($0.id, $0) })
        XCTAssertEqual(byID[episode.id]?.badge, .episode(2, of: 5), "bölüm favoriden önce")
        XCTAssertEqual(byID[fav.id]?.badge, .favorite)
        if case .progress = byID[halfEpisode.id]?.badge {} else { XCTFail("yarım her şeyden önce") }
    }

    // MARK: Kapak

    /// Kendi masalının kapağı başlık kapağı: adı ve modun tonu kapakta.
    func testOwnStoryCoverIsATitleCoverInItsModeTone() {
        let companionID = "companion_fox_pilot_001"
        let bedtime = Self.story("Ay Dede", mode: "bedtime", companionID: companionID)
        XCTAssertEqual(LibraryShelfModel.coverArt(bedtime),
                       .title("Ay Dede", tone: .lav, modeSymbol: StoryMode.bedtime.symbol,
                              worldSymbol: MP.World.orman.icon, companionID: companionID,
                              world: .orman))
        XCTAssertEqual(ReaderStory(from: bedtime).companionID, companionID)
        guard case .title(_, let tone, let symbol, _, _, _) = LibraryShelfModel.coverArt(ReaderFixtures.textStory(pages: 2)) else {
            return XCTFail("modsuz masal da başlık kapağı almalı")
        }
        XCTAssertEqual(tone, .sky)
        XCTAssertNil(symbol, "modu bilinmeyen masalda mod simgesi yok")
    }

    /// Her dünyanın boyalı kapağı katalogda; eksik biri sessizce kâğıda düşmesin.
    func testEveryWorldHasAPaintedCover() {
        for world in MP.World.allCases {
            XCTAssertNotNil(UIImage(named: "Covers/cover-world-\(world.rawValue)"), world.rawValue)
        }
    }

    /// Arabalar'ın üç mekânı da araba kapağını alır (26 Aralık 2026).
    func testCarSettingsUseTheCarCover() throws {
        let settings = try ContentCatalogLoader().load().catalog.settings.filter { $0.tags.contains("car") }
        XCTAssertEqual(settings.count, 3)
        for setting in settings {
            XCTAssertEqual(MP.World.from(settingTags: setting.tags), .araba, setting.id.rawValue)
        }
    }

    /// Sarı ve yeşil kapakta başlık koyu tonda okunmuyordu (2.0:1, 3.0:1).
    func testCoverTitleColorAvoidsLowContrastDeepTones() {
        XCTAssertEqual(MPWorldTone.yellow.coverTitle, MPColor.yellowText)
        XCTAssertEqual(MPWorldTone.green.coverTitle, MPColor.greenText)
        XCTAssertEqual(MPWorldTone.lav.coverTitle, MPWorldTone.lav.deep)
    }

    // MARK: Yardımcılar

    private static func model(_ stories: [Story], favorites: Set<UUID> = [],
                              classics: [(tale: ClassicTale, fraction: Double, openedAt: Date)] = []) -> LibraryShelfModel {
        LibraryShelfModel.build(stories: stories, isFavorite: { favorites.contains($0) },
                                classics: classics, art: { .title($0.title, tone: .lav, modeSymbol: nil, worldSymbol: "book") },
                                now: now, calendar: calendar)
    }

    private static func story(_ title: String, mode: String, pages: Int = 2, companionID: String = "c") -> Story {
        var story = ReaderFixtures.textStory(pages: pages, title: title)
        story.origin = StoryOrigin(
            seed: "s", storyIdeaID: nil, blueprintID: "b", settingID: "st",
            companionID: companionID, discoveryID: "d", fingerprint: "f", catalogVersion: "v",
            worldID: "orman", modeID: mode, selectionStrategy: "direct", ageBand: "5-6"
        )
        return story
    }

    private static func classic(_ n: Int, _ title: String, fraction: Double = 1,
                                openedAt: TimeInterval = 0) -> (tale: ClassicTale, fraction: Double, openedAt: Date) {
        (ClassicsCatalogTests.tale(n, title), fraction, Date(timeIntervalSince1970: openedAt))
    }
}
