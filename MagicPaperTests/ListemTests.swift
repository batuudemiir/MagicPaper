import XCTest
@testable import MagicPaper

/// Listem (30 Aralık 2026, Batuhan): kalbe basılan her kitap Kitaplık'ta görünür.
@MainActor
final class ListemTests: XCTestCase {
    private var defaults: UserDefaults!
    private let suite = "ListemTests"
    private var child: UUID?
    private var clock = Date(timeIntervalSince1970: 1_000)
    private let library = ClassicsLibrary.shared

    override func setUp() {
        defaults = UserDefaults(suiteName: suite)
        defaults.removePersistentDomain(forName: suite)
        child = UUID()
    }

    override func tearDown() { defaults.removePersistentDomain(forName: suite) }

    private func favorites() -> MPFavorites {
        MPFavorites(library: LibraryShelf(defaults: defaults, migration: nil), defaults: defaults,
                    childID: { [unowned self] in child },
                    now: { [unowned self] in clock.addTimeInterval(1); return clock })
    }

    private func titles(_ favorites: MPFavorites, stories: [Story] = []) -> [String] {
        ListemBook.build(saved: favorites.saved, stories: stories, library: library).map(\.title)
    }

    func testEveryHeartedBookIsListedNewestFirst() throws {
        let tale = try XCTUnwrap(library.catalog.tales.first { !$0.isEpisode })
        let series = try XCTUnwrap(library.catalog.series.first)
        let story = ReaderFixtures.textStory(pages: 2, title: "Benim masalım")
        let list = favorites()
        XCTAssertTrue(list.toggle(tale.id))
        XCTAssertTrue(list.toggle(series.id))
        XCTAssertTrue(list.toggle(story.id))
        XCTAssertEqual(titles(list, stories: [story]), ["Benim masalım", series.title, tale.title])
        XCTAssertEqual(ListemBook.build(saved: list.saved, stories: [story], library: library).map(\.kind),
                       [.story, .series, .tale])
        XCTAssertEqual(titles(favorites(), stories: [story]).count, 3, "yeniden açılınca da durur")
        XCTAssertFalse(list.toggle(series.id))
        XCTAssertEqual(titles(list, stories: [story]), ["Benim masalım", tale.title])
    }

    func testASiblingsTalesStayOut() throws {
        let tale = try XCTUnwrap(library.catalog.tales.first { !$0.isEpisode })
        let first = child, list = favorites()
        list.toggle(tale.id)
        child = UUID()
        XCTAssertFalse(list.contains(tale.id))
        XCTAssertTrue(titles(list).isEmpty)
        child = first
        XCTAssertTrue(list.contains(tale.id))
        list.forget(child: try XCTUnwrap(first))
        XCTAssertFalse(favorites().contains(tale.id))
    }

    /// Güncellemeden önce eklenenler kaybolmaz ve çıkarılabilir.
    func testOlderHeartsAreListedAndCanLeave() throws {
        let tale = try XCTUnwrap(library.catalog.tales.first { !$0.isEpisode })
        defaults.set([tale.id.uuidString], forKey: LibraryFileStore.FlagList.favorites.legacyKey)
        let list = favorites()
        XCTAssertEqual(titles(list), [tale.title])
        XCTAssertFalse(list.toggle(tale.id))
        XCTAssertTrue(titles(list).isEmpty)
        XCTAssertFalse(favorites().contains(tale.id))
    }

    func testADeletedStoryLeavesNoGap() {
        let list = favorites()
        list.toggle(UUID())
        XCTAssertTrue(titles(list).isEmpty)
    }

    // MARK: - Geri

    func testBackReturnsToTheTabTheTaleWasOpenedFrom() {
        let router = MPRouter()
        router.tab = .library
        router.openTales([.tale(UUID())])
        XCTAssertEqual(router.tab, .gunluk)
        router.masallarPath.removeLast()
        XCTAssertEqual(router.tab, .library)
    }

    func testBackStaysInTalesOtherwise() {
        let router = MPRouter()
        router.tab = .gunluk
        router.openTales([.tale(UUID())])
        router.masallarPath = []
        XCTAssertEqual(router.tab, .gunluk)

        router.tab = .home
        router.openTales([.search])
        router.stayInTales()
        router.masallarPath = [.shelf(nil)]
        router.masallarPath = []
        XCTAssertEqual(router.tab, .gunluk)

        router.tab = .home
        router.openTales([.search])
        router.tab = .corner
        router.tab = .gunluk
        router.masallarPath = []
        XCTAssertEqual(router.tab, .gunluk, "sekme değişince dönüş yeri unutulur")
    }
}
