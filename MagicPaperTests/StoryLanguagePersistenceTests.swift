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
}
