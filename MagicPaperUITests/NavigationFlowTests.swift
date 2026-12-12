import XCTest

extension XCUIApplication {
    /// Alt çubuk sistemin `TabView`'ı değil (`KidTabBar`): sekme kimliğiyle bulunur.
    func kidTab(_ label: String) -> XCUIElement {
        buttons.matching(identifier: "kidTab.\(label)").firstMatch
    }
}

/// Faz 2 korkuluğu (`docs/STARTUP_PLANI.md`): gezinmenin ana yolları. Sekme, push ve
/// geri, masal yazmayı açıp kapatma, ebeveyn odasından dönüş.
@MainActor
final class NavigationFlowTests: XCTestCase {

    override func setUp() {
        continueAfterFailure = false
    }

    private func launch(_ arguments: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        // Ücretsiz planda günde bir masal: önceki koşunun masalı bugünün hakkını
        // yemesin diye son ücretsiz masal tarihi eskiye çekilir (argüman alanı).
        app.launchArguments = ["-mpDemo", "YES", "-mpDemoLibrary", "YES", "-mp_approveBeforeShow", "NO",
                               "-lastFreeTextStoryDate", "<date>2000-01-01T00:00:00Z</date>"] + arguments
        app.launch()
        XCTAssertTrue(app.kidTab("Ana sayfa").waitForExistence(timeout: 15))
        return app
    }

    func testTabsSwitch() {
        let app = launch()
        for (tab, title) in [("Masallar", "Masallar"), ("Kitaplık", "Kitaplık"), ("Profil", "Profil")] {
            app.kidTab(tab).tap()
            XCTAssertTrue(app.staticTexts[title].waitForExistence(timeout: 5), tab)
        }
    }

    /// Bir seviye derin sayfa itilir, "Geri" köke döner, çubuk görünür kalır.
    func testPushAndBackKeepTabBar() {
        let app = launch(["-mpStartTab", "corner"])
        let row = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Masal ailem")).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 10))
        row.tap()
        let back = app.buttons["Geri"]
        XCTAssertTrue(back.waitForExistence(timeout: 5))
        XCTAssertTrue(app.kidTab("Ana sayfa").exists)
        back.tap()
        XCTAssertTrue(app.staticTexts["Profil"].waitForExistence(timeout: 5))
    }

    /// Sekme değişince yığın kaybolmaz.
    func testPageSurvivesTabSwitch() {
        let app = launch(["-mpStartTab", "corner"])
        let row = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Masal ailem")).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 10))
        row.tap()
        XCTAssertTrue(app.buttons["Geri"].waitForExistence(timeout: 5))
        app.kidTab("Kitaplık").tap()
        XCTAssertFalse(app.buttons["Geri"].waitForExistence(timeout: 2))
        app.kidTab("Profil").tap()
        XCTAssertTrue(app.buttons["Geri"].waitForExistence(timeout: 5))
    }

    func testCreateOpensAndCloses() {
        let app = launch()
        app.kidTab("Masal yaz").tap()
        let close = app.buttons["Kapat"]
        XCTAssertTrue(close.waitForExistence(timeout: 10))
        close.tap()
        XCTAssertTrue(app.kidTab("Ana sayfa").waitForExistence(timeout: 5))
    }

    /// Okul öncesi akış (26 Kasım): Kim gelsin?, mod, konu; son seçimle masal yazılır.
    func testStoryIsFourTapsAway() {
        let app = launch()
        app.kidTab("Masal yaz").tap()
        let friend = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Tarçın")).firstMatch
        XCTAssertTrue(friend.waitForExistence(timeout: 10))
        friend.tap()
        let mode = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Maceraya çıkalım")).firstMatch
        XCTAssertTrue(mode.waitForExistence(timeout: 10))
        mode.tap()
        let any = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Fark etmez")).firstMatch
        if any.waitForExistence(timeout: 5) { any.tap() }
        XCTAssertFalse(app.buttons["Masalı yaz"].exists, "son seçim masalı yazar, ayrı düğme yok")
        XCTAssertTrue(app.buttons["Masalı aç"].waitForExistence(timeout: 20))
    }

    /// Okul öncesinde "Sürpriz" arkadaşı seçer; mod ve (varsa) konu yine sorulur,
    /// son seçimle masal yazılır, ayrı "Masalı yaz" düğmesi yok.
    /// "Sürpriz" kutusu tembel ızgaranın son hücresi: ekranın altında kalınca
    /// çizilmez, kaydırınca görünür.
    static func revealSurprise(_ app: XCUIApplication) -> XCUIElement {
        let surprise = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Sürpriz")).firstMatch
        let friend = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Tarçın")).firstMatch
        _ = friend.waitForExistence(timeout: 10)
        for _ in 0..<3 where !surprise.exists { app.swipeUp() }
        return surprise
    }

    static func chooseModeAndTopic(_ app: XCUIApplication) {
        let mode = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Maceraya çıkalım")).firstMatch
        XCTAssertTrue(mode.waitForExistence(timeout: 10))
        mode.tap()
        let any = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Fark etmez")).firstMatch
        if any.waitForExistence(timeout: 5) { any.tap() }
    }

    func testSurpriseWritesWithoutMoreQuestions() {
        let app = launch()
        app.kidTab("Masal yaz").tap()
        let surprise = Self.revealSurprise(app)
        XCTAssertTrue(surprise.exists)
        surprise.tap()
        XCTAssertFalse(app.buttons["Masalı yaz"].exists)
        Self.chooseModeAndTopic(app)
        let skip = app.buttons["Masalı aç"].firstMatch
        XCTAssertTrue(skip.waitForExistence(timeout: 20))
        skip.tap()
        // "Masalı aç" yazılırken de görünür; yazım bitince kapak ekranı "Masalı oku" ile açar.
        let read = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Masalı oku")).firstMatch
        if read.waitForExistence(timeout: 10) { read.tap() }
        XCTAssertTrue(app.buttons["Kapat"].waitForExistence(timeout: 10))
    }

    /// Kenara dokunmak sayfa çevirir; sürükleme küçük çocuğa zor (`STARTUP_PLANI.md`).
    func testEdgeTapTurnsThePage() {
        let app = launch()
        app.kidTab("Masal yaz").tap()
        let surprise = Self.revealSurprise(app)
        XCTAssertTrue(surprise.exists)
        surprise.tap()
        Self.chooseModeAndTopic(app)
        let skip = app.buttons["Masalı aç"].firstMatch
        XCTAssertTrue(skip.waitForExistence(timeout: 20))
        skip.tap()
        // "Masalı aç" yazılırken de görünür; yazım bitince kapak ekranı "Masalı oku" ile açar.
        let read = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Masalı oku")).firstMatch
        if read.waitForExistence(timeout: 10) { read.tap() }
        XCTAssertTrue(app.buttons["Kapat"].waitForExistence(timeout: 10))
        let folio = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "Sayfa ")).firstMatch
        XCTAssertTrue(folio.waitForExistence(timeout: 5))
        let before = folio.label
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.5)).tap()
        let turned = NSPredicate(format: "label BEGINSWITH %@ AND label != %@", "Sayfa ", before)
        XCTAssertTrue(app.staticTexts.matching(turned).firstMatch.waitForExistence(timeout: 5))
    }

    func testReleasingParentGateEarlyAndCancellingKeepsChildMode() {
        let app = launch(["-mpStartTab", "corner"])
        let room = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Büyükler için")).firstMatch
        XCTAssertTrue(room.waitForExistence(timeout: 10))
        room.tap()

        let hold = app.buttons["Büyükler için bölümünü aç"]
        XCTAssertTrue(hold.waitForExistence(timeout: 5))
        hold.press(forDuration: 0.4)
        XCTAssertFalse(app.buttons["Çocuk modu"].waitForExistence(timeout: 2))
        XCTAssertTrue(hold.exists)

        app.buttons["Geri"].tap()
        XCTAssertTrue(room.waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["Çocuk modu"].exists)
    }

    /// "Çocuk modu" odayı kapatır, çocuk bıraktığı sekmede olur.
    func testLeavingParentRoomReturnsToKidTab() {
        let app = launch(["-mpStartTab", "library", "-mpStartParent", "YES"])
        let kid = app.buttons["Çocuk modu"]
        XCTAssertTrue(kid.waitForExistence(timeout: 15))
        kid.tap()
        XCTAssertTrue(app.staticTexts["Kitaplık"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["Çocuk modu"].exists)
    }
}
