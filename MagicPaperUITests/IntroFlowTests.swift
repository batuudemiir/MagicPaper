import XCTest

@MainActor
final class IntroFlowTests: XCTestCase {
    func testSkipOpensWelcome() {
        let app = XCUIApplication()
        app.launchArguments = ["-mpIntroPage", "1", "-mpStudyStoryFirst", "NO"]
        app.launch()

        let skip = app.buttons["intro.skip"]
        XCTAssertTrue(skip.waitForExistence(timeout: 10))
        skip.tap()
        XCTAssertTrue(app.staticTexts["onboarding.heading"].waitForExistence(timeout: 5))
    }

    func testStoryFirstWritesARandomStoryThenAsksForTheAccount() {
        let app = XCUIApplication()
        app.launchArguments = [
            "-has_completed_onboarding", "NO", "-mp_intro_seen", "NO", "-mp_splash_seen", "NO",
            "-mp_signInFirst", "NO", "-mp_firstStoryDone", "NO", "-mpStudyStoryFirst", "YES",
            "-AppleLanguages", "(tr)",
            "-lastFreeTextStoryDate", "<date>2000-01-01T00:00:00Z</date>"
        ]
        app.launch()

        let skip = app.buttons["intro.skip"]
        XCTAssertTrue(skip.waitForExistence(timeout: 10))
        skip.tap()

        let name = app.textFields["Çocuğun adı"]
        XCTAssertTrue(name.waitForExistence(timeout: 10))
        name.tap()
        name.typeText("Deniz")
        let start = app.buttons["onboarding.start"]
        if !start.isHittable { app.swipeUp() }
        start.tap()

        // Seçim sorulmaz: Deniz'in adıyla rastgele bir masal yazılır (15 Aralık 2026).
        let read = app.buttons["Masalı oku"]
        XCTAssertTrue(read.waitForExistence(timeout: 30))
        let later = app.buttons["Şimdilik geç"]
        XCTAssertTrue(later.exists)
        later.tap()

        // Geçince hesap oluşturma gelir.
        let google = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Google")).firstMatch
        XCTAssertTrue(google.waitForExistence(timeout: 10))
    }
}
