import XCTest
@testable import MagicPaper

/// FAZ 20 · Günlük: katalog sorguları, doğrulama ve günün masalı.
final class ClassicsCatalogTests: XCTestCase {

    // MARK: - Örnek katalog

    static let seriesID = UUID(uuidString: "00000000-0000-0000-0000-0000000000A1")!

    static func tale(
        _ n: Int, _ title: String, origin: ClassicOrigin = .grimm, shelves: [ClassicShelf] = [.klasikler],
        ages: ClosedRange<Int> = 5...7, minutes: Int = 8, classic: Bool = false,
        series: UUID? = nil, episode: Int? = nil, cover: String? = nil
    ) -> ClassicTale {
        ClassicTale(
            id: UUID(uuidString: String(format: "00000000-0000-0000-0000-%012d", n))!,
            slug: "masal-\(n)", title: title, origin: origin, byline: "Grimm",
            ageMin: ages.lowerBound, ageMax: ages.upperBound, minutes: minutes,
            summary: "Özet", shelves: series == nil ? shelves : [],
            cover: cover ?? "kapak-\(n)", coverFocus: .center,
            attribution: "Grimm Kardeşler, 1812.", coverCredit: "Görsel: Johnny Gruelle, 1914. Kamu malı.",
            soft: ClassicText(pages: ["Bir varmış.", "Bir yokmuş."]),
            classic: classic ? ClassicText(pages: ["Bir.", "İki.", "Üç."]) : nil,
            seriesID: series, episode: episode)
    }

    static var file: ClassicsCatalogFile {
        let tales = [
            tale(1, "Rapunzel", classic: true),
            tale(2, "Kırmızı Başlıklı Kız", ages: 3...7, classic: true),
            tale(3, "Külkedisi", origin: .perrault),
            tale(4, "Tavşan ile Kaplumbağa", origin: .aesop, shelves: [.fabllar, .hayvanlar], ages: 3...6, minutes: 4),
            tale(5, "Üç Turunçlar", origin: .anadolu, shelves: [.anadolu], ages: 7...10),
            tale(6, "Keloğlan ile Dev Anası", origin: .anadolu, series: seriesID, episode: 1),
            tale(7, "Keloğlan ve Sihirli Değnek", origin: .anadolu, series: seriesID, episode: 2),
        ]
        let series = ClassicSeries(
            id: seriesID, slug: "keloglan", title: "Keloğlan Masalları", byline: "Anadolu",
            ageMin: 5, ageMax: 8, summary: "Saçı yok ama aklı çok.", shelves: [.anadolu],
            cover: "kapak-keloglan", coverFocus: .center, attribution: "Anadolu sözlü halk anlatısı.",
            coverCredit: "Görsel: MagicPaper.", bookTitle: "1. Kitap", unitName: "masal")
        return ClassicsCatalogFile(
            version: 1, tales: tales, series: [series],
            weeklyPicks: ClassicWeeklyPicks(weekOf: "2026-10-12", ids: [tales[1].id, seriesID, tales[0].id]),
            originals: [])
    }

    var catalog: ClassicsCatalog { ClassicsCatalog(file: Self.file) }

    // MARK: - Raflar

    func testStandaloneTalesLeaveOutEpisodes() {
        XCTAssertEqual(catalog.standaloneTales.map(\.title),
                       ["Rapunzel", "Kırmızı Başlıklı Kız", "Külkedisi", "Tavşan ile Kaplumbağa", "Üç Turunçlar"])
    }

    func testAnadoluShelfHoldsTalesAndSeries() {
        let titles = catalog.items(in: .anadolu).map(\.title)
        XCTAssertEqual(titles, ["Üç Turunçlar", "Keloğlan Masalları"])
    }

    func testSeriesShelfIsDerived() {
        XCTAssertEqual(catalog.items(in: .seriler).map(\.title), ["Keloğlan Masalları"])
        if case .series(_, let count) = catalog.items(in: .seriler)[0] {
            XCTAssertEqual(count, 2)
        } else { XCTFail("seri bekleniyordu") }
    }

    func testFiveMinuteShelfComesFromLength() {
        XCTAssertEqual(catalog.items(in: .besDakika).map(\.title), ["Tavşan ile Kaplumbağa"])
    }

    func testVoicedShelfIsEmptyUntilNarrationExists() {
        XCTAssertTrue(catalog.items(in: .sesli).isEmpty)
    }

    func testAgeFilterKeepsOnlyFittingItems() {
        XCTAssertEqual(catalog.items(in: .anadolu, age: 5).map(\.title), ["Keloğlan Masalları"])
        XCTAssertEqual(catalog.items(in: nil, age: 3).map(\.title), ["Kırmızı Başlıklı Kız", "Tavşan ile Kaplumbağa"])
    }

    func testSeriesMetaCountsEpisodes() {
        XCTAssertEqual(catalog.item(Self.seriesID)?.meta, "Anadolu · 2 masal")
        XCTAssertEqual(catalog.tale(UUID(uuidString: "00000000-0000-0000-0000-000000000001")!)?.fullMeta,
                       "Grimm · 5-7 yaş")
    }

    func testEpisodesAreInOrder() {
        XCTAssertEqual(catalog.episodes(of: Self.seriesID).compactMap(\.episode), [1, 2])
    }

    func testWeeklyPicksKeepEditorOrder() {
        XCTAssertEqual(catalog.weeklyPicks.map(\.title), ["Kırmızı Başlıklı Kız", "Keloğlan Masalları", "Rapunzel"])
    }

    func testSimilarPrefersSameOriginAndSkipsItself() {
        let rapunzel = catalog.standaloneTales[0]
        let similar = catalog.similar(to: rapunzel).map(\.title)
        XCTAssertFalse(similar.contains("Rapunzel"))
        XCTAssertEqual(similar.first, "Kırmızı Başlıklı Kız")
    }

    func testSearchIgnoresCaseAndTurkishMarks() {
        XCTAssertEqual(catalog.search("kulkedisi").map(\.title), ["Külkedisi"])
        XCTAssertEqual(catalog.search("RAPUNZEL").map(\.title), ["Rapunzel"])
        // Bölüm adı serinin kendisini bulur.
        XCTAssertEqual(catalog.search("değnek").map(\.title), ["Keloğlan Masalları"])
    }

    func testNarrationFallsBackToSoft() {
        let kulkedisi = catalog.standaloneTales[2]
        XCTAssertEqual(kulkedisi.text(.classic), kulkedisi.soft)
        let rapunzel = catalog.standaloneTales[0]
        XCTAssertEqual(rapunzel.text(.classic).pages.count, 3)
    }

    // MARK: - Günün masalı

    func testTodaysTaleIsDeterministic() {
        let a = catalog.todaysTale(day: "2026-10-13", age: 6, read: [], pinned: nil)
        let b = catalog.todaysTale(day: "2026-10-13", age: 6, read: [], pinned: nil)
        XCTAssertNotNil(a)
        XCTAssertEqual(a, b)
    }

    func testTodaysTaleFitsAgeAndIsNeverAnEpisode() {
        for offset in 0..<30 {
            let day = String(format: "2026-11-%02d", offset % 28 + 1)
            let tale = catalog.todaysTale(day: day, age: 9, read: [], pinned: nil)
            XCTAssertEqual(tale?.title, "Üç Turunçlar", day)
        }
        for offset in 1...28 {
            let tale = catalog.todaysTale(day: String(format: "2026-12-%02d", offset), age: 5, read: [], pinned: nil)
            XCTAssertFalse(tale?.isEpisode ?? true)
        }
    }

    func testTodaysTalePrefersUnread() {
        let fiveYearOld = catalog.standaloneTales.filter { $0.fits(age: 5) }
        let readAllButOne = Set(fiveYearOld.dropLast().map(\.id))
        let tale = catalog.todaysTale(day: "2026-10-13", age: 5, read: readAllButOne, pinned: nil)
        XCTAssertEqual(tale?.id, fiveYearOld.last?.id)
    }

    func testDailyPickPrefersUnopenedToInProgress() {
        let candidates = catalog.standaloneTales.filter { $0.fits(age: 5) }
        guard let unopened = candidates.last else { return XCTFail("Expected eligible books") }
        let started = Set(candidates.dropLast().map(\.id))
        for day in 1...12 {
            let pick = catalog.todaysTale(day: String(format: "2026-11-%02d", day), age: 5,
                                          read: [], pinned: nil, started: started)
            XCTAssertEqual(pick?.id, unopened.id)
        }
    }

    func testFinishedFavoriteOffersRereadOnceEveryBookWasFinished() {
        let all = catalog.standaloneTales.map(\.id)
        guard let favorite = all.last else { return XCTFail("Expected a favorite book") }
        let slides = catalog.headerSlides(today: nil, inProgress: [], isBedtime: false,
                                          finished: Set(all), favorites: [favorite])
        XCTAssertEqual(slides.first?.tale.id, favorite)
        XCTAssertEqual(slides.first?.actionTitle, "Tekrar oku")
        XCTAssertEqual(Set(slides.map(\.tale.id)).count, slides.count)
    }

    func testPinnedTaleStaysForTheDay() {
        let pinned = catalog.standaloneTales[2]
        let tale = catalog.todaysTale(day: "2026-10-13", age: 6, read: [pinned.id], pinned: pinned.id)
        XCTAssertEqual(tale, pinned)
    }

    func testTodaysTaleFallsBackWhenNothingFitsAge() {
        XCTAssertNotNil(catalog.todaysTale(day: "2026-10-13", age: 12, read: [], pinned: nil))
    }

    func testTodaysTaleSkipsTalesWaitingForACover() {
        let base = Self.file
        let pending = base.tales.filter { !$0.isEpisode && $0.title != "Külkedisi" }.map(\.cover)
        let file = ClassicsCatalogFile(version: 1, tales: base.tales, series: base.series,
                                       weeklyPicks: base.weeklyPicks, originals: [], pendingCovers: pending)
        for day in 1...20 {
            let tale = ClassicsCatalog(file: file).todaysTale(day: String(format: "2026-10-%02d", day),
                                                              age: 6, read: [], pinned: nil)
            XCTAssertEqual(tale?.title, "Külkedisi")
        }
    }

    func testFeaturedTaleIsTodaysTale() {
        let base = Self.file
        let rapunzel = base.tales[0]
        let file = ClassicsCatalogFile(version: 1, tales: base.tales, series: base.series,
                                       weeklyPicks: base.weeklyPicks, originals: [], featuredID: rapunzel.id)
        let tale = ClassicsCatalog(file: file).todaysTale(day: "2026-10-13", age: 9, read: [rapunzel.id], pinned: nil)
        XCTAssertEqual(tale, rapunzel)
    }

    func testHeaderSlidesOrderAndUniqueness() {
        let tales = catalog.standaloneTales
        let rapunzel = tales[0], kirmizi = tales[1]
        let slides = catalog.headerSlides(today: rapunzel, inProgress: [kirmizi.id, rapunzel.id], isBedtime: false)
        // Seçki (Kırmızı Başlıklı Kız, Keloğlan serisi, Rapunzel) yeni bir şey getirmez:
        // ikisi zaten slaytta, seri vitrine girmez.
        XCTAssertEqual(slides.map(\.kind), [.resume, .resume])
        XCTAssertEqual(slides.map(\.tale.title), ["Kırmızı Başlıklı Kız", "Rapunzel"])
    }

    func testBedtimeSlideAppearsOnlyAtBedtime() {
        let base = Self.file
        var tales = base.tales
        tales[3] = Self.tale(4, "Tavşan ile Kaplumbağa", origin: .aesop, shelves: [.uyku], ages: 3...6, minutes: 4)
        let catalog = ClassicsCatalog(file: ClassicsCatalogFile(version: 1, tales: tales, series: base.series,
                                                                weeklyPicks: base.weeklyPicks, originals: []))
        XCTAssertFalse(catalog.headerSlides(today: nil, inProgress: [], isBedtime: false).contains { $0.kind == .bedtime })
        XCTAssertEqual(catalog.headerSlides(today: nil, inProgress: [], isBedtime: true).first?.kind, .bedtime)
    }

    func testHeaderSlidesSkipPendingCoversAndRespectLimit() {
        let base = Self.file
        let file = ClassicsCatalogFile(version: 1, tales: base.tales, series: base.series,
                                       weeklyPicks: ClassicWeeklyPicks(weekOf: "2026-10-12", ids: base.tales.map(\.id)),
                                       originals: [], pendingCovers: [base.tales[2].cover])
        let slides = ClassicsCatalog(file: file).headerSlides(today: nil, inProgress: [], isBedtime: false, limit: 3)
        XCTAssertEqual(slides.count, 3)
        XCTAssertFalse(slides.contains { $0.tale.cover == base.tales[2].cover })
    }

    func testCarouselLoopStartsInTheMiddleAndWraps() {
        let count = 5
        let start = GunlukLoop.start(count: count)
        XCTAssertEqual(start % count, 0, "ilk slayttan başlar")
        XCTAssertNil(GunlukLoop.recentered(start + 7, count: count), "ortada yerinde kalır")
        // Sona yaklaşınca aynı slaydın ortadaki eşine.
        let nearEnd = GunlukLoop.length(count: count) - 2
        XCTAssertEqual(GunlukLoop.recentered(nearEnd, count: count), start + nearEnd % count)
        // Başa yaklaşınca da.
        XCTAssertEqual(GunlukLoop.recentered(3, count: count), start + 3)
        // Tek slayt döngü kurmaz.
        XCTAssertEqual(GunlukLoop.length(count: 1), 1)
        XCTAssertNil(GunlukLoop.recentered(0, count: 1))
    }

    func testDayOrdinalCountsDays() {
        XCTAssertEqual(ClassicsCatalog.dayOrdinal("1970-01-02"), 1)
        XCTAssertEqual(ClassicsCatalog.dayOrdinal("2026-10-14") - ClassicsCatalog.dayOrdinal("2026-10-13"), 1)
        XCTAssertEqual(ClassicsCatalog.dayOrdinal("bozuk"), 0)
    }

    // MARK: - Doğrulama

    func testValidCatalogHasNoIssues() {
        XCTAssertEqual(catalog.validate(assetExists: { _ in true }), [])
    }

    func testValidationFindsMissingCoversAndBrokenSeries() {
        var file = Self.file
        var tales = file.tales
        tales[0] = Self.tale(1, "Rapunzel", cover: "yok")
        tales[6] = Self.tale(7, "Keloğlan ve Sihirli Değnek", series: Self.seriesID, episode: 3)
        file = ClassicsCatalogFile(version: 1, tales: tales, series: file.series,
                                   weeklyPicks: ClassicWeeklyPicks(weekOf: "2026-10-12", ids: [UUID()]),
                                   originals: [])
        let problems = ClassicsCatalog(file: file).validate(assetExists: { $0 != "yok" }).map(\.problem)
        XCTAssertTrue(problems.contains("kapak yok: yok"))
        XCTAssertTrue(problems.contains("bölümler 1'den ardışık değil"))
        XCTAssertTrue(problems.contains { $0.hasPrefix("katalogda olmayan id") })
    }

    func testExpandedClassicsAreDiscoverableInBundledCatalog() {
        let catalog = ClassicsCatalog.load(from: Bundle(for: ClassicProgressStore.self))
        let newTitlesByShelf: [(ClassicShelf, Set<String>)] = [
            (.klasikler, [
                "cizmeli-kedi", "uc-kucuk-domuz", "jack-ve-sihirli-fasulye",
                "altin-sacli-kiz-ve-uc-ayi", "parmak-kiz", "bezelye-tanesi-ve-prenses", "bulbul"
            ]),
            (.fabllar, ["aslan-ile-fare", "sehir-faresi-ile-tarla-faresi", "tilki-ile-karga"])
        ]

        for (shelf, expectedSlugs) in newTitlesByShelf {
            let readableSlugs = catalog.items(in: shelf).compactMap { item -> String? in
                guard case .tale(let tale) = item, !tale.soft.pages.isEmpty else { return nil }
                return tale.slug
            }
            XCTAssertTrue(expectedSlugs.isSubset(of: Set(readableSlugs)), shelf.title)
        }
    }

    /// Telif ön incelemesiyle yayından çekilenler (Content/Classics/withheld.json,
    /// 18 Aralık 2026) pakete giren katalogda görünmemeli. Geri açılınca bu liste de güncellenir.
    func testWithheldTalesAreNotBundled() {
        let catalog = ClassicsCatalog.load(from: Bundle(for: ClassicProgressStore.self))
        let withheldTales: Set<String> = ["billur-kosk", "zumruduanka", "kadife-tavsan",
                                          "nasreddin-hoca-2", "nasreddin-hoca-5", "nasreddin-hoca-8",
                                          "nasreddin-hoca-9", "nasreddin-hoca-11"]
        let withheldSeries: Set<String> = ["keloglan", "dede-korkut-bamsi-beyrek"]
        XCTAssertFalse(catalog.tales.isEmpty)
        XCTAssertTrue(catalog.tales.filter { withheldTales.contains($0.slug) }.isEmpty)
        XCTAssertTrue(catalog.series.filter { withheldSeries.contains($0.slug) }.isEmpty)
        XCTAssertTrue(catalog.tales.filter { tale in
            withheldSeries.contains { tale.slug.hasPrefix($0 + "-") }
        }.isEmpty)
    }

    /// Pakete giren gerçek katalog: her kapak asset catalog'da, her masalın
    /// kaynak bilgisi ve sayfaları var.
    func testBundledCatalogIsValid() {
        let bundled = ClassicsCatalog.load(from: Bundle(for: ClassicProgressStore.self))
        XCTAssertFalse(bundled.tales.isEmpty, "classics_catalog.json pakette değil ya da okunamadı")
        let issues = bundled.validate(assetExists: { UIImage(named: $0) != nil })
        XCTAssertEqual(issues.map(\.description), [])
    }
}
