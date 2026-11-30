import Foundation
import XCTest
@testable import MagicPaper

final class StoryLanguagePersistenceTests: XCTestCase {
    func testAProfileWithoutALanguageStillDecodes() throws {
        let profile = UserProfile(name: "Deniz")
        let data = try JSONEncoder().encode(profile)
        let decoded = try JSONDecoder().decode(UserProfile.self, from: data)
        XCTAssertEqual(decoded.id, profile.id)
        XCTAssertNil(decoded.preferredStoryLanguageTag)
    }

    func testAnUnrecognizedLanguageTagSurvivesTheProfilePayload() throws {
        var profile = UserProfile(name: "Deniz")
        profile.preferredStoryLanguageTag = "en-GB"
        let data = try JSONEncoder().encode(profile)
        let decoded = try JSONDecoder().decode(UserProfile.self, from: data)
        XCTAssertEqual(decoded.preferredStoryLanguageTag, "en-GB")
        XCTAssertNil(UserProfile(name: "Ece").preferredStoryLanguageTag)
    }

    func testOlderClientProfileUpdateKeepsTheLanguageKnownOnThisDevice() throws {
        let id = UUID(uuidString: "B3DE03DC-889F-41A6-BB89-3DAE50973F20")!
        let legacyPayload = """
        {"profile":{"id":"\(id.uuidString)","name":"Deniz","age":7,"profileType":"child","createdAt":0}}
        """
        var local = UserProfile(id: id, name: "Deniz", age: 6)
        local.preferredStoryLanguageTag = "en-GB"
        var incoming = try SyncCoding.decode(FamilyRecordMapping.SyncedChild.self, from: legacyPayload).profile
        incoming.preserveStoryLanguage(from: local)

        XCTAssertEqual(incoming.id, local.id)
        XCTAssertEqual(incoming.age, 7)
        XCTAssertEqual(incoming.preferredStoryLanguageTag, "en-GB")

        incoming.preferredStoryLanguageTag = "tr"
        incoming.preserveStoryLanguage(from: local)
        XCTAssertEqual(incoming.preferredStoryLanguageTag, "tr")
    }

    func testTurkishBookKeepsItsIdentityAndProgressAcrossPersistence() throws {
        var story = ReaderFixtures.textStory(pages: 4)
        story.language = .turkish
        story.lastReadPage = 2
        story.lastReadAt = Date(timeIntervalSince1970: 1_790_000_000)
        let data = try JSONEncoder().encode(story)
        let restored = try JSONDecoder().decode(MagicPaper.Story.self, from: data)

        XCTAssertEqual(restored.id, story.id)
        XCTAssertEqual(restored.language, .turkish)
        XCTAssertEqual(restored.lastReadPage, 2)
        XCTAssertEqual(restored.lastReadAt, story.lastReadAt)
        XCTAssertEqual(restored.pages.map(\.id), story.pages.map(\.id))
    }

}
