import XCTest
@testable import StoryEngine

final class KiteDiscoveryTests: XCTestCase {
    func testWindDiscoveryThroughLearningTopic() throws {
        let catalog = try ContentCatalogLoader().load().catalog
        for (age, seed, surface) in [(3, "kurdele-51", "kurdele"), (7, "kurdele-50", "kurdeleye")] {
            let intent = OfflineStoryIntent(childName: "Deniz", seed: seed, mode: .learning,
                ageBand: AgeBand(lowerBound: age, upperBound: age + 1),
                subOption: "topic_learning_sports", safety: .mostProtective)
            let story = try OfflineStoryComposer().compose(catalog: catalog, intent: intent)
            XCTAssertEqual(story.title, "Kurdele Kalkınca")
            XCTAssertEqual(story.fact?.id, "fact_wind_ribbon")
            XCTAssertEqual(story.content.discovery.id, "object_kite_001")
            let page = try XCTUnwrap(story.pages.first { $0.words.contains { $0.glossaryID == "w_kurdele" } })
            let word = try XCTUnwrap(page.words.first { $0.glossaryID == "w_kurdele" })
            XCTAssertEqual(String(page.text.dropFirst(word.start).prefix(word.length)).lowercased(), surface)
            let text = story.pages.map(\.text).joined(separator: " ")
            XCTAssertTrue(text.contains(age == 3 ? "kurdele de kalktı" : "ip de gerilir mi"))
            XCTAssertTrue(text.contains(age == 3 ? "Uçurtma havadaydı" : "otların üstünden yükseldi"))
        }
    }
}
