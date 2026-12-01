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

    private struct Evidence: Decodable {
        struct Action: Decodable {
            enum Kind: String, Decodable {
                case childSorts, childObservesGroups, itemRemoved, itemReturned, contextOnly
                case childComparesClassifications
            }

            let kind: Kind
            let collection: String
            let criterion: String?
            let item: String?
            let quote: String

            func extract(from text: String) -> [P56Regrouping.Event]? {
                guard !collection.isEmpty, !quote.isEmpty, text.contains(quote) else { return nil }
                switch kind {
                case .childSorts:
                    return criterion.map { [.childSorts(collection: collection, by: $0)] }
                case .childObservesGroups:
                    return criterion.map { [.childObservesGroups(collection: collection, by: $0)] }
                case .itemRemoved:
                    return item.map { [.itemRemoved(collection: collection, item: $0)] }
                case .itemReturned:
                    return item.map { [.itemReturned(collection: collection, item: $0, toOriginalGroup: true)] }
                case .childComparesClassifications:
                    return [.childComparesClassifications(collection: collection)]
                case .contextOnly:
                    return []
                }
            }
        }

        let sourceID: String
        let pageNumber: Int
        let events: [Action]

        func annotation(for page: Page, bookID: String) throws -> P56RegroupingReview.PageAnnotation {
            guard pageNumber == page.pageNumber, sourceID == page.sourceID, !events.isEmpty else {
                throw Failure.causalEvidence(bookID, page.pageNumber)
            }
            let actions = try events.flatMap { action in
                guard let result = action.extract(from: page.text) else {
                    throw Failure.causalEvidence(bookID, page.pageNumber)
                }
                return result
            }
            return .init(pageNumber: page.pageNumber, events: actions)
        }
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
        let causalEvidence: Evidence
    }

    private struct Revision: Decodable {
        let baseBookID: String
        let baseBookSHA256: String
        let candidateBookID: String
        let pages: [Change]
    }

    private struct Batch: Decodable { let books: [Revision] }

    private struct Broom: Decodable {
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
                     pages: [Change(pageNumber: pageNumber, replacementText: replacementText, pageSource: pageSource,
                                    causalEvidence: causalEvidence)])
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
            let reviewedChanges = try revision.pages.map { change in
                try change.causalEvidence.annotation(for: pages[change.pageNumber - 1], bookID: id)
            }
            return Book(id: revision.candidateBookID, baseID: id, pages: pages,
                        changedPageNumbers: Set(numbers), reviewedChanges: reviewedChanges)
        }
    }
}
