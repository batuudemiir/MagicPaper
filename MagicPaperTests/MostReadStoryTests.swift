import XCTest
@testable import MagicPaper

/// En çok okunan masal (15 Aralık 2026): tekrar görünür olur, ödül olmadan.
/// Plan: `docs/superpowers/plans/2026-12-15-rituel-ve-tekrar.md`, Görev 3.
final class MostReadStoryTests: XCTestCase {

    private var folder = ""
    private let ela = UUID()
    private let can = UUID()

    override func setUp() {
        super.setUp()
        folder = "UsageMostRead-\(UUID().uuidString)"
    }

    override func tearDown() {
        StoryUsageStore(subdirectory: folder).eraseAll()
        super.tearDown()
    }

    private var store: StoryUsageStore { StoryUsageStore(subdirectory: folder) }

    private func story(_ title: String, readMinutesAgo: Double? = nil) -> Story {
        var s = Story(title: title, childName: "Ela", childProfileID: ela, theme: .fantasy,
                      language: .turkish, status: .completed,
                      pages: [StoryPage(title: "", text: "Sayfa.", imagePrompt: "")])
        s.createdAt = Date(timeIntervalSince1970: 1_800_000_000)
        if let readMinutesAgo { s.lastReadAt = Date(timeIntervalSince1970: 1_800_100_000 - readMinutesAgo * 60) }
        return s
    }

    private func read(_ story: Story, times: Int, child: UUID? = nil) {
        for _ in 0..<times {
            store.recordSession(storyID: story.id, childID: child ?? ela, completions: 1, furthestPage: 0)
        }
    }

    func testNothingBelowThreeReadings() {
        let a = story("A")
        read(a, times: 2)
        XCTAssertNil(store.mostRead(among: [a], for: ela))
    }

    func testTheMostCompletedStoryWins() {
        let a = story("A"), b = story("B")
        read(a, times: 3)
        read(b, times: 5)
        XCTAssertEqual(store.mostRead(among: [a, b], for: ela),
                       StoryUsageStore.MostRead(storyID: b.id, completions: 5))
    }

    func testATieGoesToTheMostRecentlyRead() {
        let a = story("A", readMinutesAgo: 60), b = story("B", readMinutesAgo: 5)
        read(a, times: 4)
        read(b, times: 4)
        XCTAssertEqual(store.mostRead(among: [a, b], for: ela)?.storyID, b.id)
    }

    func testASiblingsReadingsDoNotCount() {
        let a = story("A")
        read(a, times: 1)
        read(a, times: 5, child: can)
        XCTAssertNil(store.mostRead(among: [a], for: ela))
    }

    func testADeletedStoryIsNeverNamed() {
        let a = story("A"), deleted = story("C")
        read(deleted, times: 6)
        read(a, times: 3)
        XCTAssertEqual(store.mostRead(among: [a], for: ela)?.storyID, a.id)
    }
}
