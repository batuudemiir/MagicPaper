import XCTest
@testable import MagicPaper

/// Masallar'ın tepe sayfaları (29 Aralık 2026): kartların dizilişi, seçim, süzgeç, uçuş.
@MainActor
final class MasallarHillTests: XCTestCase {
    private let catalog = ClassicsCatalog.load(from: .main)

    // MARK: - Raf kartları

    private func door(_ shelf: ClassicShelf?) -> ShelfDoor { ShelfDoor(shelf: shelf, count: 1, books: []) }

    func testNoShelfStandsAloneInItsRow() {
        let fronts: [ShelfDoor] = [door(.klasikler), door(.anadolu), door(.fabllar), door(.uyku)]
        let even = ShelfDoor.layout(fronts + [door(.seriler), door(.besDakika), door(.hayvanlar), door(nil)])
        XCTAssertEqual(even.wide.count, 4)
        XCTAssertEqual(even.small.map(\.shelf), [.seriler, .besDakika, .hayvanlar, nil])
        XCTAssertNil(even.last)
        let odd = ShelfDoor.layout(fronts + [door(.seriler), door(.besDakika), door(.hayvanlar), door(.sesli), door(nil)])
        XCTAssertEqual(odd.small.count, 4)
        XCTAssertNotNil(odd.last)
        XCTAssertNil(odd.last?.shelf)
    }

    func testEveryDoorOpensAShelfWithBooks() {
        let doors = ClassicsLibrary.shared.doors
        XCTAssertNil(doors.last?.shelf)
        XCTAssertFalse(doors.contains { $0.shelf == .orijinal })
        for door in doors {
            XCTAssertGreaterThan(door.count, 0, door.title)
            XCTAssertFalse(door.books.isEmpty, door.title)
        }
    }

    // MARK: - Bana bir masal seç

    func testThePickDoesNotRepeatUntilTheShelfIsDone() {
        let items = Array(catalog.items(in: .klasikler).prefix(5))
        var seen: [UUID] = []
        for _ in items {
            let next = ShelfPicker.pick(from: items, seen: seen, age: nil, read: [], pending: []) { _ in 0 }
            seen.append(next!.id)
        }
        XCTAssertEqual(Set(seen).count, items.count)
        let again = ShelfPicker.pick(from: items, seen: seen, age: nil, read: [], pending: []) { _ in 0 }
        XCTAssertNotEqual(again?.id, seen.last)
    }

    func testThePickPrefersTheChildsAgeThenAnUnreadTale() throws {
        let items = catalog.items(in: .klasikler)
        let age = 6
        let fitting = items.filter { $0.fits(age: age) }
        XCTAssertGreaterThan(fitting.count, 1)
        let read = Set(fitting.dropLast().map(\.id))
        let pick = try XCTUnwrap(ShelfPicker.pick(from: items, seen: [], age: age, read: read, pending: []) { $0 - 1 })
        XCTAssertEqual(pick.id, fitting.last?.id)
        XCTAssertNil(ShelfPicker.pick(from: [], seen: [], age: age, read: [], pending: []))
    }

    // MARK: - Süzgeç

    func testOnlyFiltersThatNarrowTheShelfAreShown() {
        for shelf in ClassicShelf.allCases {
            let items = catalog.items(in: shelf)
            let options = ShelfFilter.options(for: items) { _ in false }
            XCTAssertFalse(options.contains(.voiced))
            for option in options where option != .all {
                let left = items.filter { option.matches($0) { _ in false } }.count
                XCTAssertTrue((1..<items.count).contains(left), "\(shelf) \(option)")
            }
        }
        XCTAssertFalse(ShelfFilter.options(for: catalog.items(in: .besDakika)) { _ in false }.contains(.short))
    }

    // MARK: - Masalın rafı

    func testTheTaleKeepsTheShelfItWasTakenFrom() throws {
        let tale = try XCTUnwrap(catalog.tales.first { $0.shelves.count > 1 && !$0.isEpisode })
        let items: (ClassicShelf) -> [UUID] = { self.catalog.items(in: $0).map(\.id) }
        XCTAssertEqual(TaleShelf.of(tale, path: [.shelf(tale.shelves[1]), .tale(tale.id)], items: items), tale.shelves[1])
        XCTAssertEqual(TaleShelf.of(tale, path: [.tale(tale.id)], items: items), tale.shelves[0])
        XCTAssertEqual(TaleShelf.of(tale, path: [.shelf(nil), .tale(tale.id)], items: items), tale.shelves[0])
    }

    // MARK: - Seri

    func testEpisodesStayInsideTheRow() {
        XCTAssertEqual(EpisodeHill.window(around: 0, count: 5), [0, 1, 2, 3])
        XCTAssertEqual(EpisodeHill.window(around: 4, count: 5), [1, 2, 3, 4])
        XCTAssertEqual(EpisodeHill.window(around: 0, count: 0), [])
        XCTAssertEqual(EpisodeHill.x(0), 141)
        XCTAssertEqual(EpisodeHill.x(-2) + EpisodeHill.x(2), 282)
        XCTAssertEqual(EpisodeWords.action(number: 1, status: .unread), "Okumaya başla")
        XCTAssertEqual(EpisodeWords.action(number: 3, status: .unread), "Bunu oku")
        XCTAssertEqual(EpisodeWords.eyebrow(number: 2, unit: "fıkra", status: .finished), "2. fıkra, okundu")
    }

    // MARK: - Uçan kitap

    func testTheBookLeavesTheShelfAndLandsOnTheHill() {
        let from = CGRect(x: 20, y: 500, width: 60, height: 80), to = CGRect(x: 140, y: 150, width: 120, height: 165)
        let path = FlightPath(from: from, to: to, arc: 60)
        let start = path.pose(at: 0), end = path.pose(at: 1.4)
        XCTAssertEqual(start.foot, CGPoint(x: from.midX, y: from.maxY))
        XCTAssertEqual(start.scale, 0.5, accuracy: 0.001)
        XCTAssertEqual(end.foot.x, to.midX, accuracy: 0.001)
        XCTAssertEqual(end.foot.y, to.maxY, accuracy: 0.001)
        XCTAssertEqual(end.scale, 1, accuracy: 0.001)
        XCTAssertEqual(end.turn, 0)
    }
}
