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
