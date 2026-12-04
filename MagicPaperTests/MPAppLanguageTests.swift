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

    func testEnglishUIKitLabelUsesExplicitLocaleAndPreservesUnknownKeys() {
        XCTAssertEqual(MPAppLanguage.interfaceText("Masal yaz", locale: Locale(identifier: "en_GB")), "Write a story")
        XCTAssertEqual(MPAppLanguage.interfaceText("Masal yaz", locale: Locale(identifier: "tr_TR")), "Masal yaz")
        XCTAssertEqual(MPAppLanguage.interfaceText("fixture-not-a-catalog-key", locale: Locale(identifier: "en")), "fixture-not-a-catalog-key")
    }

    func testUnsupportedDeviceLanguageFallsBackToTurkish() {
        XCTAssertEqual(MPAppLanguage.resolve(
            savedPreference: "system",
            deviceLanguageTag: "de-DE",
            releasedLanguages: englishRelease
        ), .turkish)
    }
}
