import Foundation

/// Internal text candidate. Historical books retain the v4 composition path;
/// Wave 1 books carry their own source identities and still need release review.
struct P56Wave1Candidate {
    struct Story {
        let id: String
        let title: String
        let mode: P56Mode
        let companionID: String
        let pages: [String]
        let sourceIDs: [String]
    }

    enum Failure: Error, Equatable {
        case payloadDigest
        case coverage
        case pageSource(book: String, page: Int)
        case unsupportedRequest
        case unavailable
    }

    private struct Page: Decodable {
        let number: Int
        let text: String
        let sourceID: String
        let sha256UTF8: String
        let topics: [String]
        let emotion: EmotionalState
    }

    private struct Book: Decodable {
        let id: String
        let title: String
        let titleTopics: [String]
        let mode: P56Mode
        let companionID: String
        let structure: String
        let mechanism: String
        let pages: [Page]
    }

    private struct Payload: Decodable {
        let version: String
        let books: [Book]
    }

    private struct Cell: Hashable {
        let mode: P56Mode
        let companion: String
    }

    private let base: P56Package
    private let added: [Book]

    init(base: P56Package, payload: Data, expectedSHA256: String) throws {
        guard P56Digest.sha256(payload) == expectedSHA256 else { throw Failure.payloadDigest }
        let decoded = try JSONDecoder().decode(Payload.self, from: payload)
        let additions = decoded.books
        let ids = base.books.map(\.id) + additions.map(\.id)
        let existing = Dictionary(grouping: base.books) { Cell(mode: $0.mode, companion: $0.companionID) }
        let new = Dictionary(grouping: additions) { Cell(mode: $0.mode, companion: $0.companionID) }
        guard base.sourceReference.packageVersion == "five-friends-56-runtime-v4",
              decoded.version == "p56-wave1-text-candidate-v1", ids.count == 180, Set(ids).count == ids.count,
              existing.count == 15, Set(new.keys) == Set(existing.keys),
              existing.values.allSatisfy({ $0.count == 6 }),
              new.values.allSatisfy({ $0.count == 6 && Set($0.map(\.structure)).count == 2 }),
              Set(additions.map(\.mechanism)).count == 9 else { throw Failure.coverage }

        var sources = Set(base.books.flatMap { $0.pages.map(\.parentSourceID) })
        for book in additions {
            guard book.pages.map(\.number) == Array(1...8) else { throw Failure.coverage }
            for page in book.pages {
                guard !page.sourceID.isEmpty, sources.insert(page.sourceID).inserted,
                      !page.text.isEmpty, P56Digest.sha256(Data(page.text.utf8)) == page.sha256UTF8 else {
                    throw Failure.pageSource(book: book.id, page: page.number)
                }
            }
        }
        let vocabulary: Set<String> = ["darkness", "alone", "fear", "weather", "heights"]
        guard additions.allSatisfy({ book in
            Set(book.titleTopics + book.pages.flatMap(\.topics)).isSubset(of: vocabulary)
                && book.pages.allSatisfy { $0.emotion.intensity <= 2 }
        }) else { throw Failure.coverage }
        self.base = base
        self.added = additions
    }

    func compose(_ request: P56Request) throws -> Story {
        guard (5...6).contains(request.age), !request.childID.isEmpty, request.contexts.isEmpty else {
            throw Failure.unsupportedRequest
        }
        if let safety = request.contentSafety {
            guard base.safetyReview?.understands(safety) == true else { throw Failure.unsupportedRequest }
        }
        let old = P56Support.candidates(for: request, package: base)
        let new = added.filter {
            (request.mode == nil || $0.mode == request.mode) &&
                (request.companionID == nil || $0.companionID == request.companionID) &&
                (request.forcedStructure == nil || $0.structure == request.forcedStructure)
        }.filter { book in
            guard let safety = request.contentSafety else { return true }
            let topics = book.titleTopics + book.pages.flatMap(\.topics)
            return safety.admits(topics: topics.map { SafetyTopic($0) })
                && (safety.level != .calm || !book.pages.contains { ContentSafety.tenseEmotions.contains($0.emotion) })
        }
        let ids = Set(old.map(\.id) + new.map(\.id))
        guard !ids.isEmpty else { throw Failure.unavailable }
        let unread = ids.subtracting(request.recentBookIDs)
        let glanced = ids.intersection(request.glancedBookIDs).subtracting(unread)
        let pool: [String]
        if !unread.isEmpty {
            pool = unread.sorted()
        } else if !glanced.isEmpty {
            pool = glanced.sorted()
        } else if let oldest = request.recentBookIDs.last(where: ids.contains) {
            pool = [oldest]
        } else {
            throw Failure.unavailable
        }
        let companionByBook = Dictionary(uniqueKeysWithValues:
            old.map { ($0.id, $0.companionID) } + new.map { ($0.id, $0.companionID) })
        let weights = request.companionID == nil ? request.companionWeights : [:]
        let units = pool.map { min(3, max(1, companionByBook[$0].flatMap { weights[$0] } ?? 2)) }
        let mixed = P56Selection.mix(request.seed)
        var id = pool[Int(mixed % UInt64(pool.count))]
        if Set(units).count > 1 {
            var ticket = Int(mixed % UInt64(units.reduce(0, +)))
            for (bookID, unit) in zip(pool, units) {
                if ticket < unit {
                    id = bookID
                    break
                }
                ticket -= unit
            }
        }
        if let book = old.first(where: { $0.id == id }) {
            let story = try P56StoryComposer(package: base).composeFixture(book: book, request: request)
            return Story(id: id, title: story.title, mode: book.mode, companionID: book.companionID, pages: story.pages.map(\.text),
                         sourceIDs: story.pages.map(\.provenance.parentSourceID))
        }
        guard let book = new.first(where: { $0.id == id }) else { throw Failure.unavailable }
        let band = AgeBandResolver.mvp
        let pages = try book.pages.map { page in
            let text = try P56Personalization.render(
                P56Personalization.template(fromSyntheticText: page.text), name: request.name)
            if page.number == 8 { try P56StoryComposer.validateEnding(text, mode: book.mode) }
            let words = TextMetrics.wordCount(text)
            guard (band.pageBudget.lower...band.pageBudget.upper).contains(words),
                  TextMetrics.longestSentenceWordCount(text) <= band.maxSentenceWords else {
                throw P56Error.ageBudget(page: page.number)
            }
            return text
        }
        return Story(id: id, title: try P56Personalization.render(
            P56Personalization.template(fromSyntheticText: book.title), name: request.name),
            mode: book.mode, companionID: book.companionID, pages: pages, sourceIDs: book.pages.map(\.sourceID))
    }
}
