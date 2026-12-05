import Foundation
import XCTest
@testable import StoryEngine

final class P56RainReviewTests: XCTestCase {
    func testAllNineU4BooksAndTheOriginalContinuityFailure() throws {
        struct Record: Decodable {
            let baseBookID: String
            let baseBookSHA256: String
            let evidence: [P56RainReview.Evidence]
        }
        struct Reviews: Decodable { let books: [Record] }
        struct Book: Decodable {
            struct Page: Decodable { let text: String }
            let pages: [Page]
        }
        struct Revision: Decodable {
            let baseBookID: String
            let pageNumber: Int
            let replacementText: String
        }

        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().deletingLastPathComponent()
        let pilots = root.appendingPathComponent("Content/Pilots")
        let source = pilots.appendingPathComponent("five-friends-56-wave1-v1/books")
        let revisions = pilots.appendingPathComponent("five-friends-56-wave1-revisions")
        let decoder = JSONDecoder()
        let reviews = try decoder.decode(Reviews.self, from: Data(contentsOf: revisions.appendingPathComponent("u4-rain-review.json")))
        let revision = try decoder.decode(Revision.self, from: Data(contentsOf: revisions.appendingPathComponent("kestane-ve-son-damla.json")))
        XCTAssertEqual(Set(reviews.books.map(\.baseBookID)).count, 9)
        for review in reviews.books {
            let raw = try Data(contentsOf: source.appendingPathComponent("\(review.baseBookID).json"))
            XCTAssertEqual(P56Digest.sha256(raw), review.baseBookSHA256)
            var pages = try decoder.decode(Book.self, from: raw).pages.map(\.text)
            if review.baseBookID == revision.baseBookID {
                let original = pages[6]
                let originalEvidence = review.evidence.map { entry in
                    entry.pageNumber == 7 ? P56RainReview.Evidence(pageNumber: 7,
                        sourceSHA256UTF8: P56Digest.sha256(Data(original.utf8)),
                        quote: "Deniz son damlanın düşmesini bekledi.", events: [.waitingForDrop]) : entry
                }
                XCTAssertThrowsError(try P56RainReview.validate(pages: pages, evidence: originalEvidence)) {
                    XCTAssertEqual($0 as? P56RainReview.Failure, .transition(7, .waitingForDrop))
                }
                XCTAssertEqual(revision.pageNumber, 7)
                pages[6] = revision.replacementText
            }
            try P56RainReview.validate(pages: pages, evidence: review.evidence)

            pages[5].append(" ")
            XCTAssertThrowsError(try P56RainReview.validate(pages: pages, evidence: review.evidence)) {
                XCTAssertEqual($0 as? P56RainReview.Failure, .source(6))
            }
        }
    }
}
