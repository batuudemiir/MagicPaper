import Foundation
import XCTest
@testable import StoryEngine

final class P56RegroupingTests: XCTestCase {
    func testMixedLeavesCannotBeObservedAsThePreviousColorGroups() throws {
        // Simit's Broom: sorting by color on p2, mixing on p3, and
        // looking at the color groups on p4 without a new sorting action.
        var state = P56Regrouping()
        try state.apply(.introduce(collection: "leaves"))
        try state.apply(.childSorts(collection: "leaves", by: "color"))
        try state.apply(.groupsMixed(collection: "leaves"))

        XCTAssertThrowsError(try state.apply(.childObservesGroups(collection: "leaves", by: "color"))) { error in
            XCTAssertEqual(error as? P56Regrouping.InvalidTransition, .inactiveClassification)
        }

        try state.apply(.childSorts(collection: "leaves", by: "color"))
        try state.apply(.childObservesGroups(collection: "leaves", by: "color"))
        try state.apply(.childSorts(collection: "leaves", by: "edge"))
        try state.apply(.childObservesGroups(collection: "leaves", by: "edge"))
        try state.apply(.childComparesClassifications(collection: "leaves"))
        XCTAssertTrue(state.childComparedClassifications)
    }

    func testReviewedSimitRevisionRestoresTheGroupsOnPageFour() throws {
        struct Revision: Decodable {
            let baseBookID: String
            let baseBookSHA256: String
            let candidateBookID: String
            let pageNumber: Int
            let replacementText: String
            let pageSource: Source

            struct Source: Decodable {
                let sha256UTF8: String
            }
        }

        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().deletingLastPathComponent()
        let pilots = root.appendingPathComponent("Content/Pilots")
        let revision = try JSONDecoder().decode(Revision.self, from: Data(contentsOf: pilots
            .appendingPathComponent("five-friends-56-wave1-revisions/simitin-supurgesi.json")))
        let base = try Data(contentsOf: pilots
            .appendingPathComponent("five-friends-56-wave1-v1/books/\(revision.baseBookID).json"))
        XCTAssertEqual(P56Digest.sha256(Data(revision.replacementText.utf8)), revision.pageSource.sha256UTF8)

        let observations: [[P56Regrouping.Event]] = [
            [.introduce(collection: "leaves")],
            [.childSorts(collection: "leaves", by: "color")],
            [.groupsMixed(collection: "leaves")],
            [.childObservesGroups(collection: "leaves", by: "color")],
            [],
            [.childSorts(collection: "leaves", by: "edge"), .childComparesClassifications(collection: "leaves")],
            [], []
        ]
        var annotations = observations.enumerated().map {
            P56RegroupingReview.PageAnnotation(pageNumber: $0.offset + 1, events: $0.element)
        }
        XCTAssertThrowsError(try P56RegroupingReview.validate(bookData: base, expectedBookID: revision.baseBookID,
            reviewedSHA256: revision.baseBookSHA256, annotations: annotations)) { error in
            XCTAssertEqual(error as? P56RegroupingReview.Failure, .transition(page: 4, reason: .inactiveClassification))
        }

        var candidate = try XCTUnwrap(JSONSerialization.jsonObject(with: base) as? [String: Any])
        var pages = try XCTUnwrap(candidate["pages"] as? [[String: Any]])
        XCTAssertEqual(revision.pageNumber, 4)
        pages[3]["text"] = revision.replacementText
        candidate["pages"] = pages
        candidate["id"] = revision.candidateBookID
        let bytes = try JSONSerialization.data(withJSONObject: candidate, options: [.sortedKeys])
        annotations[3] = .init(pageNumber: 4,
            events: [.childSorts(collection: "leaves", by: "color")] + annotations[3].events)
        try P56RegroupingReview.validate(bookData: bytes, expectedBookID: revision.candidateBookID,
            reviewedSHA256: P56Digest.sha256(bytes), annotations: annotations)
    }

    func testRemainingEightCandidatesRestoreCollectionContinuity() throws {
        struct Candidate: Decodable {
            struct Page: Decodable {
                struct Source: Decodable {
                    struct Previous: Decodable { let id: String; let sha256UTF8: String }
                    let sha256UTF8: String
                    let supersedes: Previous
                }
                let pageNumber: Int
                let replacementText: String
                let pageSource: Source
            }
            let baseBookID: String
            let baseBookSHA256: String
            let pages: [Page]
        }
        struct Revisions: Decodable { let books: [Candidate] }

        // Reviewed page 3 removals. Simit's drawn line and the hedgehog's
        // attempt to jump a branch leave both groups in place.
        let removedItems: [String: [String]] = [
            "pilot56_book_l5_hedgehog_v1": ["first-cone", "second-cone"],
            "pilot56_book_l5_hedgehog_event02_v1": ["leaves-on-spines"],
            "pilot56_book_l5_owl_event02_v1": ["owl-leaf"],
            "pilot56_book_l5_owl_event03_v1": ["owl-branch"],
            "pilot56_book_l5_cat_event03_v1": ["curved-branch"]
        ]
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().deletingLastPathComponent()
        let pilots = root.appendingPathComponent("Content/Pilots")
        let revisions = try JSONDecoder().decode(Revisions.self, from: Data(contentsOf: pilots
            .appendingPathComponent("five-friends-56-wave1-revisions/l5-continuity.json")))
        XCTAssertEqual(Set(revisions.books.map(\.baseBookID)).count, 8)
        for candidate in revisions.books {
            let id = candidate.baseBookID
            let bytes = try Data(contentsOf: pilots.appendingPathComponent("five-friends-56-wave1-v1/books/\(id).json"))
            XCTAssertEqual(P56Digest.sha256(bytes), candidate.baseBookSHA256, id)
            let book = try XCTUnwrap(JSONSerialization.jsonObject(with: bytes) as? [String: Any])
            let pages = try XCTUnwrap(book["pages"] as? [[String: Any]])
            XCTAssertEqual(pages.compactMap { $0["pageNumber"] as? Int }, Array(1...8), id)
            for change in candidate.pages {
                let previous = try XCTUnwrap(pages.first { $0["pageNumber"] as? Int == change.pageNumber })
                XCTAssertEqual(previous["sourceID"] as? String, change.pageSource.supersedes.id, id)
                XCTAssertEqual(previous["sourceSHA256UTF8"] as? String, change.pageSource.supersedes.sha256UTF8, id)
                XCTAssertEqual(P56Digest.sha256(Data(change.replacementText.utf8)), change.pageSource.sha256UTF8, id)
            }

            let first = id.contains("event02") ? "color" : "size"
            let second = id.contains("event02") ? "edge" : (id.contains("event03") ? "shape" : "texture")
            let collection = "original-pile"
            var state = P56Regrouping()
            try state.apply(.introduce(collection: collection))
            try state.apply(.childSorts(collection: collection, by: first))
            let removed = removedItems[id, default: []]
            for item in removed {
                try state.apply(.itemRemoved(collection: collection, item: item))
            }
            if !removed.isEmpty {
                XCTAssertTrue(candidate.pages.contains { $0.pageNumber == 4 }, id)
                XCTAssertThrowsError(try state.apply(.childObservesGroups(collection: collection, by: first)), id)
            }
            for item in removed {
                try state.apply(.itemReturned(collection: collection, item: item, toOriginalGroup: true))
            }
            try state.apply(.childObservesGroups(collection: collection, by: first))
            try state.apply(.childSorts(collection: collection, by: second))
            try state.apply(.childObservesGroups(collection: collection, by: second))
        }
    }

    func testOwlMustReturnTheLeafBeforeTheWholeCollectionIsRegrouped() throws {
        var state = P56Regrouping()
        try state.apply(.introduce(collection: "leaves"))
        try state.apply(.childSorts(collection: "leaves", by: "color"))
        try state.apply(.itemRemoved(collection: "leaves", item: "owl-leaf"))

        XCTAssertThrowsError(try state.apply(.childObservesGroups(collection: "leaves", by: "color"))) { error in
            XCTAssertEqual(error as? P56Regrouping.InvalidTransition, .incompleteCollection)
        }
        XCTAssertThrowsError(try state.apply(.childSorts(collection: "leaves", by: "edge")))

        try state.apply(.itemReturned(collection: "leaves", item: "owl-leaf", toOriginalGroup: true))
        try state.apply(.childObservesGroups(collection: "leaves", by: "color"))
        try state.apply(.childSorts(collection: "leaves", by: "edge"))
        try state.apply(.childComparesClassifications(collection: "leaves"))
        XCTAssertTrue(state.childComparedClassifications)
    }

    func testReturningToThePileDoesNotRestoreAGroup() throws {
        var state = P56Regrouping()
        try state.apply(.introduce(collection: "cones"))
        try state.apply(.childSorts(collection: "cones", by: "size"))
        try state.apply(.itemRemoved(collection: "cones", item: "small-cone"))
        try state.apply(.itemReturned(collection: "cones", item: "small-cone", toOriginalGroup: false))

        XCTAssertThrowsError(try state.apply(.childObservesGroups(collection: "cones", by: "size"))) { error in
            XCTAssertEqual(error as? P56Regrouping.InvalidTransition, .inactiveClassification)
        }
    }

    func testSortingTheSameWayTwiceDoesNotEstablishAnotherClassification() throws {
        var state = P56Regrouping()
        try state.apply(.introduce(collection: "leaves"))
        try state.apply(.childSorts(collection: "leaves", by: "color"))
        try state.apply(.groupsMixed(collection: "leaves"))
        try state.apply(.childSorts(collection: "leaves", by: "color"))

        XCTAssertThrowsError(try state.apply(.childComparesClassifications(collection: "leaves"))) { error in
            XCTAssertEqual(error as? P56Regrouping.InvalidTransition, .noSecondClassification)
        }
        XCTAssertFalse(state.childComparedClassifications)
    }

    func testAnotherCollectionCannotSupplyASecondClassification() throws {
        var state = P56Regrouping()
        try state.apply(.introduce(collection: "leaves"))
        try state.apply(.childSorts(collection: "leaves", by: "color"))

        XCTAssertThrowsError(try state.apply(.childSorts(collection: "stones", by: "size"))) { error in
            XCTAssertEqual(error as? P56Regrouping.InvalidTransition, .unexpectedCollection)
        }
        XCTAssertThrowsError(try state.apply(.childComparesClassifications(collection: "leaves")))
    }
}
