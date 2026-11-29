import Foundation
import XCTest
@testable import StoryEngine

final class P56Wave1CandidateTests: XCTestCase {
    func testComposesEveryBookInEveryCellBeforeRepeating() throws {
        guard let input = ProcessInfo.processInfo.environment["P56_WAVE1_CANDIDATE"] else {
            throw XCTSkip("Build the candidate with build_candidate.py and set P56_WAVE1_CANDIDATE.")
        }
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().deletingLastPathComponent()
        let base = try P56PackageLoader.load(payload: Data(contentsOf: root.appendingPathComponent(
            "Content/Pilots/five-friends-56-runtime-v4/payload.json")), expectedSHA256: P56PinnedSource.sha256)
        let payload = try Data(contentsOf: URL(fileURLWithPath: input))
        let hash = P56Digest.sha256(payload)
        let candidate = try P56Wave1Candidate(base: base, payload: payload, expectedSHA256: hash)
        XCTAssertThrowsError(try P56Wave1Candidate(base: base, payload: payload + Data([10]), expectedSHA256: hash))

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

    }
}
