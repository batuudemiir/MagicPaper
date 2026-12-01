import Foundation
import XCTest
@testable import StoryEngine

final class P56Wave1CandidateTests: XCTestCase {
    func testWave1SourceSurvivesPersistenceOutsideLegacyCatalog() throws {
        let digest = String(repeating: "a", count: 64)
        let source = P56SourceReference(packageVersion: P56Wave1Candidate.packageVersion,
            payloadSHA256: digest, engineBehaviorID: P56Wave1Candidate.behaviorID)
        let bytes = try JSONEncoder().encode(ContentSourceMetadata(p56: source))
        let restored = try JSONDecoder().decode(ContentSourceMetadata.self, from: bytes)
        XCTAssertEqual(restored.p56Reference, source)
        XCTAssertNil(restored.reference)
        XCTAssertEqual(restored.status, .unsupported)

        let incorrect = P56SourceReference(packageVersion: P56Wave1Candidate.packageVersion, payloadSHA256: digest)
        XCTAssertNil(ContentSourceMetadata(p56: incorrect).p56Reference)
    }

    func testRejectsA4CrossingBeforeThePathIsBuilt() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().deletingLastPathComponent()
        let base = try P56PackageLoader.load(payload: Data(contentsOf: root.appendingPathComponent(
            "Content/Pilots/five-friends-56-runtime-v4/payload.json")), expectedSHA256: P56PinnedSource.v4SHA256)
        let url = root.appendingPathComponent(
            "MagicPaper/StoryEngineBridge/Pilots/P56/p56-wave1-text-candidate-v1.p56payload.json")
        var document = try XCTUnwrap(JSONSerialization.jsonObject(with: Data(contentsOf: url)) as? [String: Any])
        var books = try XCTUnwrap(document["books"] as? [[String: Any]])
        let index = try XCTUnwrap(books.firstIndex { $0["structure"] as? String == "A4" })
        var pages = try XCTUnwrap(books[index]["pages"] as? [[String: Any]])
        let crossing = try XCTUnwrap(pages[6]["text"] as? String)
        let sourceID = try XCTUnwrap(pages[5]["sourceID"] as? String)
        pages[5]["text"] = crossing
        pages[5]["sha256UTF8"] = P56Digest.sha256(Data(crossing.utf8))
        pages[5]["childProof"] = ["sourceID": sourceID, "quote": crossing]
        pages[5]["a4Evidence"] = ["event": "crossed", "sourceID": sourceID, "quote": crossing]
        books[index]["pages"] = pages
        document["books"] = books
        let bytes = try JSONSerialization.data(withJSONObject: document)
        XCTAssertThrowsError(try P56Wave1Candidate(base: base, payload: bytes,
            expectedSHA256: P56Digest.sha256(bytes))) { error in
            XCTAssertEqual(error as? P56Wave1Candidate.Failure, .pathTransition(book: books[index]["id"] as? String ?? ""))
        }
    }

    func testL4RejectsAPredictionInPlaceOfTheSecondObservation() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().deletingLastPathComponent()
        let base = try P56PackageLoader.load(payload: Data(contentsOf: root.appendingPathComponent(
            "Content/Pilots/five-friends-56-runtime-v4/payload.json")), expectedSHA256: P56PinnedSource.v4SHA256)
        let url = root.appendingPathComponent(
            "MagicPaper/StoryEngineBridge/Pilots/P56/p56-wave1-text-candidate-v1.p56payload.json")
        var document = try XCTUnwrap(JSONSerialization.jsonObject(with: Data(contentsOf: url)) as? [String: Any])
        var books = try XCTUnwrap(document["books"] as? [[String: Any]])
        let index = try XCTUnwrap(books.firstIndex { $0["structure"] as? String == "L4" })
        var pages = try XCTUnwrap(books[index]["pages"] as? [[String: Any]])
        let text = try XCTUnwrap(pages[1]["text"] as? String)
        let source = try XCTUnwrap(pages[4]["sourceID"] as? String)
        pages[4]["text"] = text
        pages[4]["sha256UTF8"] = P56Digest.sha256(Data(text.utf8))
        pages[4]["l4Evidence"] = ["event": "predicted", "sourceID": source, "quote": text]
        books[index]["pages"] = pages
        document["books"] = books
        let bytes = try JSONSerialization.data(withJSONObject: document)
        XCTAssertThrowsError(try P56Wave1Candidate(base: base, payload: bytes,
            expectedSHA256: P56Digest.sha256(bytes)))
    }

    func testComposesEveryBookInEveryCellBeforeRepeating() throws {
        guard let input = ProcessInfo.processInfo.environment["P56_WAVE1_CANDIDATE"] else {
            throw XCTSkip("Build the candidate with build_candidate.py and set P56_WAVE1_CANDIDATE.")
        }
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().deletingLastPathComponent()
        let base = try P56PackageLoader.load(payload: Data(contentsOf: root.appendingPathComponent(
            "Content/Pilots/five-friends-56-runtime-v4/payload.json")), expectedSHA256: P56PinnedSource.v4SHA256)
        let payload = try Data(contentsOf: URL(fileURLWithPath: input))
        let hash = P56Digest.sha256(payload)
        let candidate = try P56Wave1Candidate(base: base, payload: payload, expectedSHA256: hash)
        XCTAssertThrowsError(try P56Wave1Candidate(base: base, payload: payload + Data([10]), expectedSHA256: hash))

        var malformed = try XCTUnwrap(JSONSerialization.jsonObject(with: payload) as? [String: Any])
        var malformedBooks = try XCTUnwrap(malformed["books"] as? [[String: Any]])
        var malformedPages = try XCTUnwrap(malformedBooks[0]["pages"] as? [[String: Any]])
        malformedPages[3]["move"] = "unreviewed-page-move"
        malformedBooks[0]["pages"] = malformedPages
        malformed["books"] = malformedBooks
        let malformedBytes = try JSONSerialization.data(withJSONObject: malformed)
        XCTAssertThrowsError(try P56Wave1Candidate(base: base, payload: malformedBytes,
                                                   expectedSHA256: P56Digest.sha256(malformedBytes))) {
            XCTAssertEqual($0 as? P56Wave1Candidate.Failure, .coverage)
        }

        let rainy = P56Request(childID: "wave1-fixture", name: "İrem", age: 6,
            seed: 0, mode: .bedtime, companionID: "companion_hedgehog_pilot_001",
            forcedStructure: "U4", contentSafety: .mostProtective)
        XCTAssertThrowsError(try candidate.compose(rainy)) {
            XCTAssertEqual($0 as? P56Wave1Candidate.Failure, .unavailable)
        }
        let eligible = P56Request(childID: "wave1-fixture", name: "İrem", age: 6,
            seed: 0, mode: .learning, companionID: "companion_city_cat_001",
            forcedStructure: "L5", contentSafety: .mostProtective)
        XCTAssertTrue(try candidate.compose(eligible).id.contains("_l5_cat"))

        let fox = "companion_fox_pilot_001"
        let surpriseWeights = [fox: 3, "companion_city_cat_001": 1]
        var surprises: [String] = []
        var modes: Set<P56Mode> = []
        var friends: Set<String> = []
        for seed in 0..<40 {
            let request = P56Request(childID: "wave1-fixture", name: "İrem", age: 6,
                seed: UInt64(seed), recentBookIDs: surprises, companionWeights: surpriseWeights)
            let story = try candidate.compose(request)
            XCTAssertEqual(try candidate.compose(request).id, story.id)
            XCTAssertFalse(surprises.contains(story.id))
            surprises.insert(story.id, at: 0)
            modes.insert(story.mode)
            friends.insert(story.companionID)
        }
        XCTAssertEqual(modes, Set(P56Mode.allCases))
        XCTAssertEqual(friends, Set(base.companions.map(\.id)))
        let foxOnly = P56Request(childID: "wave1-fixture", name: "İrem", age: 6, seed: 0,
            companionID: fox, companionWeights: ["companion_city_cat_001": 3])
        XCTAssertEqual(try candidate.compose(foxOnly).companionID, fox)
        let bedtimeOnly = P56Request(childID: "wave1-fixture", name: "İrem", age: 6,
            seed: 0, mode: .bedtime, contentSafety: .mostProtective)
        XCTAssertEqual(try candidate.compose(bedtimeOnly).mode, .bedtime)

        let plotFixture = P56Request(childID: "wave1-fixture", name: "İrem", age: 6, seed: 0,
            mode: .learning, companionID: "companion_city_cat_001", forcedStructure: "L5")
        let last = try candidate.compose(plotFixture)
        for seed in 0..<12 {
            let request = P56Request(childID: "wave1-fixture", name: "İrem", age: 6, seed: UInt64(seed),
                mode: .learning, companionID: last.companionID, recentBookIDs: [last.id])
            XCTAssertNotEqual(try candidate.compose(request).structureID, last.structureID)
        }
        let samePlot = P56Request(childID: "wave1-fixture", name: "İrem", age: 6, seed: 0,
            mode: .learning, companionID: last.companionID, forcedStructure: last.structureID,
            recentBookIDs: [last.id])
        XCTAssertNotEqual(try candidate.compose(samePlot).id, last.id)

        let oldIDs = Set(base.books.map(\.id))
        var newIDs: Set<String> = []
        let names = ["İrem", "Ada", "Deniz", "Ege", "Öykü", "Yağız", "Ali Can"]
        for mode in P56Mode.allCases {
            for friend in base.companions {
                var history: [String] = []
                for seed in 0..<12 {
                    let request = P56Request(childID: "wave1-fixture", name: "İrem", age: 6,
                        seed: UInt64(seed), mode: mode, companionID: friend.id, recentBookIDs: history)
                    let story = try candidate.compose(request)
                    XCTAssertEqual(try candidate.compose(request).id, story.id)
                    XCTAssertFalse(history.contains(story.id))
                    XCTAssertEqual(story.pages.count, 8)
                    XCTAssertEqual(Set(story.sourceIDs).count, 8)
                    history.insert(story.id, at: 0)
                    if !oldIDs.contains(story.id) {
                        newIDs.insert(story.id)
                        for name in names where name != request.name {
                            let named = P56Request(childID: request.childID, name: name, age: request.age,
                                seed: request.seed, mode: mode, companionID: friend.id,
                                recentBookIDs: request.recentBookIDs)
                            do {
                                let rendered = try candidate.compose(named)
                                XCTAssertEqual(rendered.id, story.id)
                                XCTAssertEqual(rendered.sourceIDs, story.sourceIDs)
                            } catch {
                                XCTFail("\(story.id), \(name): \(error)")
                            }
                        }
                    }
                }
                XCTAssertEqual(history.filter { oldIDs.contains($0) }.count, 6)
            }
        }
        XCTAssertEqual(newIDs.count, 90)

        var sampled: Set<String> = []
        var attempts = 0
        for mode in P56Mode.allCases {
            for friend in base.companions {
                for seed in 0..<100 {
                    let request = P56Request(childID: "wave1-sampler", name: "İrem", age: 6,
                        seed: UInt64(seed), mode: mode, companionID: friend.id)
                    sampled.insert(try candidate.compose(request).id)
                    attempts += 1
                }
            }
        }
        XCTAssertEqual(attempts, 1_500)
        XCTAssertEqual(sampled.count, 180)

    }
}
