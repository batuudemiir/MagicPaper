import Foundation
import XCTest
@testable import StoryEngine

final class P56L5CandidateLoaderTests: XCTestCase {
    func testLoadsAllNineCandidatesAndRejectsUnreviewedText() throws {
        struct Manifest: Decodable {
            struct Entry: Decodable { let id: String; let file: String; let structure: String }
            let books: [Entry]
        }

        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().deletingLastPathComponent()
        let pilots = root.appendingPathComponent("Content/Pilots")
        let source = pilots.appendingPathComponent("five-friends-56-wave1-v1")
        let revisions = pilots.appendingPathComponent("five-friends-56-wave1-revisions")
        let manifest = try JSONDecoder().decode(Manifest.self, from: Data(contentsOf: source.appendingPathComponent("manifest.json")))
        let base = try Dictionary(uniqueKeysWithValues: manifest.books.filter { $0.structure == "L5" }.map {
            ($0.id, try Data(contentsOf: source.appendingPathComponent($0.file)))
        })
        let batch = try Data(contentsOf: revisions.appendingPathComponent("l5-continuity.json"))
        let broom = try Data(contentsOf: revisions.appendingPathComponent("simitin-supurgesi.json"))
        let books = try P56L5CandidateLoader.load(batch: batch, broom: broom, baseBooks: base)
        XCTAssertEqual(books.count, 9)
        XCTAssertEqual(books.flatMap(\.pages).count, 72)

        let revised = try XCTUnwrap(books.first { $0.id == "pilot56_book_l5_cat_event02_v2" })
        XCTAssertTrue(revised.pages[3].text.contains("Deniz sarı yaprakları bir yana"))
        XCTAssertEqual(revised.pages[3].sourceID, "p56_wave1_pilot56_book_l5_cat_event02_v2_p04")

        var altered = try XCTUnwrap(JSONSerialization.jsonObject(with: broom) as? [String: Any])
        altered["replacementText"] = "Yapraklar bir anda ayrıldı."
        let alteredBytes = try JSONSerialization.data(withJSONObject: altered)
        XCTAssertThrowsError(try P56L5CandidateLoader.load(batch: batch, broom: alteredBytes, baseBooks: base)) {
            XCTAssertEqual($0 as? P56L5CandidateLoader.Failure, .pageBinding(revised.baseID, 4))
        }
    }
}
