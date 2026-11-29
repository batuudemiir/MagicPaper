import Foundation

/// Materializes the editorial L5 inputs before a runtime package is built.
enum P56L5CandidateLoader {
    struct Book {
        let id: String
        let baseID: String
        let pages: [Page]
        let changedPageNumbers: Set<Int>
        let reviewedChanges: [P56RegroupingReview.PageAnnotation]
    }

    struct Page: Decodable {
        let pageNumber: Int
        let text: String
        let sourceID: String
        let sourceSHA256UTF8: String
    }

    enum Failure: Error, Equatable {
        case coverage
        case baseDigest(String)
        case bookIdentity(String)
        case pageBinding(String, Int)
        case causalEvidence(String, Int)
    }

    private struct SourceBook: Decodable {
        struct Context: Decodable { let structure: String }
        let id: String
        let context: Context
        let pages: [Page]
    }

    private struct Change: Decodable {
        struct Source: Decodable {
            struct Previous: Decodable { let id: String; let sha256UTF8: String }
            let id: String
            let sha256UTF8: String
            let supersedes: Previous
        }
        let pageNumber: Int
        let replacementText: String
        let pageSource: Source
    }

    private struct Revision: Decodable {
        let baseBookID: String
        let baseBookSHA256: String
        let candidateBookID: String
        let pages: [Change]
    }

    private struct Batch: Decodable { let books: [Revision] }

    private struct Broom: Decodable {
        struct Evidence: Decodable {
            struct Action: Decodable {
                enum Kind: String, Decodable { case childSorts, childObservesGroups }
                let kind: Kind
                let collection: String
                let criterion: String
                let quote: String

                var event: P56Regrouping.Event {
                    switch kind {
                    case .childSorts: .childSorts(collection: collection, by: criterion)
                    case .childObservesGroups: .childObservesGroups(collection: collection, by: criterion)
                    }
                }
            }

            let sourceID: String
            let pageNumber: Int
            let actorID: String
            let events: [Action]
        }

        let baseBookID: String
        let baseBookSHA256: String
        let candidateBookID: String
        let pageNumber: Int
        let replacementText: String
        let pageSource: Change.Source
        let causalEvidence: Evidence

        var revision: Revision {
            Revision(baseBookID: baseBookID, baseBookSHA256: baseBookSHA256,
                     candidateBookID: candidateBookID,
                     pages: [Change(pageNumber: pageNumber, replacementText: replacementText, pageSource: pageSource)])
        }
    }

    static func load(batch: Data, broom: Data, baseBooks: [String: Data]) throws -> [Book] {
        let decoder = JSONDecoder()
        let broom = try decoder.decode(Broom.self, from: broom)
        let revisions = try decoder.decode(Batch.self, from: batch).books + [broom.revision]
        guard revisions.count == 9, baseBooks.count == 9, Set(revisions.map(\.baseBookID)) == Set(baseBooks.keys),
              Set(revisions.map(\.candidateBookID)).count == 9 else { throw Failure.coverage }

        return try revisions.map { revision in
            let id = revision.baseBookID
            guard let bytes = baseBooks[id], P56Digest.sha256(bytes) == revision.baseBookSHA256 else {
                throw Failure.baseDigest(id)
            }
            let base = try decoder.decode(SourceBook.self, from: bytes)
            guard base.id == id, base.context.structure == "L5",
                  !revision.candidateBookID.isEmpty, !baseBooks.keys.contains(revision.candidateBookID) else {
                throw Failure.bookIdentity(id)
            }
            let numbers = revision.pages.map(\.pageNumber)
            guard base.pages.map(\.pageNumber) == Array(1...8),
                  !numbers.isEmpty, Set(numbers).count == numbers.count,
                  numbers.allSatisfy((1...8).contains) else { throw Failure.bookIdentity(id) }

            var pages = base.pages
            for change in revision.pages {
                let current = pages[change.pageNumber - 1]
                let source = change.pageSource
                guard current.sourceID == source.supersedes.id,
                      current.sourceSHA256UTF8 == source.supersedes.sha256UTF8,
                      P56Digest.sha256(Data(current.text.utf8)) == current.sourceSHA256UTF8,
                      !source.id.isEmpty, source.id != current.sourceID, !change.replacementText.isEmpty,
                      P56Digest.sha256(Data(change.replacementText.utf8)) == source.sha256UTF8 else {
                    throw Failure.pageBinding(id, change.pageNumber)
                }
                pages[change.pageNumber - 1] = Page(pageNumber: change.pageNumber, text: change.replacementText,
                                                    sourceID: source.id, sourceSHA256UTF8: source.sha256UTF8)
            }
            var reviewedChanges: [P56RegroupingReview.PageAnnotation] = []
            if id == broom.baseBookID {
                let page = pages[broom.pageNumber - 1]
                let evidence = broom.causalEvidence
                guard evidence.pageNumber == page.pageNumber, evidence.sourceID == page.sourceID,
                      evidence.actorID == "child", !evidence.events.isEmpty,
                      evidence.events.allSatisfy({ !$0.quote.isEmpty && page.text.contains($0.quote) }) else {
                    throw Failure.causalEvidence(id, page.pageNumber)
                }
                reviewedChanges.append(.init(pageNumber: page.pageNumber, events: evidence.events.map(\.event)))
            }
            return Book(id: revision.candidateBookID, baseID: id, pages: pages,
                        changedPageNumbers: Set(numbers), reviewedChanges: reviewedChanges)
        }
    }
}
