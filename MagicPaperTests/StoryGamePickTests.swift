import StoryEngine
import XCTest
@testable import MagicPaper

/// Her masalın sonunda bir oyun vardır (karar: 25 Aralık 2026, Batuhan).
final class StoryGamePickTests: XCTestCase {

    func testFiveFriendsTable() {
        let table: [String: StoryGame] = ["A2": .sign, "L3": .drop, "L1": .knock, "L2": .twoSides, "A1": .steps,
                                          "A3": .retrace, "U1": .paperStage, "U2": .paperStage, "U3": .paperStage]
        for (structure, game) in table {
            XCTAssertEqual(StoryGame.wanted(blueprintID: structure, family: nil), game, structure)
        }
    }

    func testFamilyTable() {
        let table: [NarrativeFamily: StoryGame] = [.appeal: .sign, .charge: .drop, .unexplained: .knock,
                                                   .misreading: .twoSides, .threshold: .steps, .absence: .retrace]
        XCTAssertEqual(table.count, NarrativeFamily.allCases.count)
        for (family, game) in table {
            XCTAssertEqual(StoryGame.wanted(blueprintID: "bp_x", family: family), game, family.rawValue)
        }
    }

    func testNightAlwaysWins() {
        for structure in ["A2", "L3", "U1", "bp_x"] {
            for family in NarrativeFamily.allCases {
                XCTAssertEqual(StoryGame.pick(blueprintID: structure, family: family, night: true), .blanket)
            }
        }
        XCTAssertEqual(StoryGame.pick(blueprintID: nil, family: nil, night: true), .blanket)
    }

    func testUnbuiltGamesFallBackToThePaperStage() {
        XCTAssertEqual(StoryGame.pick(blueprintID: "L1", family: nil, night: false), .paperStage)
        XCTAssertEqual(StoryGame.pick(blueprintID: "A2", family: nil, night: false), .sign)
    }

    func testUnknownStoriesStillGetAGame() {
        for id in [nil, "", "A7", "bp_yeni_001"] {
            XCTAssertEqual(StoryGame.pick(blueprintID: id, family: nil, night: false), .paperStage)
        }
    }

    func testEveryShippedStoryGetsABuiltGame() throws {
        let payload = try XCTUnwrap(JSONSerialization.jsonObject(with: P56BundledSource.bundledBytes()) as? [String: Any])
        let books = try XCTUnwrap(payload["books"] as? [[String: Any]])
        XCTAssertEqual(books.count, 90)
        for book in books {
            let structure = try XCTUnwrap(book["structureID"] as? String)
            XCTAssertTrue(StoryGame.built.contains(StoryGame.pick(blueprintID: structure, family: nil, night: false)))
            if !structure.hasPrefix("U") {
                XCTAssertNotEqual(StoryGame.wanted(blueprintID: structure, family: nil), .paperStage, structure)
            }
        }
        for blueprint in try ContentCatalogLoader().load().catalog.blueprints {
            let family = try XCTUnwrap(blueprint.family, "\(blueprint.id)")
            XCTAssertTrue(StoryGame.built.contains(StoryGame.pick(blueprintID: "\(blueprint.id)", family: family, night: false)))
        }
    }

    func testFamilyComesFromTheCatalogNotTheName() throws {
        let catalog = try ContentCatalogLoader().load().catalog
        XCTAssertEqual(OfflineStoryService.family(of: "bp_charge_tending_001", in: catalog), .charge)
        // Uyku yayındaki masallar gündüz Kâğıt sahneye düşer.
        for blueprint in catalog.blueprints where blueprint.arc == .bedtime {
            XCTAssertNil(OfflineStoryService.family(of: "\(blueprint.id)", in: catalog), "\(blueprint.id)")
        }
        XCTAssertTrue(catalog.blueprints.contains { $0.arc == .bedtime })
        XCTAssertNil(OfflineStoryService.family(of: "bp_yeni_001", in: catalog))
    }
}
