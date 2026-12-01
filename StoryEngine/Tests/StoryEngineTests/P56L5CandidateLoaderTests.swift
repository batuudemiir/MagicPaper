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

        let events: [[P56Regrouping.Event]] = [
            [.introduce(collection: "leaves")],
            [.childSorts(collection: "leaves", by: "color")],
            [.groupsMixed(collection: "leaves")],
            [.childObservesGroups(collection: "leaves", by: "color")],
            [],
            [.childSorts(collection: "leaves", by: "edge"), .childComparesClassifications(collection: "leaves")],
            [], []
        ]
        let inherited = events.enumerated().map {
            P56RegroupingReview.PageAnnotation(pageNumber: $0.offset + 1, events: $0.element)
        }
        try P56RegroupingReview.validate(candidate: revised, inherited: inherited)
        for book in books {
            XCTAssertEqual(Set(book.reviewedChanges.map(\.pageNumber)), book.changedPageNumbers)
        }
        XCTAssertEqual(books.flatMap(\.reviewedChanges).count, 19)

        let removals: [String: [String]] = [
            "pilot56_book_l5_hedgehog_v1": ["first-cone", "second-cone"],
            "pilot56_book_l5_hedgehog_event02_v1": ["leaves-on-spines"],
            "pilot56_book_l5_owl_event02_v1": ["owl-leaf"],
            "pilot56_book_l5_owl_event03_v1": ["owl-branch"]
        ]
        for book in books where book.id != revised.id {
            // Only unchanged pages supply inherited annotations.
            let byColor = book.baseID.contains("event02")
            let byLength = book.baseID.contains("event03")
            let pile = byColor ? "leaves" : (byLength ? "branches" : "stones-and-cones")
            let first = byColor ? "color" : (byLength ? "length" : "size")
            let second = byColor ? "edge" : (byLength ? "shape" : "texture")
            let unchanged: [[P56Regrouping.Event]] = [
                [.introduce(collection: pile)],
                [.childSorts(collection: pile, by: first)],
                removals[book.baseID, default: []].map { .itemRemoved(collection: pile, item: $0) },
                [.childObservesGroups(collection: pile, by: first)],
                [],
                [.childSorts(collection: pile, by: second), .childObservesGroups(collection: pile, by: second)],
                [], []
            ]
            let inherited = unchanged.enumerated().filter {
                !book.changedPageNumbers.contains($0.offset + 1)
            }.map { P56RegroupingReview.PageAnnotation(pageNumber: $0.offset + 1, events: $0.element) }
            try P56RegroupingReview.validate(candidate: book, inherited: inherited)
        }

        var wrongEvidence = try XCTUnwrap(JSONSerialization.jsonObject(with: broom) as? [String: Any])
        var evidence = try XCTUnwrap(wrongEvidence["causalEvidence"] as? [String: Any])
        evidence["sourceID"] = "unrelated-page"
        wrongEvidence["causalEvidence"] = evidence
        let wrongEvidenceBytes = try JSONSerialization.data(withJSONObject: wrongEvidence)
        XCTAssertThrowsError(try P56L5CandidateLoader.load(batch: batch, broom: wrongEvidenceBytes, baseBooks: base)) {
            XCTAssertEqual($0 as? P56L5CandidateLoader.Failure, .causalEvidence(revised.baseID, 4))
        }

        var altered = try XCTUnwrap(JSONSerialization.jsonObject(with: broom) as? [String: Any])
        altered["replacementText"] = "Yapraklar bir anda ayrıldı."
        let alteredBytes = try JSONSerialization.data(withJSONObject: altered)
        XCTAssertThrowsError(try P56L5CandidateLoader.load(batch: batch, broom: alteredBytes, baseBooks: base)) {
            XCTAssertEqual($0 as? P56L5CandidateLoader.Failure, .pageBinding(revised.baseID, 4))
        }
    }
}
