import Foundation

/// Internal text candidate. Historical books retain the v4 composition path;
/// Wave 1 books carry their own source identities and still need release review.
public struct P56Wave1Candidate: Sendable {
    public static let packageVersion = "p56-wave1-text-candidate-v1"
    public static let behaviorID = "offline-p56-wave1-candidate-v1"

    public struct Story: Sendable {
        public let id: String
        public let title: String
        public let mode: P56Mode
        public let companionID: String
        public let structureID: String
        public let pages: [String]
        public let provenance: [P56PageProvenance]
        public let sourceReference: P56SourceReference
        public let historicalStory: P56ComposedStory?
        public var sourceIDs: [String] { provenance.map(\.parentSourceID) }
    }

    enum Failure: Error, Equatable {
        case payloadDigest
        case coverage
        case pageSource(book: String, page: Int)
        case pathTransition(book: String)
        case experimentTransition(book: String)
        case unsupportedRequest
        case unavailable
    }

    private struct Page: Decodable, Sendable {
        struct ChildProof: Decodable, Sendable {
            let sourceID: String
            let quote: String
        }

        let number: Int
        let text: String
        let sourceID: String
        let sha256UTF8: String
        let topics: [String]
        let emotion: EmotionalState
        struct PathEvidence: Decodable, Sendable {
            enum Event: String, Decodable, Sendable { case pathBuilt, crossed }
            let event: Event
            let sourceID: String
            let quote: String
        }

        struct ExperimentEvidence: Decodable, Sendable {
            enum Event: String, Decodable, Sendable { case predicted, observed, compared }
            enum Outcome: String, Decodable, Sendable { case floated, sank }
            let event: Event
            let sourceID: String
            let quote: String
            let item: String?
            let outcome: Outcome?
        }

        let l4Evidence: ExperimentEvidence?
        let a4Evidence: PathEvidence?
        let move: String
        let childProof: ChildProof?
    }

    private struct Book: Decodable, Sendable {
        let id: String
        let title: String
        let titleTopics: [String]
        let mode: P56Mode
        let companionID: String
        let structure: String
        let mechanism: String
        let pages: [Page]
    }

    private struct Structure: Decodable {
        let id: String
        let mode: P56Mode
        let mechanism: String
        let companions: Set<String>
        let moves: [String]
    }

    private struct Payload: Decodable {
        let version: String
        let structures: [Structure]
        let books: [Book]
    }

    private struct Cell: Hashable {
        let mode: P56Mode
        let companion: String
    }

    private struct Plot: Sendable {
        let mode: P56Mode
        let structure: String
    }

    private let plotsByBookID: [String: Plot]
    private let base: P56Package
    private let added: [Book]
    private let sourceReference: P56SourceReference

    public init(base: P56Package, payload: Data, expectedSHA256: String) throws {
        guard P56Digest.sha256(payload) == expectedSHA256 else { throw Failure.payloadDigest }
        let decoded = try JSONDecoder().decode(Payload.self, from: payload)
        let additions = decoded.books
        let ids = base.books.map(\.id) + additions.map(\.id)
        let existing = Dictionary(grouping: base.books) { Cell(mode: $0.mode, companion: $0.companionID) }
        let new = Dictionary(grouping: additions) { Cell(mode: $0.mode, companion: $0.companionID) }
        // v5 is the v4 books under the release name (P56PinnedSource.contentBase).
        guard P56PinnedSource.contentBase(of: base.sourceReference).packageVersion == "five-friends-56-runtime-v4",
              decoded.version == Self.packageVersion, ids.count == 180, Set(ids).count == ids.count,
              existing.count == 15, Set(new.keys) == Set(existing.keys),
              existing.values.allSatisfy({ $0.count == 6 }),
              new.values.allSatisfy({ $0.count == 6 && Set($0.map(\.structure)).count == 2 }),
              Set(additions.map(\.mechanism)).count == 9 else { throw Failure.coverage }

        guard decoded.structures.count == 9, Set(decoded.structures.map(\.id)).count == 9,
              Set(decoded.structures.map(\.mechanism)) == Set(additions.map(\.mechanism)),
              decoded.structures.allSatisfy({ $0.moves.count == 8 && $0.moves.allSatisfy { !$0.isEmpty } }) else {
            throw Failure.coverage
        }
        let structures = Dictionary(uniqueKeysWithValues: decoded.structures.map { ($0.id, $0) })
        var sources = Set(base.books.flatMap { $0.pages.map(\.parentSourceID) })
        for book in additions {
            guard let structure = structures[book.structure], structure.mode == book.mode,
                  structure.mechanism == book.mechanism, structure.companions.contains(book.companionID),
                  book.pages.map(\.number) == Array(1...8), book.pages.map(\.move) == structure.moves else {
                throw Failure.coverage
            }
            let pathPages = book.pages.filter { $0.a4Evidence != nil }
            if book.structure == "A4" {
                guard pathPages.map(\.number) == [6, 7],
                      pathPages.compactMap({ $0.a4Evidence?.event }) == [.pathBuilt, .crossed] else {
                    throw Failure.pathTransition(book: book.id)
                }
            } else if !pathPages.isEmpty {
                throw Failure.pathTransition(book: book.id)
            }
            let experimentPages = book.pages.filter { $0.l4Evidence != nil }
            if book.structure == "L4" {
                let evidence = experimentPages.compactMap(\.l4Evidence)
                let observations = evidence.filter { $0.event == .observed }
                let items = observations.compactMap(\.item)
                guard experimentPages.map(\.number) == [2, 4, 5, 6],
                      evidence.map(\.event) == [.predicted, .observed, .observed, .compared],
                      Set(items).count == 2, items.allSatisfy({ !$0.isEmpty }),
                      observations.allSatisfy({ $0.outcome != nil }) else {
                    throw Failure.experimentTransition(book: book.id)
                }
            } else if !experimentPages.isEmpty {
                throw Failure.experimentTransition(book: book.id)
            }
            let childPages: Set<Int> = book.structure == "L4" ? [2, 6] : [4, 6]
            guard Set(book.pages.filter { $0.childProof != nil }.map(\.number)) == childPages else {
                throw Failure.coverage
            }
            for page in book.pages {
                guard !page.sourceID.isEmpty, sources.insert(page.sourceID).inserted,
                      !page.text.isEmpty, P56Digest.sha256(Data(page.text.utf8)) == page.sha256UTF8 else {
                    throw Failure.pageSource(book: book.id, page: page.number)
                }
                if let proof = page.a4Evidence {
                    guard proof.sourceID == page.sourceID, !proof.quote.isEmpty, page.text.contains(proof.quote) else {
                        throw Failure.pathTransition(book: book.id)
                    }
                }
                if let proof = page.l4Evidence {
                    guard proof.sourceID == page.sourceID, !proof.quote.isEmpty, page.text.contains(proof.quote) else {
                        throw Failure.experimentTransition(book: book.id)
                    }
                }
                if let proof = page.childProof {
                    guard proof.sourceID == page.sourceID, !proof.quote.isEmpty, page.text.contains(proof.quote) else {
                        throw Failure.pageSource(book: book.id, page: page.number)
                    }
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
        self.plotsByBookID = Dictionary(uniqueKeysWithValues:
            base.books.map { ($0.id, Plot(mode: $0.mode, structure: $0.structureID)) }
            + additions.map { ($0.id, Plot(mode: $0.mode, structure: $0.structure)) })
        self.sourceReference = P56SourceReference(packageVersion: decoded.version,
            payloadSHA256: expectedSHA256, engineBehaviorID: Self.behaviorID)
    }

    public func compose(_ request: P56Request) throws -> Story {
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
        let historyPool: [String]
        if !unread.isEmpty {
            historyPool = unread.sorted()
        } else if !glanced.isEmpty {
            historyPool = glanced.sorted()
        } else if let oldest = request.recentBookIDs.last(where: ids.contains) {
            historyPool = [oldest]
        } else {
            throw Failure.unavailable
        }
        let lastPlotByMode = Dictionary(request.recentBookIDs.compactMap { id in
            plotsByBookID[id].map { ($0.mode, $0.structure) }
        }, uniquingKeysWith: { newest, _ in newest })
        let varied = historyPool.filter { id in
            guard let plot = plotsByBookID[id] else { return true }
            return lastPlotByMode[plot.mode] != plot.structure
        }
        let pool = varied.isEmpty ? historyPool : varied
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
            return Story(id: id, title: story.title, mode: book.mode, companionID: book.companionID,
                         structureID: book.structureID, pages: story.pages.map(\.text),
                         provenance: story.pages.map(\.provenance), sourceReference: story.sourceReference,
                         historicalStory: story)
        }
        guard let index = added.firstIndex(where: { $0.id == id }) else { throw Failure.unavailable }
        let book = added[index]
        let band = AgeBandResolver.mvp
        let rendered = try book.pages.map { page in
            let template = try P56Personalization.template(fromSyntheticText: page.text)
            let text = try P56Personalization.render(template, name: request.name)
            if page.number == 8 { try P56StoryComposer.validateEnding(text, mode: book.mode) }
            let words = TextMetrics.wordCount(text)
            guard (band.pageBudget.lower...band.pageBudget.upper).contains(words),
                  TextMetrics.longestSentenceWordCount(text) <= band.maxSentenceWords else {
                throw P56Error.ageBudget(page: page.number)
            }
            let trace = P56PageProvenance(
                templateID: "p56_wave1_runtime_" + page.sourceID,
                templateSHA256: P56Digest.sha256(Data(template.utf8)),
                parentSourceID: page.sourceID, parentSHA256: page.sha256UTF8,
                parentPointer: "#/books/\(index)/pages/\(page.number - 1)/text",
                renderedSHA256: P56Digest.sha256(Data(text.utf8)), order: 0)
            return (text, trace)
        }
        return Story(id: id, title: try P56Personalization.render(
            P56Personalization.template(fromSyntheticText: book.title), name: request.name),
            mode: book.mode, companionID: book.companionID, structureID: book.structure,
            pages: rendered.map { $0.0 }, provenance: rendered.map { $0.1 },
            sourceReference: sourceReference, historicalStory: nil)
    }
}
