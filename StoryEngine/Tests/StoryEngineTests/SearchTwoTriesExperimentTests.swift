import XCTest
@testable import StoryEngine

/// The two-failed-tries arm (book research `p_search_two_failed_tries`,
/// approved 22 December 2026). Like `RefrainExperimentTests`, it merges in
/// memory a file the app never loads.
final class SearchTwoTriesExperimentTests: XCTestCase {

    private static let experimentURL = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent()   // StoryEngineTests
        .deletingLastPathComponent()   // Tests
        .deletingLastPathComponent()   // StoryEngine
        .deletingLastPathComponent()   // repo
        .appendingPathComponent("Content/Experiments/x_search_two_tries.json")

    private func shipped() throws -> ContentCatalog {
        try ContentCatalogLoader().load().catalog
    }

    private func experiment() throws -> ContentCatalog {
        try JSONDecoder().decode(ContentCatalog.self, from: Data(contentsOf: Self.experimentURL))
    }

    private func merged() throws -> ContentCatalog {
        ContentCatalog.merging([try shipped(), try experiment()])
    }

    private func arm() throws -> CatalogBlueprint {
        let blueprints = try experiment().blueprints
        XCTAssertEqual(blueprints.count, 1)
        return try XCTUnwrap(blueprints.first)
    }

    func testNothingShippedUsesTheBeat() throws {
        let catalog = try shipped()
        let using = (catalog.blueprints + catalog.series.continuations)
            .filter { $0.beatSlots.contains { $0.beats.contains(.searchElsewhere) } }
        XCTAssertTrue(using.isEmpty, "\(using.map(\.id.rawValue))")
        XCTAssertFalse((catalog.templates + catalog.series.templates).contains { $0.realizesBeat == .searchElsewhere })
    }

    func testOnlyPageSixDiffersFromTheControl() throws {
        let arm = try arm()
        let control = try XCTUnwrap(try shipped().blueprints.first { $0.id.rawValue == "bp_absence_retracing_002" })
        XCTAssertEqual(arm.beatSlots.filter { $0.pageNumber != 6 }, control.beatSlots.filter { $0.pageNumber != 6 })
        XCTAssertEqual(arm.beatSlots.first { $0.pageNumber == 6 }?.beats, [.retrace, .searchElsewhere])
        XCTAssertEqual(arm.family, control.family)
        XCTAssertEqual(arm.ageRange, control.ageRange)
        XCTAssertEqual(arm.requires, control.requires)
        XCTAssertEqual(arm.forbids, control.forbids)
    }

    func testTheArcIsValid() throws {
        let arm = try arm()
        let result = BeatSequenceValidator().validate(arm.beatSlots, conflictMechanism: arm.family?.conflict)
        XCTAssertTrue(result.issues.isEmpty, result.issues.map(\.message).joined(separator: "\n"))
    }

    func testTheMergedCatalogAddsNoIntegrityProblem() throws {
        func problems(_ catalog: ContentCatalog) -> Set<String> {
            Set(CatalogIntegrityChecker().check(catalog).issues
                .filter { $0.severity != .warning }.map { "\($0.code) \($0.recordID?.rawValue ?? "")" })
        }
        let added = try problems(merged()).subtracting(problems(shipped()))
        XCTAssertTrue(added.isEmpty, added.sorted().joined(separator: "\n"))
    }

    /// The arm's lines share a catalog with the control's; they must not reach it.
    func testTheOtherStoriesReadTheSameWithTheArmInstalled() throws {
        let before = try shipped(), after = try merged()
        let others = before.blueprints.filter { $0.family == .absence && $0.arc == .standard }
        XCTAssertFalse(others.isEmpty)
        for blueprint in others {
            for seed in ["a", "b", "c", "d", "e"] {
                let intent = OfflineStoryIntent(childName: "Yeliz", seed: seed)
                XCTAssertEqual(
                    try OfflineStoryComposer().compose(blueprint: blueprint, catalog: after, intent: intent).pages.map(\.text),
                    try OfflineStoryComposer().compose(blueprint: blueprint, catalog: before, intent: intent).pages.map(\.text),
                    "\(blueprint.id) seed \(seed)")
            }
        }
    }

    /// Pages 6 and 7 are written by the arm's own lines: a borrowed page 6
    /// would find the thing early, a borrowed page 7 would never say it was found.
    func testItComposesWithItsOwnLinesInsideTheBudget() throws {
        let catalog = try merged()
        let arm = try arm()
        let own = Set(try experiment().templates.flatMap(\.variants).map(\.id))
        let budget = arm.ageRange.pageBudget
        for index in 0..<40 {
            let story = try OfflineStoryComposer().compose(
                blueprint: arm, catalog: catalog,
                intent: OfflineStoryIntent(childName: "Yeliz", seed: "two-tries-\(index)"))
            XCTAssertEqual(story.pages.count, 8)
            for page in story.pages where page.pageNumber == 6 || page.pageNumber == 7 {
                XCTAssertTrue(own.isSuperset(of: page.variantIDs), "seed \(index) p\(page.pageNumber): \(page.variantIDs)")
                XCTAssertTrue(page.missingSlots.isEmpty)
                let words = page.text.split(whereSeparator: \.isWhitespace).count
                XCTAssertTrue((budget.lower...budget.upper).contains(words), "seed \(index) p\(page.pageNumber): \(words) words")
            }
        }
    }
}
