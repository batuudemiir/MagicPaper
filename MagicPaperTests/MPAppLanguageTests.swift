import XCTest
@testable import MagicPaper

final class MPAppLanguageTests: XCTestCase {
    private let englishRelease: Set<MPAppLanguage> = [.turkish, .english]

    func testTurkishReleaseFallsBackForEnglishDevice() {
        XCTAssertEqual(MPAppLanguage.resolve(
            savedPreference: "system",
            deviceLanguageTag: "en-US"
        ), .turkish)
    }

    func testEnglishReleaseFollowsTheDeviceWithoutAnExplicitPreference() {
        XCTAssertEqual(MPAppLanguage.resolve(
            savedPreference: "system",
            deviceLanguageTag: "en-GB",
            releasedLanguages: englishRelease
        ), .english)
        XCTAssertEqual(MPAppLanguage.resolve(
            savedPreference: "system",
            deviceLanguageTag: "tr-TR",
            releasedLanguages: englishRelease
        ), .turkish)
    }

    func testExplicitReleasedPreferenceTakesPriority() {
        XCTAssertEqual(MPAppLanguage.resolve(
            savedPreference: "tr",
            deviceLanguageTag: "en-US",
            releasedLanguages: englishRelease
        ), .turkish)
    }

    func testUnavailablePreferenceUsesSupportedDeviceLanguage() {
        XCTAssertEqual(MPAppLanguage.resolve(
            savedPreference: "en",
            deviceLanguageTag: "tr-TR"
        ), .turkish)
    }

    func testUnsupportedDeviceLanguageFallsBackToTurkish() {
        XCTAssertEqual(MPAppLanguage.resolve(
            savedPreference: "system",
            deviceLanguageTag: "de-DE",
            releasedLanguages: englishRelease
        ), .turkish)
    }
}
