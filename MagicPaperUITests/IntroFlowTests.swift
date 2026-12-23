import XCTest

@MainActor
final class IntroFlowTests: XCTestCase {
    private func launch(storyFirst: Bool) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = [
            "-has_completed_onboarding", "NO", "-mp_intro_seen", "NO", "-mp_splash_seen", "NO",
            "-mp_signInFirst", "NO", "-mp_firstStoryDone", "NO", "-mpStudyStoryFirst", storyFirst ? "YES" : "NO",
            "-mpOnboardingStill", "YES", "-AppleLanguages", "(tr)",
            "-lastFreeTextStoryDate", "<date>2000-01-01T00:00:00Z</date>"
        ]
        app.launch()
        return app
    }

    /// Düğme çocuğun cevabını bekler; etkinleşince dokunulur.
    private func tapNext(_ app: XCUIApplication, file: StaticString = #filePath, line: UInt = #line) {
        let button = app.buttons["onboarding.start"]
        let ready = expectation(for: NSPredicate(format: "isEnabled == true AND isHittable == true"), evaluatedWith: button)
        XCTAssertEqual(XCTWaiter.wait(for: [ready], timeout: 10), .completed, file: file, line: line)
        button.tap()
    }

    private func waitForKeyboardFocus(_ element: XCUIElement, _ message: String,
                                      file: StaticString = #filePath, line: UInt = #line) {
        let focused = expectation(for: NSPredicate(format: "hasKeyboardFocus == true"), evaluatedWith: element)
        XCTAssertEqual(XCTWaiter.wait(for: [focused], timeout: 15), .completed, message, file: file, line: line)
    }

    func testAccountFirstGoesFromTheGreetingToSignIn() {
        let app = launch(storyFirst: false)
        tapNext(app)
        // Google düğmesi CI'da yok (anahtarsız derleme gizler); ekran başlığından tanınır.
        XCTAssertTrue(app.staticTexts["account.heading"].waitForExistence(timeout: 10))
    }

    func testStoryFirstAsksThenWritesAStoryThenAsksForTheAccount() {
        let app = launch(storyFirst: true)
        tapNext(app)

        let name = app.textFields["onboarding.childName"]
        XCTAssertTrue(name.waitForExistence(timeout: 10))
        // Klavye kendiliğinden açılır; alana yeniden dokunmak onu kapatmaz.
        waitForKeyboardFocus(name, "klavye kendiliğinden açılmadı")
        name.tap()
        waitForKeyboardFocus(name, "alana dokununca klavye kapandı")
        name.typeText("Deniz\n")
        tapNext(app)

        let age = app.buttons["onboarding.age.5"]
        XCTAssertTrue(age.waitForExistence(timeout: 10))
        XCTAssertFalse(app.buttons["onboarding.start"].isEnabled)
        age.tap()
        tapNext(app)

        // Her yaşta arkadaş sorulur; öne gelen Kestane'dir (23 Aralık 2026).
        if app.staticTexts["onboarding.friendHeading"].waitForExistence(timeout: 5) {
            tapNext(app)
        }

        // Yazılıyor ekranında düğme yok; masal kendiliğinden açılır (17 Aralık 2026).
        XCTAssertFalse(app.buttons["Şimdilik geç"].exists)
        let close = app.buttons["Kapat"]
        XCTAssertTrue(close.waitForExistence(timeout: 30))
        close.tap()

        // Okuyucu kapanınca hesap gelir.
        // Google düğmesi CI'da yok (anahtarsız derleme gizler); ekran başlığından tanınır.
        XCTAssertTrue(app.staticTexts["account.heading"].waitForExistence(timeout: 10))
    }
}
