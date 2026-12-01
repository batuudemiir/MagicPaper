import Foundation

/// Internal text candidate. Historical books retain the v4 composition path;
/// expansion books (Wave 1, and Wave 2 since 1 Aralık 2026) carry their own
/// source identities and still need release review.
public struct P56Wave1Candidate: Sendable {
    public static let packageVersion = "p56-wave1-text-candidate-v1"
    public static let behaviorID = "offline-p56-wave1-candidate-v1"
    public static let wave2PackageVersion = "p56-wave2-text-candidate-v1"
    public static let wave2BehaviorID = "offline-p56-wave2-candidate-v1"

    /// Every expansion payload this engine can compose from, by package version.
    private static let waves: [String: (behavior: String, templatePrefix: String)] = [
        packageVersion: (behaviorID, "p56_wave1_runtime_"),
        wave2PackageVersion: (wave2BehaviorID, "p56_wave2_runtime_")
    ]

    /// Whether a stored source reference names an expansion payload this engine composes.
    public static func isExpansion(packageVersion: String, engineBehaviorID: String) -> Bool {
        waves[packageVersion]?.behavior == engineBehaviorID
    }

    /// The decision pages each authored plot attributes to the child.
    private static func childPages(for structure: String) -> Set<Int> {
        ["L4", "L7", "L8", "L9"].contains(structure) ? [2, 6] : [4, 6]
    }

    /// One expansion payload as bundled: its exact bytes and their pinned SHA-256.
    public struct Expansion: Sendable {
        public let payload: Data
        public let expectedSHA256: String
        public init(payload: Data, expectedSHA256: String) {
            self.payload = payload
            self.expectedSHA256 = expectedSHA256
        }
    }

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

    /// Where an expansion book came from: its payload, its index there, and
    /// the template prefix its pages are traced with.
    private struct Origin: Sendable {
        let reference: P56SourceReference
        let index: Int
        let templatePrefix: String
    }

    private let plotsByBookID: [String: Plot]
    private let base: P56Package
    private let added: [Book]
    private let origins: [String: Origin]

    public init(base: P56Package, payload: Data, expectedSHA256: String) throws {
        try self.init(base: base, expansions: [Expansion(payload: payload, expectedSHA256: expectedSHA256)])
    }

    /// Opens v4 with one or more expansion payloads. Each payload adds six
    /// books to every one of the 15 friend-mode cells from nine plots of its
    /// own; ids, plots and page sources may not repeat across payloads.
    public init(base: P56Package, expansions: [Expansion]) throws {
        let existing = Dictionary(grouping: base.books) { Cell(mode: $0.mode, companion: $0.companionID) }
        // v5 is the v4 books under the release name (P56PinnedSource.contentBase).
        guard P56PinnedSource.contentBase(of: base.sourceReference).packageVersion == "five-friends-56-runtime-v4", !expansions.isEmpty,
              existing.count == 15, existing.values.allSatisfy({ $0.count == 6 }) else { throw Failure.coverage }
        var additions: [Book] = []
        var origins: [String: Origin] = [:]
        var structures: [String: Structure] = [:]
        var versions: Set<String> = []
        for expansion in expansions {
            guard P56Digest.sha256(expansion.payload) == expansion.expectedSHA256 else { throw Failure.payloadDigest }
            let decoded = try JSONDecoder().decode(Payload.self, from: expansion.payload)
            let books = decoded.books
            let new = Dictionary(grouping: books) { Cell(mode: $0.mode, companion: $0.companionID) }
            guard let wave = Self.waves[decoded.version], versions.insert(decoded.version).inserted,
                  books.count == 90, Set(new.keys) == Set(existing.keys),
                  new.values.allSatisfy({ $0.count == 6 && Set($0.map(\.structure)).count == 2 }),
                  Set(books.map(\.mechanism)).count == 9 else { throw Failure.coverage }
            guard decoded.structures.count == 9, Set(decoded.structures.map(\.id)).count == 9,
                  Set(decoded.structures.map(\.mechanism)) == Set(books.map(\.mechanism)),
                  decoded.structures.allSatisfy({ $0.moves.count == 8 && $0.moves.allSatisfy { !$0.isEmpty } }) else {
                throw Failure.coverage
            }
            for structure in decoded.structures {
                guard structures.updateValue(structure, forKey: structure.id) == nil else { throw Failure.coverage }
            }
            let reference = P56SourceReference(packageVersion: decoded.version,
                payloadSHA256: expansion.expectedSHA256, engineBehaviorID: wave.behavior)
            for (index, book) in books.enumerated() {
                guard origins.updateValue(Origin(reference: reference, index: index,
                    templatePrefix: wave.templatePrefix), forKey: book.id) == nil else { throw Failure.coverage }
            }
            additions += books
        }
        let ids = base.books.map(\.id) + additions.map(\.id)
        guard ids.count == 90 * (expansions.count + 1), Set(ids).count == ids.count else { throw Failure.coverage }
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
            guard Set(book.pages.filter { $0.childProof != nil }.map(\.number)) == Self.childPages(for: book.structure) else {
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
        self.origins = origins
        self.plotsByBookID = Dictionary(uniqueKeysWithValues:
            base.books.map { ($0.id, Plot(mode: $0.mode, structure: $0.structureID)) }
            + additions.map { ($0.id, Plot(mode: $0.mode, structure: $0.structure)) })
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
        guard let book = added.first(where: { $0.id == id }), let origin = origins[id] else {
            throw Failure.unavailable
        }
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
                templateID: origin.templatePrefix + page.sourceID,
                templateSHA256: P56Digest.sha256(Data(template.utf8)),
                parentSourceID: page.sourceID, parentSHA256: page.sha256UTF8,
                parentPointer: "#/books/\(origin.index)/pages/\(page.number - 1)/text",
                renderedSHA256: P56Digest.sha256(Data(text.utf8)), order: 0)
            return (text, trace)
        }
        return Story(id: id, title: try P56Personalization.render(
            P56Personalization.template(fromSyntheticText: book.title), name: request.name),
            mode: book.mode, companionID: book.companionID, structureID: book.structure,
            pages: rendered.map { $0.0 }, provenance: rendered.map { $0.1 },
            sourceReference: origin.reference, historicalStory: nil)
    }
}
