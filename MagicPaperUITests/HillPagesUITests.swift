import XCTest

/// Menünün beş sayfası, Masallar, Kitaplık ve Profil (sade hâlleri: 30 Aralık 2026). Örnek çocukla açılır (`-mpDemoWorld`), her ekran rapora eklenir. Boş hâller önce
/// koşar: klasiklerin ilerlemesi bütün çocuklarındır.
@MainActor
final class HillPagesUITests: XCTestCase {

    private static let menuPages = [("stickers", "Çıkartma albümüm"), ("storyMap", "Masal haritam"),
                                    ("newWords", "Kelimeler"), ("family", "Masal ailem")]
    private static let tabs = [("gunluk", "Masallar"), ("library", "Kitaplık"), ("corner", "Profil")]
    private static let largest = ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]

    override func setUp() { continueAfterFailure = true }

    private func open(_ world: String, _ arguments: [String], title: String) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-mpDemo", "YES", "-mpDemoWorld", world, "-mpHomeScene", "gunduz"] + arguments
        app.launch()
        // Örnek çocuk ilk açılışta kurulur ve çocuk değişince açık sayfa kapanır: ikinci açılış sayfayı açar.
        if !app.staticTexts[title].firstMatch.waitForExistence(timeout: 25) {
            app.terminate()
            app.launch()
        }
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

    private func eachPage(_ world: String, extra: [String] = [], _ visit: (String, XCUIApplication) -> Void) {
        var pages = Self.menuPages.map { ($0.0, ["-mpOpenKidPage", $0.0], $0.1) }
        pages.insert(("journey", ["-mpOpenJourney", "YES"], "Haftam"), at: 0)
        pages += Self.tabs.map { ($0.0, ["-mpStartTab", $0.0], $0.1) }
        for (name, arguments, title) in pages {
            let app = open(world, arguments + extra, title: title)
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

    func testDLargestTextPages() {
        eachPage("full", extra: Self.largest) { name, app in
            snap("buyuk-\(name)")
            app.swipeUp(velocity: .slow)
            sleep(1)
            snap("buyuk-\(name)-asagi")
            if name == "newWords" {
                // Kart parmağı tutmaz: düğme alt çubuğun üstüne kadar kayar.
                app.swipeUp()
                let next = app.buttons["Sıradaki kelime"], bar = app.kidTab("Kitaplık")
                XCTAssertLessThanOrEqual(next.frame.maxY, bar.frame.minY)
            }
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
        for (name, label) in [("family", "Pamuk"), ("storyMap", "Orman")] {
            guard let title = Self.menuPages.first(where: { $0.0 == name })?.1 else { continue }
            let app = open("full", ["-mpOpenKidPage", name], title: title)
            let target = app.buttons.matching(NSPredicate(format: "label BEGINSWITH[c] %@", label)).firstMatch
            if target.waitForExistence(timeout: 5) { target.tap() }
            sleep(1)
            snap("dokununca-\(name)")
            app.terminate()
        }
    }

    // MARK: - Haftam, Kelimeler, albüm

    func testGTheWordCardsGoByOneByOne() {
        let app = open("full", ["-mpOpenKidPage", "newWords"], title: "Kelimeler")
        let next = app.buttons["Sıradaki kelime"]
        XCTAssertTrue(next.waitForExistence(timeout: 5))
        next.tap()
        sleep(1)
        snap("kelime-ikinci")
        next.coordinate(withNormalizedOffset: CGVector(dx: 0.8, dy: -4))
            .press(forDuration: 0.05, thenDragTo: next.coordinate(withNormalizedOffset: CGVector(dx: 0.1, dy: -4)))
        sleep(1)
        snap("kelime-ucuncu")
    }

    func testGTheAlbumTurnsAndLiftsASticker() {
        let app = XCUIApplication()
        app.launchArguments = ["-mpDemo", "YES", "-mpDemoWorld", "full", "-mpHomeScene", "gunduz", "-mpOpenKidPage", "stickers"]
        app.launch()
        XCTAssertTrue(app.staticTexts["Çıkartma albümüm"].firstMatch.waitForExistence(timeout: 40))
        snap("album-aciliyor")
        sleep(4)
        snap("album-acik")
        let back = app.buttons["Önceki sayfa"]
        XCTAssertTrue(back.isEnabled)
        back.tap()
        sleep(2)
        snap("album-onceki")
        XCTAssertFalse(back.isEnabled)
        app.buttons["Sonraki sayfa"].tap()
        sleep(2)
        let sticker = app.buttons.matching(NSPredicate(format: "label ENDSWITH %@", "çıkartması")).firstMatch
        XCTAssertTrue(sticker.waitForExistence(timeout: 5))
        sticker.tap()
        XCTAssertTrue(app.buttons["Masalı yeniden oku"].waitForExistence(timeout: 5))
        sleep(1)
        snap("album-kalkti")
        app.buttons.matching(NSPredicate(format: "label ENDSWITH %@", "yerine koy")).firstMatch.tap()
        XCTAssertTrue(app.buttons["Önceki sayfa"].waitForExistence(timeout: 5))
    }

    // MARK: - Masallar'ın içi (29 Aralık 2026, sade hâli 30 Aralık 2026)

    private func openMasallar(extra: [String] = []) -> XCUIApplication {
        open("full", ["-mpStartTab", "gunluk"] + extra, title: "Masallar")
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

    func testHOriginalsSlideAndEveryTaleIsBelow() {
        let app = openMasallar()
        let row = app.scrollViews["masallar.originals"]
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        row.swipeLeft(velocity: .slow)
        sleep(1)
        snap("originals-kaydi")
        for step in 1...3 {
            app.swipeUp(velocity: .slow)
            sleep(1)
            snap("masallar-\(step)")
        }
    }

    func testJTheBookFliesFromTheShelfToItsPage() {
        let app = openMasallar()
        scrollAndTap(app, "Klasikler rafı")
        XCTAssertTrue(app.buttons["Geri"].waitForExistence(timeout: 10))
        sleep(2)
        snap("raf")
        scrollAndTap(app, "Kırmızı Başlıklı Kız")
        snap("masal-ucuyor")
        XCTAssertTrue(app.buttons["Listeme ekle"].waitForExistence(timeout: 10))
        sleep(2)
        snap("masal")
        app.buttons["Listeme ekle"].tap()
        sleep(1)
        snap("masal-listede")
        app.buttons["Listemden çıkar"].tap()
        for step in 1...2 {
            app.swipeUp(velocity: .slow)
            sleep(1)
            snap("masal-asagi-\(step)")
        }
        XCTAssertTrue(app.staticTexts["Masal hakkında"].exists)
    }

    func testKTheSeriesListsItsEpisodes() {
        let app = openMasallar()
        // Raf işaretleri yana kayar; son raf ekranın dışındadır.
        let first = button(app, startsWith: "Klasikler rafı")
        XCTAssertTrue(first.waitForExistence(timeout: 5))
        app.swipeUp(velocity: .slow)
        let last = button(app, startsWith: "Seriler rafı"), width = app.windows.firstMatch.frame.width
        for _ in 0..<4 {
            if last.exists, last.frame.maxX < width { break }
            // Parmak satırın ortasında sola gider; düğmenin kendisi ekrandan çıkmış olabilir.
            let row = app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: width * 0.8, dy: first.frame.midY))
            row.press(forDuration: 0.05, thenDragTo: row.withOffset(CGVector(dx: -width * 0.6, dy: 0)))
            sleep(1)
        }
        last.tap()
        XCTAssertTrue(button(app, startsWith: "Nasreddin Hoca").waitForExistence(timeout: 10))
        scrollAndTap(app, "Nasreddin Hoca")
        XCTAssertTrue(button(app, startsWith: "1. fıkra").waitForExistence(timeout: 10))
        sleep(2)
        snap("seri")
        app.swipeUp(velocity: .slow)
        sleep(1)
        snap("seri-asagi")
    }

    func testLTheSearchFindsAndSaysWhenThereIsNone() {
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
        XCTAssertTrue(app.staticTexts["Bu adla masal yok"].waitForExistence(timeout: 5))
        sleep(1)
        snap("arama-yok")
        scrollAndTap(app, "Bütün masallara bak")
        XCTAssertTrue(app.staticTexts["Bütün masallar"].firstMatch.waitForExistence(timeout: 5))
    }

    /// Kalbe basılan masal Kitaplık'ta durur, "Geri" oraya döner, kalp geri alınınca gider.
    func testMTheListStandsInTheLibrary() {
        let app = open("full", ["-mpStartTab", "library"], title: "Kitaplık")
        let row = app.scrollViews["library.listem"]
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        let floor = app.windows.firstMatch.frame.height * 0.85
        for _ in 0..<4 where row.frame.maxY > floor { app.swipeUp(velocity: .slow) }
        snap("listem")
        // En son eklenen önde: klasik.
        let first = row.buttons.firstMatch, title = first.label
        first.tap()
        let heart = app.buttons["Listemden çıkar"]
        XCTAssertTrue(heart.waitForExistence(timeout: 10))
        sleep(1)
        heart.tap()
        XCTAssertTrue(app.buttons["Listeme ekle"].waitForExistence(timeout: 5))
        snap("listem-kalp")
        app.buttons["Geri"].tap()
        XCTAssertTrue(app.staticTexts["Kitaplık"].firstMatch.waitForExistence(timeout: 5))
        XCTAssertTrue(row.buttons[title].waitForNonExistence(timeout: 5))
        sleep(1)
        snap("listem-cikti")
    }

    func testNTalesAtLargestText() {
        let app = openMasallar(extra: Self.largest)
        scrollAndTap(app, "Klasikler rafı")
        XCTAssertTrue(app.buttons["Geri"].waitForExistence(timeout: 10))
        sleep(2)
        snap("buyuk-raf")
        scrollAndTap(app, "Kırmızı Başlıklı Kız")
        XCTAssertTrue(app.buttons["Paylaş"].waitForExistence(timeout: 10))
        sleep(2)
        snap("buyuk-masal")
        for step in 1...2 {
            app.swipeUp(velocity: .slow)
            sleep(1)
            snap("buyuk-masal-asagi-\(step)")
        }
    }
}
