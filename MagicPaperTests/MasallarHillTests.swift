import XCTest
@testable import MagicPaper

/// Masallar'ın tepe sayfaları (29 Aralık 2026): sayfadaki masallar, raflar, seri, uçuş.
@MainActor
final class MasallarHillTests: XCTestCase {
    private let catalog = ClassicsCatalog.load(from: .main)

    // MARK: - Bütün masallar tek sayfada

    func testEveryTaleIsOnThePageOnce() {
        let library = ClassicsLibrary.shared
        let shown = (library.featuredOriginals + library.otherTales).map(\.id)
        XCTAssertEqual(Set(shown).count, shown.count)
        XCTAssertEqual(Set(shown), Set(library.items(in: nil).map(\.id)).union(library.featuredOriginals.map(\.id)))
        XCTAssertFalse(library.featuredOriginals.isEmpty)
    }

    func testEveryShelfMarkOpensAShelfWithBooks() {
        for mark in ShelfMark.allCases {
            XCTAssertFalse(ClassicsLibrary.shared.items(in: mark.shelf).isEmpty, mark.title)
        }
        XCTAssertEqual(Set(ShelfMark.allCases.map(\.shelf)).count, ShelfMark.allCases.count)
    }

    func testTheFablesStandOnTheAnimalShelf() {
        let animals = ClassicsLibrary.shared.items(in: .hayvanlar).map(\.id)
        XCTAssertEqual(Set(animals).count, animals.count)
        XCTAssertTrue(Set(animals).isSuperset(of: catalog.items(in: .fabllar).map(\.id)))
    }

    // MARK: - Seri

    func testTheSeriesButtonSaysWhatItDoes() {
        XCTAssertEqual(EpisodeWords.action(.unread), "Oku")
        XCTAssertEqual(EpisodeWords.action(.current), "Okumaya devam et")
        XCTAssertEqual(EpisodeWords.action(.finished), "Yeniden oku")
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
