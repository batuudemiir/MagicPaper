import XCTest
@testable import StoryEngine

final class EnglishStoryPilotTests: XCTestCase {
    func testBundledEnglishPilotPersonalizesAndKeepsItsPageRoles() throws {
        let catalog = try ContentCatalogLoader().load().catalog
        let story = try EnglishStoryPilot.compose(catalog: catalog, childName: "Deniz", seed: "pilot")
        XCTAssertEqual(story.title, "A Light for the Path")
        XCTAssertEqual(story.content.companion.id, EnglishStoryPilot.companionID)
        XCTAssertEqual(story.pages.map(\.role), PageRole.mvpArc)
        XCTAssertTrue(story.pages[0].text.hasPrefix("Deniz took"))
        XCTAssertFalse(story.pages.contains { $0.text.contains("{{child}}") })
        XCTAssertTrue(story.isClean)
        XCTAssertEqual(story, try EnglishStoryPilot.compose(catalog: catalog, childName: "Deniz", seed: "pilot"))
    }
}
