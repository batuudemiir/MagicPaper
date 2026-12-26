import XCTest

/// Okuma sayfasının patikası (25 Aralık 2026). Hazır masalla açılır
/// (`-mpReaderPreview`), her adımın ekranı rapora eklenir.
@MainActor
final class ReaderPathUITests: XCTestCase {

    override func setUp() { continueAfterFailure = false }

    private func open(_ kind: String, page: Int = 0, withdraws: Bool = false, extra: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-mpDemo", "YES", "-mpReaderPreview", kind, "-mpReaderPage", "\(page)",
                               "-mpReaderStays", withdraws ? "NO" : "YES",
                               "-mp_autoNight", "NO", "-mp_bedtime", "NO", "-mp_readAloud", "NO"] + extra
        app.launch()
        XCTAssertTrue(app.buttons["Kapat"].waitForExistence(timeout: 40))
        return app
    }

    private func path(_ app: XCUIApplication) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: "reader.path").firstMatch
    }

    private func shows(_ page: Int, _ app: XCUIApplication, line: UInt = #line) {
        let arrived = expectation(for: NSPredicate(format: "value BEGINSWITH %@", "Sayfa \(page) /"), evaluatedWith: path(app))
        XCTAssertEqual(XCTWaiter.wait(for: [arrived], timeout: 20), .completed, "Sayfa \(page) beklendi", line: line)
    }

    private func snap(_ name: String) {
        let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }

    func testNextStaysAndTurnsAfterControlsWithdraw() {
        let app = open("day", withdraws: true)
        shows(1, app)
        snap("gunduz-1")
        // Kontroller 4,5 saniyede çekilir; İleri küçük okurda kalır.
        XCTAssertTrue(app.buttons["Okuma ayarları"].waitForNonExistence(timeout: 8))
        snap("gunduz-1-cekilmis")
        app.buttons["Sonraki sayfa"].tap()
        shows(2, app)
        sleep(1)
        snap("gunduz-2-resimde-arkadas")
    }

    func testDraggingTheFriendPlantsAFlagThatBringsBack() {
        let app = open("day")
        shows(1, app)
        let start = app.coordinate(withNormalizedOffset: .zero)
        let frame = path(app).frame
        XCTAssertGreaterThan(frame.minX, 40, "patikanın çerçevesi yalnız şeridi sarmalı")
        let y = frame.minY + 20
        let from = start.withOffset(CGVector(dx: frame.minX + 24, dy: y))
        from.press(forDuration: 0.05, thenDragTo: start.withOffset(CGVector(dx: frame.midX + 40, dy: y)),
                   withVelocity: .slow, thenHoldForDuration: 0.3)
        let flag = app.buttons["Kaldığın yere dön"]
        XCTAssertTrue(flag.waitForExistence(timeout: 5))
        sleep(1)
        snap("bayrak")
        flag.tap()
        shows(1, app)
        XCTAssertTrue(flag.waitForNonExistence(timeout: 5))
    }

    func testAaPanelChangesPaperOverTheLivePage() {
        let app = open("day", page: 2)
        shows(3, app)
        app.buttons["Okuma ayarları"].tap()
        let sepia = app.buttons["Sepya kâğıt"]
        XCTAssertTrue(sepia.waitForExistence(timeout: 5))
        sleep(1)
        snap("aa")
        sepia.tap()
        snap("aa-yayiliyor")
        sleep(1)
        snap("aa-sepya")
        app.buttons["Gündüz kâğıt"].tap()
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.12)).tap()
        XCTAssertTrue(sepia.waitForNonExistence(timeout: 5))
        shows(3, app)
    }

    func testQuestionBalloonOpensItsCard() {
        let app = open("day", page: 2)
        let balloon = app.buttons["Konuşalım"]
        XCTAssertTrue(balloon.waitForExistence(timeout: 5))
        sleep(2)
        snap("soru-balonu")
        balloon.tap()
        XCTAssertTrue(app.buttons["Masala dön"].waitForExistence(timeout: 5))
        sleep(1)
        snap("soru-karti")
    }

    func testHoldingASentenceDoesNotTurnThePage() {
        let app = open("day", page: 2)
        shows(3, app)
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.3, dy: 0.45)).press(forDuration: 0.9)
        snap("cumle")
        shows(3, app)
    }

    func testNightOlderAndLanternPages() {
        for (kind, pages) in [("night", [0, 1, 7]), ("older", [2, 6]), ("lantern", [0, 1])] {
            for page in pages {
                let app = open(kind, page: page)
                sleep(2)
                snap("\(kind)-\(page + 1)")
                app.terminate()
            }
        }
        // Gece kâğıdı: uyku masalında akşam renginden geceye koyulaşır.
        for page in [0, 1, 4, 7] {
            let app = open("night", page: page, extra: ["-mp_readTheme", "night"])
            sleep(2)
            snap("gece-kagidi-\(page + 1)")
            app.terminate()
        }
        let app = open("older", page: 2, withdraws: true)
        XCTAssertTrue(app.buttons["Okuma ayarları"].waitForNonExistence(timeout: 8))
        snap("older-3-cekilmis")
    }

    /// Kapakta Kapat başlığın harfini örtmesin.
    func testCoverStartsBelowTheCloseButton() {
        let app = open("day")
        shows(1, app)
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.04, dy: 0.5)).tap()
        XCTAssertTrue(path(app).waitForNonExistence(timeout: 6))
        sleep(4)
        snap("ithaf")
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.04, dy: 0.5)).tap()
        // Kalp yalnızca kapakta.
        let heart = app.buttons.matching(NSPredicate(format: "label IN %@", ["Favorilere ekle", "Favorilerden çıkar"])).firstMatch
        XCTAssertTrue(heart.waitForExistence(timeout: 6))
        sleep(1)
        snap("kapak")
    }

    /// Yatayda satır başları kamera kesiğinin altına girmesin.
    func testLandscapePagesClearTheCutout() {
        defer { XCUIDevice.shared.orientation = .portrait }
        for side in [UIDeviceOrientation.landscapeLeft, .landscapeRight] {
            for (kind, page) in [("day", 1), ("older", 2)] {
                XCUIDevice.shared.orientation = .portrait
                let app = open(kind, page: page)
                XCUIDevice.shared.orientation = side
                sleep(3)
                XCTAssertGreaterThan(app.frame.width, app.frame.height, "uygulama yana dönmedi")
                snap("yatay-\(side == .landscapeLeft ? "sol" : "sag")-\(kind)-\(page + 1)")
                app.terminate()
            }
        }
    }

    /// En büyük yazıda metin kayar; tepe ve düğmeler yerinde kalır.
    func testLargestTextPages() {
        for page in [0, 1] {
            let app = open("day", page: page, extra: ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"])
            sleep(2)
            XCTAssertTrue(app.buttons["Sonraki sayfa"].isHittable)
            snap("buyuk-yazi-\(page + 1)")
            app.terminate()
        }
    }

    func testLastPageHandsOverToTheEnding() {
        let app = open("day", page: 7)
        let finish = app.buttons["Masalı bitir"]
        XCTAssertTrue(finish.waitForExistence(timeout: 5))
        sleep(1)
        snap("son-sayfa")
        finish.tap()
        XCTAssertTrue(finish.waitForNonExistence(timeout: 8))
        sleep(3)
        snap("masal-sonu")
    }
}
