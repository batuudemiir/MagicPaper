import Foundation

/// Replays the reviewed L5 annotations against the exact authored book bytes.
enum P56RegroupingReview {
    struct PageAnnotation {
        let pageNumber: Int
        let events: [P56Regrouping.Event]
    }

    enum Failure: Error, Equatable {
        case sourceDigest
        case bookIdentity
        case pageOrder
        case transition(page: Int, reason: P56Regrouping.InvalidTransition)
        case missingResolution
        case missingRevisedEvidence
    }

    private struct Book: Decodable {
        struct Context: Decodable { let structure: String }
        struct Page: Decodable { let pageNumber: Int }
        let id: String
        let context: Context
        let pages: [Page]
    }

    static func validate(bookData: Data, expectedBookID: String, reviewedSHA256: String,
                         annotations: [PageAnnotation]) throws {
        guard P56Digest.sha256(bookData) == reviewedSHA256 else { throw Failure.sourceDigest }
        let book = try JSONDecoder().decode(Book.self, from: bookData)
        guard book.id == expectedBookID, book.context.structure == "L5" else {
            throw Failure.bookIdentity
        }
        try validate(pageNumbers: book.pages.map(\.pageNumber), annotations: annotations)
    }

    static func validate(candidate: P56L5CandidateLoader.Book, inherited: [PageAnnotation]) throws {
        let revisedPages = Set(candidate.reviewedChanges.map(\.pageNumber))
        guard revisedPages == candidate.changedPageNumbers else { throw Failure.missingRevisedEvidence }
        let annotations = (inherited.filter { !revisedPages.contains($0.pageNumber) } + candidate.reviewedChanges)
            .sorted { $0.pageNumber < $1.pageNumber }
        try validate(pageNumbers: candidate.pages.map(\.pageNumber), annotations: annotations)
    }

    private static func validate(pageNumbers: [Int], annotations: [PageAnnotation]) throws {
        let numbers = Array(1...8)
        guard pageNumbers == numbers, annotations.map(\.pageNumber) == numbers else {
            throw Failure.pageOrder
        }
        var state = P56Regrouping()
        for page in annotations {
            for event in page.events {
                do {
                    try state.apply(event)
                } catch let reason as P56Regrouping.InvalidTransition {
                    throw Failure.transition(page: page.pageNumber, reason: reason)
                }
            }
        }
        guard state.childComparedClassifications else { throw Failure.missingResolution }
    }
}
