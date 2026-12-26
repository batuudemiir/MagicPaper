import XCTest

@MainActor
final class IntroFlowTests: XCTestCase {
    private func launch(storyFirst: Bool, film: Bool = false) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = [
            "-has_completed_onboarding", "NO", "-mp_intro_seen", "NO", "-mp_splash_seen", "NO",
            "-mp_signInFirst", "NO", "-mpForgetFirstStory", "YES", "-mpStudyStoryFirst", storyFirst ? "YES" : "NO",
            "-mpOnboardingStill", "YES", "-mpIntroFilm", film ? "YES" : "NO", "-AppleLanguages", "(tr)",
            "-lastFreeTextStoryDate", "<date>2000-01-01T00:00:00Z</date>"
        ]
        app.launch()
        return app
    }

    /// Düğme Ragi'nin selamıyla gelir, çocuğun cevabını bekler; etkinleşince dokunulur.
    private func tapNext(_ app: XCUIApplication, file: StaticString = #filePath, line: UInt = #line) {
        let button = app.buttons["onboarding.start"]
        XCTAssertTrue(button.waitForExistence(timeout: 20), "düğme gelmedi", file: file, line: line)
        // Düğme ekranın altından yükselir; yoldayken isHittable sorusu testi hatayla bitirir.
        NavigationFlowTests.waitUntilStill(button)
        let ready = expectation(for: NSPredicate(format: "exists == true AND isEnabled == true AND isHittable == true"),
                                evaluatedWith: button)
        XCTAssertEqual(XCTWaiter.wait(for: [ready], timeout: 10), .completed, file: file, line: line)
        button.tap()
    }

    private func tap(_ app: XCUIApplication, y: CGFloat) {
        app.coordinate(withNormalizedOffset: .zero)
            .withOffset(CGVector(dx: app.frame.width / 2, dy: y)).tap()
        // Kapanma dokunuştan sonra gelir; hemen bakan denetim onu kaçırır.
        RunLoop.current.run(until: Date().addingTimeInterval(1))
    }

    private func waitForKeyboardFocus(_ element: XCUIElement, is focus: Bool = true, _ message: String,
                                      file: StaticString = #filePath, line: UInt = #line) {
        let focused = expectation(for: NSPredicate(format: "hasKeyboardFocus == %@", NSNumber(value: focus)), evaluatedWith: element)
        XCTAssertEqual(XCTWaiter.wait(for: [focused], timeout: 15), .completed, message, file: file, line: line)
    }

    func testIntroFilmCanBeSkippedIntoTheGreeting() {
        let app = launch(storyFirst: false, film: true)
        let skip = app.buttons["intro.skip"]
        XCTAssertTrue(skip.waitForExistence(timeout: 20), "film açılmadı")
        // Filmin altında kurulan karşılamanın hiçbir düğmesi ekran okuyucuya görünmez.
        XCTAssertFalse(app.buttons["onboarding.start"].exists)
        XCTAssertFalse(app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Sesler")).firstMatch.exists)
        skip.tap()
        XCTAssertTrue(skip.waitForNonExistence(timeout: 10), "film kalkmadı")
        tapNext(app)
        XCTAssertTrue(app.staticTexts["account.heading"].waitForExistence(timeout: 10))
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
        XCTAssertLessThan(name.frame.height, 100, "ekran okuyucunun çerçevesi yalnız alanı sarmalı")
        // Alan ekranın %45'inde başlar, 52 pt'dir: ortası, üst ve alt kenarı.
        let fieldTop = app.frame.height * 0.45
        for y in [26, 5, 47] as [CGFloat] {
            tap(app, y: fieldTop + y)
            waitForKeyboardFocus(name, "alanın \(y). noktasına dokununca klavye kapandı")
        }
        // Boşluk klavyeyi kapatır, alan yeniden açar.
        tap(app, y: fieldTop - 40)
        waitForKeyboardFocus(name, is: false, "boşluğa dokununca klavye kapanmadı")
        tap(app, y: fieldTop + 26)
        waitForKeyboardFocus(name, "alana dokununca klavye açılmadı")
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
        XCTAssertTrue(close.waitForNonExistence(timeout: 10), "okuyucu kapanmadı")

        // Okuyucu kapanınca hesap gelir.
        // Google düğmesi CI'da yok (anahtarsız derleme gizler); ekran başlığından tanınır.
        XCTAssertTrue(app.staticTexts["account.heading"].waitForExistence(timeout: 10))
    }
}
