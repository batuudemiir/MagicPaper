import Foundation
import XCTest
@testable import StoryEngine

/// İkinci dalga (1 Aralık 2026): v4 + Dalga 1 + Dalga 2 birlikte, her
/// arkadaş-mod hücresinde 18 kitap. Gömülü payload'lar Python üreticilerinin
/// birebir çıktısıdır; testler doğrudan repodaki baytları açar.
final class P56Wave2CandidateTests: XCTestCase {
    private static let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        .deletingLastPathComponent().deletingLastPathComponent()
    private static let bundled = "MagicPaper/StoryEngineBridge/Pilots/P56/"

    private func base() throws -> P56Package {
        try P56PackageLoader.load(payload: Data(contentsOf: Self.root.appendingPathComponent(
            "Content/Pilots/five-friends-56-runtime-v4/payload.json")), expectedSHA256: P56PinnedSource.v4SHA256)
    }

    private func payload(_ version: String) throws -> Data {
        try Data(contentsOf: Self.root.appendingPathComponent(Self.bundled + version + ".p56payload.json"))
    }

    private func expansions(wave2: Data? = nil) throws -> [P56Wave1Candidate.Expansion] {
        let wave1 = try payload(P56Wave1Candidate.packageVersion)
        let wave2 = try wave2 ?? payload(P56Wave1Candidate.wave2PackageVersion)
        return [.init(payload: wave1, expectedSHA256: P56Digest.sha256(wave1)),
                .init(payload: wave2, expectedSHA256: P56Digest.sha256(wave2))]
    }

    func testWave2SourceSurvivesPersistence() throws {
        let digest = String(repeating: "b", count: 64)
        let source = P56SourceReference(packageVersion: P56Wave1Candidate.wave2PackageVersion,
            payloadSHA256: digest, engineBehaviorID: P56Wave1Candidate.wave2BehaviorID)
        let bytes = try JSONEncoder().encode(ContentSourceMetadata(p56: source))
        XCTAssertEqual(try JSONDecoder().decode(ContentSourceMetadata.self, from: bytes).p56Reference, source)

        let crossed = P56SourceReference(packageVersion: P56Wave1Candidate.wave2PackageVersion,
            payloadSHA256: digest, engineBehaviorID: P56Wave1Candidate.behaviorID)
        XCTAssertNil(ContentSourceMetadata(p56: crossed).p56Reference)
    }

    func testRejectsARepeatedOrTamperedWave() throws {
        let base = try base()
        let wave1 = try payload(P56Wave1Candidate.packageVersion)
        let twice = P56Wave1Candidate.Expansion(payload: wave1, expectedSHA256: P56Digest.sha256(wave1))
        XCTAssertThrowsError(try P56Wave1Candidate(base: base, expansions: [twice, twice])) {
            XCTAssertEqual($0 as? P56Wave1Candidate.Failure, .coverage)
        }
        let wave2 = try payload(P56Wave1Candidate.wave2PackageVersion)
        XCTAssertThrowsError(try P56Wave1Candidate(base: base, expansions: [
            twice, .init(payload: wave2 + Data([10]), expectedSHA256: P56Digest.sha256(wave2))])) {
            XCTAssertEqual($0 as? P56Wave1Candidate.Failure, .payloadDigest)
        }
    }

    func testRejectsAChildDecisionWithoutItsSource() throws {
        var document = try XCTUnwrap(JSONSerialization.jsonObject(
            with: payload(P56Wave1Candidate.wave2PackageVersion)) as? [String: Any])
        var books = try XCTUnwrap(document["books"] as? [[String: Any]])
        let index = try XCTUnwrap(books.firstIndex { $0["structure"] as? String == "L8" })
        var pages = try XCTUnwrap(books[index]["pages"] as? [[String: Any]])
        XCTAssertNotNil(pages[1]["childProof"] as? [String: Any], "L8'de karar 2. sayfada")
        pages[1]["childProof"] = NSNull()
        books[index]["pages"] = pages
        document["books"] = books
        let bytes = try JSONSerialization.data(withJSONObject: document)
        XCTAssertThrowsError(try P56Wave1Candidate(base: base(), expansions: expansions(wave2: bytes))) {
            XCTAssertEqual($0 as? P56Wave1Candidate.Failure, .coverage)
        }
    }

    func testEighteenBooksPerCellBeforeAnyRepeat() throws {
        let base = try base()
        let candidate = try P56Wave1Candidate(base: base, expansions: expansions())
        let wave2 = try JSONSerialization.jsonObject(with: payload(P56Wave1Candidate.wave2PackageVersion))
        let wave2IDs = Set(try XCTUnwrap((wave2 as? [String: Any])?["books"] as? [[String: Any]])
            .compactMap { $0["id"] as? String })
        XCTAssertEqual(wave2IDs.count, 90)
        let oldIDs = Set(base.books.map(\.id))
        let wave2Digest = P56Digest.sha256(try payload(P56Wave1Candidate.wave2PackageVersion))
        var seenWave2: Set<String> = []
        let names = ["İrem", "Ada", "Deniz", "Ege", "Öykü", "Yağız", "Ali Can"]
        for mode in P56Mode.allCases {
            for friend in base.companions {
                var history: [String] = []
                for seed in 0..<18 {
                    let request = P56Request(childID: "wave2-fixture", name: "İrem", age: 6,
                        seed: UInt64(seed), mode: mode, companionID: friend.id, recentBookIDs: history)
                    let story = try candidate.compose(request)
                    XCTAssertEqual(try candidate.compose(request).id, story.id)
                    XCTAssertFalse(history.contains(story.id), "\(mode) \(friend.id) tekrar: \(story.id)")
                    XCTAssertEqual(story.pages.count, 8)
                    XCTAssertEqual(Set(story.sourceIDs).count, 8)
                    history.insert(story.id, at: 0)
                    guard wave2IDs.contains(story.id) else { continue }
                    seenWave2.insert(story.id)
                    XCTAssertEqual(story.sourceReference.packageVersion, P56Wave1Candidate.wave2PackageVersion)
                    XCTAssertEqual(story.sourceReference.engineBehaviorID, P56Wave1Candidate.wave2BehaviorID)
                    XCTAssertEqual(story.sourceReference.payloadSHA256, wave2Digest)
                    XCTAssertTrue(story.provenance.allSatisfy { $0.templateID.hasPrefix("p56_wave2_runtime_") })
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
                XCTAssertEqual(history.filter { oldIDs.contains($0) }.count, 6)
                XCTAssertEqual(history.filter { wave2IDs.contains($0) }.count, 6)
            }
        }
        XCTAssertEqual(seenWave2, wave2IDs)

        var sampled: Set<String> = []
        for mode in P56Mode.allCases {
            for friend in base.companions {
                for seed in 0..<100 {
                    sampled.insert(try candidate.compose(P56Request(childID: "wave2-sampler", name: "İrem",
                        age: 6, seed: UInt64(seed), mode: mode, companionID: friend.id)).id)
                }
            }
        }
        XCTAssertEqual(sampled.count, 270)
    }
}
