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

    /// Tepe dünyası: Kim gelsin?, mod, konu; son seçimle masal yazılır.
    func testStoryIsFourTapsAway() {
        let app = launch()
        app.kidTab("Masal yaz").tap()
        Self.chooseFriend(app, face: "Tarçın", invitation: "Tarçın gelsin")
        Self.chooseModeAndTopic(app, asksTopic: false)
        XCTAssertFalse(app.buttons["Masalı yaz"].exists, "son seçim masalı yazar, ayrı düğme yok")
        // Yazılıyor ekranında düğme yok; masal kendiliğinden açılır (17 Aralık 2026).
        XCTAssertTrue(app.buttons["Kapat"].waitForExistence(timeout: 30), "masal kendiliğinden açıldı")
    }

    /// Arkadaş iki dokunuştur: yüzüyle öne gelir, "… gelsin" ile seçilir (23 Aralık 2026).
    static func chooseFriend(_ app: XCUIApplication, face: String, invitation: String) {
        let face = app.buttons.matching(NSPredicate(format: "label == %@ OR label BEGINSWITH %@", face, face + ",")).firstMatch
        XCTAssertTrue(face.waitForExistence(timeout: 10))
        waitUntilStill(face)
        face.tap()
        let invite = app.buttons[invitation]
        XCTAssertTrue(invite.waitForExistence(timeout: 5))
        waitUntilStill(invite)
        invite.tap()
    }

    /// Panel tepeyle birlikte kayarak gelir; kayan öğeye dokunuş yanına düşüyordu.
    static func waitUntilStill(_ element: XCUIElement, timeout: TimeInterval = 5) {
        let end = Date().addingTimeInterval(timeout)
        var last = element.frame
        while Date() < end {
            RunLoop.current.run(until: Date().addingTimeInterval(0.25))
            let now = element.frame
            if now == last { return }
            last = now
        }
    }

    /// Ana sayfanın tür kartı da örtünün altında aynı adla durur: dokunulabilen aranır.
    static func tapHittable(_ app: XCUIApplication, startingWith label: String, timeout: TimeInterval) -> Bool {
        let matches = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", label))
        let end = Date().addingTimeInterval(timeout)
        var looks = 0
        repeat {
            looks += 1
            // `isHittable` kayarak gelen, ucu ekranın dışında kalan düğmede testi düşürür:
            // önce yer durur ve ekranın içinde olur, sonra sorulur.
            let window = app.windows.firstMatch.frame
            let before = matches.allElementsBoundByIndex.map(\.frame)
            // Tepe 0,8 saniyede oturur; o sırada XCTest son yeri okur, düğme ise hâlâ yoldadır.
            RunLoop.current.run(until: Date().addingTimeInterval(1))
            let buttons = matches.allElementsBoundByIndex
            let after = buttons.map(\.frame)
            if before == after,
               let button = zip(buttons, after).first(where: { window.contains($1) && $0.isHittable })?.0 {
                button.tap()
                return true
            }
            // Yavaş koşucuda tek bakış 25 saniye sürdü ve süre, kart gelmeden bitti:
            // süre dolsa da en az üç kez bakılır.
        } while Date() < end || looks < 3
        return false
    }

    /// Konu yalnızca işe yaradığında sorulur (24 Aralık 2026): örnek çocuk 6 yaşında,
    /// beş arkadaştan biriyle sorulmaz, Sürpriz'le sorulur.
    static func chooseModeAndTopic(_ app: XCUIApplication, asksTopic: Bool = true) {
        XCTAssertTrue(tapHittable(app, startingWith: "Maceraya çıkalım", timeout: 10))
        guard asksTopic else { return }
        let any = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Fark etmez")).firstMatch
        XCTAssertTrue(any.waitForExistence(timeout: 20), "konu sorulmadı")
        waitUntilStill(any)
        // On beş konu beş sıra eder (26 Aralık 2026); "Fark etmez" ekranın altında kalırsa kaydırılır.
        for _ in 0..<3 where !app.windows.firstMatch.frame.contains(any.frame) || !any.isHittable {
            app.swipeUp()
            waitUntilStill(any)
        }
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = "konu-adimi"; shot.lifetime = .keepAlways
        XCTContext.runActivity(named: "Konu adımı") { $0.add(shot) }
        XCTAssertTrue(tapHittable(app, startingWith: "Fark etmez", timeout: 10), "Fark etmez'e ulaşılamadı")
    }

    /// "Sürpriz" arkadaşı seçer; mod ve (varsa) konu yine sorulur, son seçimle
    /// masal yazılır, ayrı "Masalı yaz" düğmesi yok.
    func testSurpriseWritesWithoutMoreQuestions() {
        let app = launch()
        app.kidTab("Masal yaz").tap()
        Self.chooseFriend(app, face: "Sürpriz", invitation: "Sürpriz olsun")
        XCTAssertFalse(app.buttons["Masalı yaz"].exists)
        Self.chooseModeAndTopic(app)
        // Atlama ve düğme yok: ritüel biter, kapak gelir, masal kendiliğinden açılır.
        XCTAssertTrue(app.buttons["Kapat"].waitForExistence(timeout: 30))
    }

    /// Kenara dokunmak sayfa çevirir; sürükleme küçük çocuğa zor (`STARTUP_PLANI.md`).
    func testEdgeTapTurnsThePage() {
        let app = launch()
        app.kidTab("Masal yaz").tap()
        Self.chooseFriend(app, face: "Sürpriz", invitation: "Sürpriz olsun")
        Self.chooseModeAndTopic(app)
        // Atlama ve düğme yok: ritüel biter, kapak gelir, masal kendiliğinden açılır.
        XCTAssertTrue(app.buttons["Kapat"].waitForExistence(timeout: 30))
        // Sayfayı patika söyler: "Sayfa 1 / 8".
        let path = app.descendants(matching: .any).matching(identifier: "reader.path").firstMatch
        XCTAssertTrue(path.waitForExistence(timeout: 5))
        let before = path.value as? String ?? ""
        XCTAssertTrue(before.hasPrefix("Sayfa "), before)
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.5)).tap()
        let turned = expectation(for: NSPredicate(format: "value BEGINSWITH %@ AND value != %@", "Sayfa ", before),
                                 evaluatedWith: path)
        wait(for: [turned], timeout: 5)
    }

    func testWrongCodeAndCancellingKeepsChildMode() {
        let app = launch(["-mpStartTab", "corner", "-mpParentCode", "2468"])
        let room = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Büyükler için")).firstMatch
        XCTAssertTrue(room.waitForExistence(timeout: 10))
        room.tap()

        XCTAssertTrue(app.buttons["gateKey.1"].waitForExistence(timeout: 5))
        for _ in 0..<4 { app.buttons["gateKey.1"].tap() }
        XCTAssertFalse(app.buttons["Çocuk modu"].waitForExistence(timeout: 2))
        XCTAssertTrue(app.buttons["gateKey.1"].exists)

        app.buttons["Geri"].tap()
        XCTAssertTrue(room.waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["Çocuk modu"].exists)
    }

    func testRightCodeOpensParentRoom() {
        let app = launch(["-mpStartTab", "corner", "-mpParentCode", "2468"])
        let room = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Büyükler için")).firstMatch
        XCTAssertTrue(room.waitForExistence(timeout: 10))
        room.tap()
        XCTAssertTrue(app.buttons["gateKey.2"].waitForExistence(timeout: 5))
        for digit in ["2", "4", "6", "8"] { app.buttons["gateKey.\(digit)"].tap() }
        XCTAssertTrue(app.buttons["Çocuk modu"].waitForExistence(timeout: 8))
    }

    /// "Çocuk modu" odayı kapatır, çocuk bıraktığı sekmede olur.
    /// Ayarlar'ın düğmesi hep başlıkta; satırın tamamı anahtarı çevirir (24 Aralık).
    func testSettingsAreOneTapAwayAndTheWholeRowToggles() {
        let app = launch(["-mpStartParent", "YES"])
        let settings = app.buttons["Ayarlar"]
        XCTAssertTrue(settings.waitForExistence(timeout: 15))
        Self.waitUntilStill(settings)
        settings.tap()
        XCTAssertTrue(Self.tapHittable(app, startingWith: "Ses ve titreşim", timeout: 5))
        let row = app.descendants(matching: .any)
            .matching(NSPredicate(format: "label BEGINSWITH %@", "Titreşim")).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        Self.waitUntilStill(row)
        let before = row.value as? String
        row.coordinate(withNormalizedOffset: CGVector(dx: 0.3, dy: 0.5)).tap()
        let changed = NSPredicate { _, _ in (row.value as? String) != before }
        wait(for: [expectation(for: changed, evaluatedWith: nil)], timeout: 3)
        row.coordinate(withNormalizedOffset: CGVector(dx: 0.3, dy: 0.5)).tap()
    }

    func testLeavingParentRoomReturnsToKidTab() {
        let app = launch(["-mpStartTab", "library", "-mpStartParent", "YES"])
        let kid = app.buttons["Çocuk modu"]
        XCTAssertTrue(kid.waitForExistence(timeout: 15))
        kid.tap()
        XCTAssertTrue(app.staticTexts["Kitaplık"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["Çocuk modu"].waitForNonExistence(timeout: 5))
    }
}
