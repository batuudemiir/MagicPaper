import XCTest

/// Tepe dünyasındaki sekiz sayfa (26 Aralık 2026): menünün beş sayfası, Masallar, Kitaplık ve
/// Profil. Örnek çocukla açılır (`-mpDemoWorld`), her ekran rapora eklenir. Boş hâller önce
/// koşar: klasiklerin ilerlemesi bütün çocuklarındır.
@MainActor
final class HillPagesUITests: XCTestCase {

    private static let menuPages = [("stickers", "Çıkartma albümüm"), ("storyMap", "Masal haritam"),
                                    ("newWords", "Yeni kelimelerim"), ("family", "Masal ailem")]
    private static let tabs = [("gunluk", "Masallar"), ("library", "Kitaplık"), ("corner", "Profil")]
    private static let largest = ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]

    override func setUp() { continueAfterFailure = true }

    private func open(_ world: String, _ arguments: [String], phase: String = "gunduz", title: String) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-mpDemo", "YES", "-mpDemoWorld", world, "-mpHomeScene", phase] + arguments
        app.launch()
        XCTAssertTrue(app.staticTexts[title].firstMatch.waitForExistence(timeout: 40), "\(title) açılmadı")
        sleep(3)
        return app
    }

    private func snap(_ name: String) {
        let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }

    private func eachPage(_ world: String, phase: String = "gunduz", extra: [String] = [], _ visit: (String, XCUIApplication) -> Void) {
        var pages = Self.menuPages.map { ($0.0, ["-mpOpenKidPage", $0.0], $0.1) }
        pages.insert(("journey", ["-mpOpenJourney", "YES"], "Okuma yolculuğum"), at: 0)
        pages += Self.tabs.map { ($0.0, ["-mpStartTab", $0.0], $0.1) }
        for (name, arguments, title) in pages {
            let app = open(world, arguments + extra, phase: phase, title: title)
            visit(name, app)
            app.terminate()
        }
    }

    func testAFirstDayPages() {
        eachPage("empty") { name, _ in snap("bos-\(name)") }
    }

    func testBFullPagesAndTheirLists() {
        eachPage("full") { name, app in
            snap("dolu-\(name)")
            app.swipeUp(velocity: .slow)
            sleep(1)
            snap("dolu-\(name)-asagi")
        }
    }

    func testCNightPages() {
        eachPage("full", phase: "gece") { name, _ in snap("gece-\(name)") }
    }

    func testDLargestTextPages() {
        eachPage("full", extra: Self.largest) { name, app in
            snap("buyuk-\(name)")
            app.swipeUp(velocity: .slow)
            sleep(1)
            snap("buyuk-\(name)-asagi")
        }
    }

    func testEThePictureOpensTheEasel() {
        let app = open("full", ["-mpStartTab", "corner"], title: "Profil")
        let picture = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Defne,")).firstMatch
        XCTAssertTrue(picture.waitForExistence(timeout: 5))
        picture.tap()
        XCTAssertTrue(app.staticTexts["Profilini düzenle"].firstMatch.waitForExistence(timeout: 10))
        sleep(2)
        snap("resim-secme")
    }

    func testFTheDoorGrowsIntoTheGate() {
        let app = open("full", ["-mpStartTab", "corner"], title: "Profil")
        let door = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Büyükler için")).firstMatch
        XCTAssertTrue(door.waitForExistence(timeout: 5))
        door.tap()
        snap("kapi-buyuyor")
        sleep(3)
        snap("kapi")
    }

    func testGASceneTapSpeaks() {
        for (name, label) in [("newWords", "fener"), ("family", "Pamuk"), ("storyMap", "Orman")] {
            guard let title = Self.menuPages.first(where: { $0.0 == name })?.1 else { continue }
            let app = open("full", ["-mpOpenKidPage", name], title: title)
            let target = app.buttons.matching(NSPredicate(format: "label BEGINSWITH[c] %@", label)).firstMatch
            if target.waitForExistence(timeout: 5) { target.tap() }
            sleep(1)
            snap("dokununca-\(name)")
            app.terminate()
        }
    }

    // MARK: - Masallar'ın içi (29 Aralık 2026)

    private func openMasallar(phase: String = "gunduz", extra: [String] = []) -> XCUIApplication {
        open("full", ["-mpStartTab", "gunluk"] + extra, phase: phase, title: "Masallar")
    }

    private func button(_ app: XCUIApplication, startsWith label: String) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", label)).firstMatch
    }

    /// Düğme alt çubuğun üstüne gelene kadar kaydırır, sonra dokunur.
    private func scrollAndTap(_ app: XCUIApplication, _ label: String, line: UInt = #line) {
        let target = button(app, startsWith: label)
        let floor = app.windows.firstMatch.frame.height * 0.8
        for _ in 0..<14 {
            if target.exists, target.isHittable, target.frame.maxY < floor { break }
            app.swipeUp(velocity: .slow)
        }
        XCTAssertTrue(target.exists, "\(label) bulunamadı", line: line)
        if target.exists { target.tap() }
    }

    func testHEveryShelfStandsOnItsHill() {
        let app = openMasallar()
        for step in 1...5 {
            app.swipeUp(velocity: .slow)
            sleep(1)
            snap("raflar-\(step)")
        }
    }

    func testITheShelfPicksATale() {
        let app = openMasallar()
        scrollAndTap(app, "Dünya klasikleri,")
        let pick = app.buttons["Bana bir masal seç"]
        XCTAssertTrue(pick.waitForExistence(timeout: 10))
        sleep(2)
        snap("raf")
        pick.tap()
        XCTAssertTrue(app.buttons["Başka bir tane seç"].waitForExistence(timeout: 5))
        sleep(2)
        snap("raf-secildi")
        app.buttons["5 dakika"].firstMatch.tap()
        app.buttons["Başka bir tane seç"].tap()
        sleep(2)
        snap("raf-baska")
        app.buttons["Geri"].tap()
        XCTAssertTrue(app.staticTexts["Masallar"].firstMatch.waitForExistence(timeout: 5))
    }

    func testJTheBookFliesToItsPage() {
        let app = openMasallar()
        scrollAndTap(app, "Dünya klasikleri,")
        XCTAssertTrue(app.buttons["Bana bir masal seç"].waitForExistence(timeout: 10))
        scrollAndTap(app, "Kırmızı Başlıklı Kız,")
        snap("masal-ucuyor")
        XCTAssertTrue(app.buttons["Listeme ekle"].waitForExistence(timeout: 10))
        sleep(2)
        snap("masal")
        app.buttons["Listeme ekle"].tap()
        sleep(1)
        snap("masal-listede")
        app.buttons["Listemde"].tap()
        for step in 1...2 {
            app.swipeUp(velocity: .slow)
            sleep(1)
            snap("masal-asagi-\(step)")
        }
    }

    func testKTheSeriesStandsInARow() {
        let app = openMasallar()
        scrollAndTap(app, "Seriler,")
        XCTAssertTrue(button(app, startsWith: "Nasreddin Hoca,").waitForExistence(timeout: 10))
        scrollAndTap(app, "Nasreddin Hoca,")
        XCTAssertTrue(button(app, startsWith: "1. fıkra").waitForExistence(timeout: 10))
        sleep(2)
        snap("seri")
        scrollAndTap(app, "3. fıkra")
        sleep(2)
        snap("seri-ucuncu")
        XCTAssertTrue(button(app, startsWith: "3. fıkra").isSelected)
    }

    func testLRagiSearches() {
        let app = openMasallar()
        app.buttons["Masal ara"].tap()
        let field = app.textFields["Masal ara"]
        XCTAssertTrue(field.waitForExistence(timeout: 10))
        sleep(2)
        snap("arama")
        field.tap()
        field.typeText("kedi")
        sleep(2)
        snap("arama-bulundu")
        field.typeText("xx")
        XCTAssertTrue(app.staticTexts["Bu adla bir masal bulamadık"].waitForExistence(timeout: 5))
        sleep(1)
        snap("arama-yok")
        scrollAndTap(app, "Raflara bak")
        XCTAssertTrue(app.staticTexts["Masallar"].firstMatch.waitForExistence(timeout: 5))
    }

    private func visitTales(_ name: String, phase: String = "gunduz", extra: [String] = []) {
        let app = openMasallar(phase: phase, extra: extra)
        scrollAndTap(app, "Uyku vakti,")
        XCTAssertTrue(app.buttons["Geri"].waitForExistence(timeout: 10))
        sleep(2)
        snap("\(name)-raf")
        scrollAndTap(app, "Uyuyan Güzel,")
        XCTAssertTrue(app.buttons["Paylaş"].waitForExistence(timeout: 10))
        sleep(2)
        snap("\(name)-masal")
        app.swipeUp(velocity: .slow)
        sleep(1)
        snap("\(name)-masal-asagi")
        app.terminate()
        let again = openMasallar(phase: phase, extra: extra)
        scrollAndTap(again, "Fabllar,")
        XCTAssertTrue(again.buttons["Geri"].waitForExistence(timeout: 10))
        scrollAndTap(again, "Kelile ve Dimne,")
        XCTAssertTrue(again.buttons["Listeme ekle"].waitForExistence(timeout: 10))
        sleep(2)
        snap("\(name)-seri")
        again.swipeUp(velocity: .slow)
        sleep(1)
        snap("\(name)-seri-asagi")
        again.terminate()
        let search = openMasallar(phase: phase, extra: extra)
        search.buttons["Masal ara"].tap()
        sleep(3)
        snap("\(name)-arama")
    }

    func testMTalesAtNight() { visitTales("gece-masal", phase: "gece") }

    func testNTalesAtLargestText() { visitTales("buyuk-masal", extra: Self.largest) }
}
